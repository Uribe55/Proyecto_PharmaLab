"use strict";
// Emisor FCM con outbox persistente. Se ejecuta después del commit de la
// operación comercial y nunca participa de la transacción de inventario.
const {createHash} = require("node:crypto");
const {Timestamp, FieldValue} = require("firebase-admin/firestore");
const {employeeLinkMatches} = require("./employee_access");

const MAX_ATTEMPTS = 5;
const BASE_DELAY_MS = 60_000;
const CLAIM_TIMEOUT_MS = 120_000;
const COLLECTION = "notificaciones_outbox";
const DEVICES = "dispositivos_fcm";

const STATES = {
  pending: (number) => `Pedido ${number} recibido y en revisión.`,
  approved: (number) => `Pedido ${number} aprobado. Ya puede asignarse un repartidor.`,
  onRoute: (number) => `Pedido ${number} en ruta.`,
  delivered: (number) => `Pedido ${number} entregado correctamente.`,
  failed: (number) => `Pedido ${number} con entrega fallida.`,
  rescheduled: (number) => `Pedido ${number} reprogramado.`,
  cancelled: (number) => `Pedido ${number} cancelado.`,
  assigned: (number) => `Tienes una nueva entrega asignada: ${number}.`,
};

function messageFor(state, number) {
  const text = number || "sin número";
  switch (state) {
    case "pendiente": return STATES.pending(text);
    case "aprobado": return STATES.approved(text);
    case "en_ruta": return STATES.onRoute(text);
    case "entregado": return STATES.delivered(text);
    case "fallida": return STATES.failed(text);
    case "reprogramado": return STATES.rescheduled(text);
    case "cancelado": return STATES.cancelled(text);
    case "asignada": return STATES.assigned(text);
    default: return `Actualización de tu pedido ${text}.`;
  }
}

function eventId({orderId, state, recipientUid, eventKey = ""}) {
  // La clave opcional identifica la ocurrencia concreta de la transición. Así
  // dos reprogramaciones legítimas del mismo pedido generan avisos distintos,
  // mientras que un reintento del mismo evento reutiliza el mismo documento.
  const source = eventKey
    ? `${orderId}:${state}:${recipientUid}:${eventKey}`
    : `${orderId}:${state}:${recipientUid}`;
  return "EVT_" + createHash("sha256")
    .update(source)
    .digest("hex")
    .slice(0, 40);
}

function retryDelay(attempts) {
  return Math.min(BASE_DELAY_MS * 2 ** Math.max(0, attempts - 1), 60 * 60_000);
}

function buildEvent({orderId, state, recipientUid, orderNumber, now = Date.now(), eventKey = ""}) {
  if (!orderId || !state || !recipientUid) return null;
  const stamp = Timestamp.fromMillis(now);
  return {
    tipo: "pedido_estado",
    pedido_id: orderId,
    estado_pedido: state,
    uid: recipientUid,
    numero_comercial: orderNumber || "",
    titulo: "PharmaLab",
    mensaje: messageFor(state, orderNumber),
    estado_envio: "pendiente",
    intentos: 0,
    creado_en: stamp,
    siguiente_intento: stamp,
    actualizado_en: stamp,
    event_key: eventKey || "",
  };
}

async function enqueue(db, event, now = Date.now()) {
  if (!event) return null;
  const id = eventId({
    orderId: event.pedido_id,
    state: event.estado_pedido,
    recipientUid: event.uid,
    eventKey: event.event_key,
  });
  try {
    await db.collection(COLLECTION).doc(id).create({...event, actualizado_en: Timestamp.fromMillis(now)});
    return id;
  } catch (error) {
    // La deduplicación es intencional: el mismo evento no se envía dos veces.
    if (error?.code === 6 || error?.code === "already-exists" || String(error?.message || "").includes("ALREADY_EXISTS")) return null;
    throw error;
  }
}

/**
 * Escribe el evento dentro de la MISMA transacción que el cambio de estado.
 *
 * El documento usa un ID determinista por ocurrencia, por lo que la escritura
 * es idempotente: si la transacción se reintenta, sobrescribe el mismo evento
 * en lugar de duplicarlo. Al formar parte del commit comercial, no existe una
 * ventana en la que el pedido cambie y el aviso se pierda.
 */
function enqueueInTransaction(tx, db, event, now = Date.now()) {
  if (!event) return null;
  const id = eventId({
    orderId: event.pedido_id,
    state: event.estado_pedido,
    recipientUid: event.uid,
    eventKey: event.event_key,
  });
  tx.set(db.collection(COLLECTION).doc(id), {
    ...event,
    actualizado_en: Timestamp.fromMillis(now),
  });
  return id;
}

// El pedido y esta tarea se confirman juntos. Los destinatarios se resuelven
// después, sin añadir consultas de personal a la transacción de inventario.
function enqueueSellersInTransaction(tx, db, change) {
  const event = buildEvent({...change, recipientUid: "__vendedores__"});
  return enqueueInTransaction(tx, db, {...event, tipo: "pedido_nuevo_vendedores"}, change.now);
}

async function expandSellers(db, reference, event, now) {
  const [users, employees] = await Promise.all([
    db.collection("usuarios").where("rol", "==", "vendedor").get(),
    db.collection("empleado").get(),
  ]);
  let count = 0;
  for (const user of users.docs) {
    const profile = user.data();
    const linked = employees.docs.filter((employee) => employee.get("usuario_id") === user.id);
    if (linked.length !== 1 || (profile.credencial_estado ?? "normal") !== "normal" ||
        !employeeLinkMatches(profile, linked[0].data(), linked[0].id, user.id)) continue;
    // ID por pedido/ocurrencia/UID: recuperar la tarea tras un reinicio nunca
    // sobrescribe un aviso ya enviado ni duplica el de un vendedor.
    await enqueue(db, {...buildEvent({
      orderId: event.pedido_id, state: "pendiente", recipientUid: user.id,
      orderNumber: event.numero_comercial, eventKey: event.event_key,
      now: event.creado_en.toMillis(),
    }), mensaje: `Nuevo pedido ${event.numero_comercial || "sin número"} pendiente de revisión.`}, now);
    count++;
  }
  await reference.update({
    estado_envio: "enviado", detalle: count ? "vendedores_encolados" : "sin_vendedores_activos",
    destinatarios: count, enviado_en: Timestamp.fromMillis(now), actualizado_en: Timestamp.fromMillis(now),
  });
}

async function claim(db, reference, now) {
  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(reference);
    if (!snapshot.exists) return null;
    const data = snapshot.data();
    if (data.estado_envio !== "pendiente") return null;
    const next = data.siguiente_intento?.toMillis?.() ?? 0;
    if (next > now) return null;
    const attempts = Number(data.intentos || 0);
    if (attempts >= MAX_ATTEMPTS) {
      transaction.update(reference, {
        estado_envio: "fallido",
        actualizado_en: Timestamp.fromMillis(now),
        ultimo_error: "max_attempts",
      });
      return null;
    }
    transaction.update(reference, {
      estado_envio: "enviando",
      intentos: attempts + 1,
      actualizado_en: Timestamp.fromMillis(now),
    });
    return {...data, intentos: attempts + 1};
  });
}

function isPermanentDeviceError(code) {
  return [
    "messaging/registration-token-not-registered",
    "messaging/invalid-registration-token",
    "messaging/invalid-argument",
  ].includes(code);
}

async function sendToDevices(db, messaging, event) {
  const snapshot = await db.collection(DEVICES)
    .where("uid", "==", event.uid)
    .where("activo", "==", true)
    .get();
  if (snapshot.empty) return {sent: 0, failed: 0, total: 0};
  // Una misma instalación puede tener el documento histórico (ID = FID) y el
  // documento por cuenta (ID compuesto con campo `fid`, activo tras un cierre
  // de sesión sin Internet). Se envía una sola vez por FID.
  const targets = [];
  const seen = new Set();
  for (const device of snapshot.docs) {
    const raw = device.get("fid");
    const fid = typeof raw === "string" && raw.trim() ? raw.trim() : device.id;
    if (!fid || seen.has(fid)) continue;
    seen.add(fid);
    targets.push({device, fid});
  }
  let sent = 0;
  let failed = 0;
  let lastCode = "";
  for (const {device, fid} of targets) {
    try {
      // Mensaje solo con datos: Android no muestra nada por sí mismo. El
      // cliente decide si el UID destinatario coincide con la cuenta activa
      // antes de crear la notificación local. Así una instalación que cambió
      // de cuenta o cerró sesión sin red nunca expone avisos de otro UID.
      await messaging.send({
        fid,
        data: {
          uid: event.uid,
          pedido: event.pedido_id,
          pedido_numero: event.numero_comercial || "",
          estado: event.estado_pedido,
          tipo: "pedido_estado",
          titulo: event.titulo,
          mensaje: event.mensaje,
        },
        android: {priority: "high"},
        apns: {payload: {aps: {contentAvailable: true}}},
      });
      sent += 1;
    } catch (error) {
      failed += 1;
      lastCode = error?.code || "messaging/unknown";
      if (isPermanentDeviceError(lastCode)) {
        await device.ref.update({
          activo: false,
          actualizado: Timestamp.now(),
          desactivado_por: "fcm_error",
        }).catch(() => {});
      }
    }
  }
  return {sent, failed, total: targets.length, lastCode};
}

async function finish(db, reference, event, result, now) {
  const attempts = Number(event.intentos || 1);
  const base = {actualizado_en: Timestamp.fromMillis(now)};
  if (result.total === 0) {
    await reference.update({
      ...base,
      estado_envio: attempts >= MAX_ATTEMPTS ? "fallido" : "pendiente",
      detalle: "sin_dispositivos",
      ultimo_error: "no_active_devices",
      siguiente_intento: Timestamp.fromMillis(now + retryDelay(attempts)),
      ...(attempts >= MAX_ATTEMPTS ? {fallido_en: Timestamp.fromMillis(now)} : {}),
    });
    return "sin_dispositivos";
  }
  if (result.sent > 0) {
    await reference.update({
      ...base,
      estado_envio: "enviado",
      enviado_en: Timestamp.fromMillis(now),
      detalle: result.failed > 0 ? `parcial:${result.failed}` : "completo",
      ultimo_error: result.failed > 0 ? result.lastCode : FieldValue.delete(),
    });
    return "enviado";
  }
  if (attempts >= MAX_ATTEMPTS) {
    await reference.update({
      ...base,
      estado_envio: "fallido",
      ultimo_error: result.lastCode || "messaging/unknown",
      fallido_en: Timestamp.fromMillis(now),
    });
    return "fallido";
  }
  await reference.update({
    ...base,
    estado_envio: "pendiente",
    ultimo_error: result.lastCode || "messaging/unknown",
    siguiente_intento: Timestamp.fromMillis(now + retryDelay(attempts)),
  });
  return "reintento";
}

/**
 * Recupera eventos que quedaron en `enviando` porque Render suspendió o
 * reinició el proceso entre el reclamo y el cierre del envío. Sin esta
 * recuperación el evento quedaría bloqueado para siempre.
 *
 * No usa índices compuestos: consulta por el único campo indexado y filtra la
 * antigüedad en memoria. Cada documento se revalida dentro de una transacción
 * para no pisar un envío que otro proceso acaba de reclamar.
 */
async function requeueStale(db, now = Date.now(), {limit = 100} = {}) {
  const cutoff = now - CLAIM_TIMEOUT_MS;
  const snapshot = await db.collection(COLLECTION)
    .where("estado_envio", "==", "enviando")
    .limit(limit)
    .get();
  let requeued = 0;
  for (const document of snapshot.docs) {
    const updated = document.get("actualizado_en")?.toMillis?.() ?? 0;
    if (updated > cutoff) continue;
    try {
      await db.runTransaction(async (tx) => {
        const fresh = await tx.get(document.ref);
        if (!fresh.exists || fresh.get("estado_envio") !== "enviando") return;
        const stamp = fresh.get("actualizado_en")?.toMillis?.() ?? 0;
        if (stamp > cutoff) return;
        tx.update(document.ref, {
          estado_envio: "pendiente",
          actualizado_en: Timestamp.fromMillis(now),
          siguiente_intento: Timestamp.fromMillis(now),
          ultimo_error: "reclamo_vencido",
        });
        requeued += 1;
      });
    } catch {
      // Otro proceso pudo reclamarlo; se reintenta en el siguiente ciclo.
    }
  }
  return requeued;
}

async function dispatchPending(db, messaging, {now = Date.now(), limit = 10, logger = console} = {}) {
  if (!messaging) return {processed: 0, skipped: true};
  try {
    await requeueStale(db, now);
  } catch (error) {
    logger.error?.("notification_requeue_failed", {code: error?.code || "internal"});
  }
  // Se leen más documentos de los que se procesan para que un grupo de
  // reintentos futuros no bloquee a los eventos ya vencidos. Sin índice
  // compuesto: el filtro por fecha se aplica en `claim`.
  const snapshot = await db.collection(COLLECTION)
    .where("estado_envio", "==", "pendiente")
    .limit(200)
    .get();
  let processed = 0;
  for (const document of snapshot.docs) {
    if (processed >= limit) break;
    const reference = document.ref;
    try {
      const event = await claim(db, reference, now);
      if (!event) continue;
      if (event.tipo === "pedido_nuevo_vendedores") {
        await expandSellers(db, reference, event, now);
        processed += 1;
        continue;
      }
      const result = await sendToDevices(db, messaging, event);
      await finish(db, reference, event, result, now);
      processed += 1;
    } catch (error) {
      logger.error?.("notification_dispatch_failed", {
        id: reference.id,
        code: error?.code || "internal",
      });
      await reference.update({
        estado_envio: "pendiente",
        actualizado_en: Timestamp.fromMillis(now),
        siguiente_intento: Timestamp.fromMillis(now + retryDelay(1)),
        ultimo_error: error?.code || "internal",
      }).catch(() => {});
    }
  }
  return {processed, skipped: false};
}

async function enqueueForAction({db, route, result, uid}) {
  if (!result) return [];
  const events = await eventsForAction({db, route, result, uid});
  const ids = [];
  for (const event of events) {
    const id = await enqueue(db, event);
    if (id) ids.push(id);
  }
  return ids;
}

async function afterAction({db, messaging, uid, route, result, logger = console}) {
  if (!messaging) return [];
  const ids = await enqueueForAction({db, route, result, uid});
  if (ids.length) await dispatchPending(db, messaging, {logger});
  return ids;
}

async function eventsForAction({db, route, result, uid}) {
  if (route === "/api/orders") {
    return [buildEvent({
      orderId: result.orderId,
      state: "pendiente",
      recipientUid: uid,
      orderNumber: result.number,
    })];
  }
  const action = /^\/api\/orders\/([\w-]{1,128})\/(cancel|assign|approve)$/.exec(route);
  if (action) {
    const orderId = action[1];
    const order = await db.doc(`pedidos/${orderId}`).get();
    if (!order.exists) return [];
    if (action[2] === "assign") {
      const delivery = await db.doc(`entregas/${result.deliveryId}`).get();
      const driverUid = delivery.get("repartidor_uid");
      if (!driverUid) return [];
      return [buildEvent({
        orderId,
        state: "asignada",
        recipientUid: driverUid,
        orderNumber: order.get("numero_comercial"),
      })];
    }
    // Solo una cancelación efectiva produce aviso. Las solicitudes, rechazos y
    // aprobaciones ya tienen su propio evento y no deben reenviarse.
    if (action[2] === "approve") {
      return [buildEvent({
        orderId,
        state: "aprobado",
        recipientUid: order.get("usuario_id"),
        orderNumber: order.get("numero_comercial"),
      })];
    }
    if (result.state !== "cancelado") return [];
    return [buildEvent({
      orderId,
      state: "cancelado",
      recipientUid: order.get("usuario_id"),
      orderNumber: order.get("numero_comercial"),
    })];
  }
  const transition = /^\/api\/deliveries\/([\w-]{1,128})\/transition$/.exec(route);
  if (transition) {
    const delivery = await db.doc(`entregas/${transition[1]}`).get();
    if (!delivery.exists) return [];
    const order = await db.doc(`pedidos/${delivery.get("id_pedido")}`).get();
    return [buildEvent({
      orderId: delivery.get("id_pedido"),
      state: result.state,
      recipientUid: order.get("usuario_id"),
      orderNumber: order.get("numero_comercial") || delivery.get("pedido_numero"),
    })];
  }
  return [];
}

function startDispatcher({db, messaging, intervalMs = 30_000, logger = console}) {
  if (!messaging) return null;
  let running = false;
  const tick = async () => {
    if (running) return;
    running = true;
    try {
      await dispatchPending(db, messaging, {logger});
    } catch (error) {
      logger.error?.("notification_dispatcher_failed", {code: error?.code || "internal"});
    } finally {
      running = false;
    }
  };
  const timer = setInterval(tick, intervalMs);
  timer.unref?.();
  void tick();
  return timer;
}

module.exports = {
  MAX_ATTEMPTS,
  CLAIM_TIMEOUT_MS,
  COLLECTION,
  DEVICES,
  eventId,
  retryDelay,
  messageFor,
  buildEvent,
  enqueue,
  enqueueInTransaction,
  enqueueSellersInTransaction,
  enqueueForAction,
  requeueStale,
  dispatchPending,
  afterAction,
  startDispatcher,
};
