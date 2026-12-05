"use strict";
const {test, before, beforeEach, after} = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const {initializeApp, deleteApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, Timestamp} = require("firebase-admin/firestore");
const {initializeTestEnvironment, assertFails, assertSucceeds} = require("@firebase/rules-unit-testing");
const {doc, setDoc, updateDoc, getDoc, writeBatch, serverTimestamp} = require("firebase/firestore");
const {createServer} = require("../src/http_app");
const notifications = require("../src/notifications");
const {configuration} = require("../src/server");
assert.match(process.env.FIRESTORE_EMULATOR_HOST || "", /^127\.0\.0\.1:(8080|8085)$/);
assert.match(process.env.FIREBASE_AUTH_EMULATOR_HOST || "", /^127\.0\.0\.1:(9099|9098)$/);
const projectId = "demo-pharmalab", app = initializeApp({projectId}, "http-test");
const db = getFirestore(app), identities = {};
let server, base, env;
async function call(path, role = "cliente", body, extra = {}) {
  const response = await fetch(base + path, {method: body === undefined ? "GET" : "POST",
    headers: {Authorization: `Bearer ${identities[role]?.token || role}`, "Content-Type": "application/json", ...extra},
    ...(body === undefined ? {} : {body: JSON.stringify(body)})});
  return {status: response.status, timing: response.headers.get('server-timing'), body: await response.json()};
}
const order = (operationId = "operation-http", quantity = 7) => ({operationId, addressId: "DIR001", notes: "",
  items: [{productId: "P1", quantity, expectedPriceCents: 1000}, {productId: "P2", quantity: 1, expectedPriceCents: 2000}]});
async function waitFor(predicate, timeout = 3000) {
  const started = Date.now();
  while (Date.now() - started < timeout) {
    if (await predicate()) return;
    await new Promise((resolve) => setTimeout(resolve, 25));
  }
  throw new Error("Tiempo de espera agotado.");
}
before(async () => {
  env = await initializeTestEnvironment({projectId, firestore: {host: "127.0.0.1", port: Number(process.env.FIRESTORE_EMULATOR_HOST.split(':')[1]),
    rules: fs.readFileSync("../firestore.render.rules", "utf8")}});
  for (const role of ["cliente", "vendedor", "repartidor", "administrador", "otro", "otro_repartidor"]) {
    const response = await fetch('http://' + process.env.FIREBASE_AUTH_EMULATOR_HOST + '/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-key', {
      method: "POST", headers: {"Content-Type": "application/json"}, body: JSON.stringify({returnSecureToken: true})});
    const data = await response.json();
    assert.ok(data.idToken);
    identities[role] = {uid: data.localId, token: data.idToken};
  }
  server = createServer({db, auth: getAuth(app), limit: 600});
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  base = `http://127.0.0.1:${server.address().port}`;
});
beforeEach(async () => {
  await env.clearFirestore();
  const batch = db.batch();
  for (const [role, identity] of Object.entries(identities)) batch.set(db.doc(`usuarios/${identity.uid}`), {rol: role === "otro" ? "cliente" : role === "otro_repartidor" ? "repartidor" : role, estado: true});
  for (const role of ["vendedor", "repartidor", "otro_repartidor"]) batch.set(db.doc(`empleado/${role}`), {usuario_id: identities[role].uid, cargo: role === "vendedor" ? "Vendedor" : "Repartidor", estado: true});
  for (const [path, data] of Object.entries({
    "farmacia_cliente/FARM001": {usuario_id: identities.cliente.uid, estado: true, nombre_farmacia: "Prueba", responsable: "Cliente", telefono: "123"},
    "direcciones/DIR001": {id_cliente: "FARM001", direccion: "Calle", referencia: "", estado: true},
    "configuracion/contadores_pedidos": {ultimo_numero: 1, ultimo_id: "PED001", ultimo_documento_id: "PED001"},
    "productos/P1": {nombre: "Uno", precio: 10, estado: true, requiere_vencimiento: true, presentacion: "Caja", unidadMedida: "caja"},
    "productos/P2": {nombre: "Dos", precio: 20, estado: true, requiere_vencimiento: true, presentacion: "Caja", unidadMedida: "caja"},
    "lotes_productos/L1": {producto_id: "P1", cantidad_disponible: 5, fecha_vencimiento: Timestamp.fromDate(new Date("2035-01-01"))},
    "lotes_productos/L2": {producto_id: "P1", cantidad_disponible: 5, fecha_vencimiento: Timestamp.fromDate(new Date("2036-01-01"))},
    "lotes_productos/L3": {producto_id: "P2", cantidad_disponible: 20, fecha_vencimiento: Timestamp.fromDate(new Date("2035-01-01"))},
    "lotes_productos/EXPIRED": {producto_id: "P1", cantidad_disponible: 50, fecha_vencimiento: Timestamp.fromDate(new Date("2000-01-01"))},
  })) batch.set(db.doc(path), data);
  await batch.commit();
});
after(async () => { if (server) await new Promise((resolve) => server.close(resolve)); await env?.cleanup(); await deleteApp(app); });

test("configuración cerrada: pruebas nunca usan credenciales/base operacional", () => {
  assert.throws(() => configuration({PHARMALAB_ENV: "test", FIREBASE_PROJECT_ID: "proyecto-pharmalab"}));
  assert.throws(() => configuration({PHARMALAB_ENV: "production", NODE_ENV: "production", FIREBASE_PROJECT_ID: "proyecto-pharmalab", GOOGLE_APPLICATION_CREDENTIALS: "secret", FIRESTORE_EMULATOR_HOST: "localhost:8080"}));
  assert.throws(() => configuration({}));
  assert.equal(configuration({PHARMALAB_ENV: "test", FIREBASE_PROJECT_ID: projectId, FIRESTORE_EMULATOR_HOST: "localhost:8080", FIREBASE_AUTH_EMULATOR_HOST: "localhost:9099"}).production, false);
});
test("health no consulta Firebase; errores no exponen detalles internos", async () => {
  const health = createServer({db: {}, auth: {}});
  await new Promise((resolve) => health.listen(0, "127.0.0.1", resolve));
  try { assert.deepEqual(await (await fetch(`http://127.0.0.1:${health.address().port}/health`)).json(), {status: "ok"}); }
  finally { await new Promise((resolve) => health.close(resolve)); }
  assert.equal((await call("/api/orders", "invalid", order())).status, 401);
  assert.equal((await call("/api/orders", "vendedor", order())).status, 403);
  await db.doc(`usuarios/${identities.cliente.uid}`).update({estado: false});
  assert.equal((await call("/api/orders", "cliente", order())).status, 403);
});
test("HTTP real: dos productos, FEFO, lotes múltiples, idempotencia y recuperación", async () => {
  const response = await call("/api/orders", "cliente", order()); assert.equal(response.status, 200);
  assert.equal(response.body.order.lineas.length, 2);
  assert.equal(response.body.order.estado, 'pendiente');
  assert.ok(typeof response.body.order.fecha_pedido === 'string');
  assert.match(response.timing, /processing;dur=[0-9.]+/);
  const result = response.body.data;
  assert.equal((await db.doc("lotes_productos/L1").get()).get("cantidad_disponible"), 0);
  assert.equal((await db.doc("lotes_productos/L2").get()).get("cantidad_disponible"), 3);
  assert.equal((await db.doc("lotes_productos/EXPIRED").get()).get("cantidad_disponible"), 50);
  assert.deepEqual((await call("/api/orders", "cliente", order())).body.data, result);
  assert.deepEqual((await call("/api/operations/operation-http")).body.data, result);
  assert.equal((await call("/api/orders", "cliente", order("operation-http", 8))).status, 409);
  assert.equal((await call("/api/operations/operation-http", "otro")).status, 403);
});
test("precio manipulado y compras concurrentes no sobrevendidas", async () => {
  const manipulated = order(); manipulated.items[0].expectedPriceCents = 1;
  assert.equal((await call("/api/orders", "cliente", manipulated)).status, 412);
  const responses = await Promise.all([call("/api/orders", "cliente", order("race-a")), call("/api/orders", "cliente", order("race-b"))]);
  assert.deepEqual(responses.map((v) => v.status).sort(), [200, 412]);
});
test("cancelación restaura exactamente cada lote una vez y verifica propietario", async () => {
  const id = (await call("/api/orders", "cliente", order())).body.data.orderId;
  const path = `/api/orders/${id}/cancel`, body = {action: "cancel", reason: "Prueba"};
  assert.equal((await call(path, "otro", body)).status, 403);
  assert.equal((await call(path, "cliente", body)).status, 200);
  assert.equal((await call(path, "cliente", body)).status, 200);
  for (const lot of ["L1", "L2"]) assert.equal((await db.doc(`lotes_productos/${lot}`).get()).get("cantidad_disponible"), 5);
});
test("cuatro roles: aprobación, asignación y entrega; empleado bloqueado rechazado", async () => {
  const id = (await call("/api/orders", "cliente", order())).body.data.orderId;
  assert.equal((await call(`/api/orders/${id}/approve`, "cliente", {})).status, 403);
  assert.equal((await call(`/api/orders/${id}/approve`, "administrador", {})).status, 200);
  await db.doc("empleado/vendedor").update({estado: false});
  assert.equal((await call(`/api/orders/${id}/assign`, "vendedor", {employeeId: "repartidor"})).status, 403);
  await db.doc("empleado/vendedor").update({estado: true});
  const assigned = await call(`/api/orders/${id}/assign`, "vendedor", {employeeId: "repartidor"}); assert.equal(assigned.status, 200);
  const driverDb = env.authenticatedContext(identities.repartidor.uid).firestore();
  await assertSucceeds(getDoc(doc(driverDb, `entregas/${assigned.body.data.deliveryId}`)));
  await assertFails(getDoc(doc(driverDb, `pedidos/${id}`))); // El repartidor no recibe precios.
  const path = `/api/deliveries/${assigned.body.data.deliveryId}/transition`;
  assert.equal((await call(path, "cliente", {state: "en_ruta"})).status, 403);
  assert.equal((await call(path, "otro_repartidor", {state: "en_ruta"})).status, 403);
  assert.equal((await call(path, "repartidor", {state: "entregado"})).status, 412);
  assert.equal((await call(path, "repartidor", {state: "en_ruta"})).status, 200);
  assert.equal((await call(path, "repartidor", {state: "en_ruta"})).status, 200);
  const enRoute = await db.doc(`pedidos/${id}`).get();
  assert.equal(enRoute.get('estado'), 'en_ruta');
  assert.ok(enRoute.get('fecha_despacho'));
  assert.equal((await db.doc('lotes_productos/L2').get()).get('cantidad_disponible'), 3);
  assert.equal((await call(path, "repartidor", {state: "entregado"})).status, 200);
});
test("asignación rechaza credencial restringida o vínculo incoherente sin crear entrega", async () => {
  const id = (await call("/api/orders", "cliente", order())).body.data.orderId;
  assert.equal((await call(`/api/orders/${id}/approve`, "administrador", {})).status, 200);
  const user = db.doc(`usuarios/${identities.repartidor.uid}`);
  const assign = () => call(`/api/orders/${id}/assign`, "vendedor", {employeeId: "repartidor"});
  for (const state of ["temporal", "error", "cambiando", "restableciendo"]) {
    await user.update({credencial_estado: state});
    assert.equal((await assign()).status, 412);
  }
  await user.update({credencial_estado: "normal", empleado_id: "otro"});
  assert.equal((await assign()).status, 412);
  await user.update({empleado_id: "repartidor"});
  const duplicate = db.doc("empleado/duplicate-driver");
  await duplicate.set({usuario_id: identities.repartidor.uid, cargo: "Repartidor", estado: true});
  assert.equal((await assign()).status, 412);
  assert.equal((await db.collection("entregas").get()).size, 0);
  await duplicate.delete();
  assert.equal((await assign()).status, 200);
});

test("reglas Render bloquean bypass de clientes y conservan lectura de roles", async () => {
  const result = await call("/api/orders", "cliente", order()), id = result.body.data.orderId;
  for (const role of ["cliente", "vendedor", "administrador"]) {
    const client = env.authenticatedContext(identities[role].uid).firestore();
    await assertSucceeds(getDoc(doc(client, `pedidos/${id}`)));
    await assertFails(setDoc(doc(client, "pedidos/falso"), {schema_version: "transactional_multi_v1"}));
    await assertFails(updateDoc(doc(client, `pedidos/${id}`), {total: 1}));
    const batch = writeBatch(client);
    batch.update(doc(client, `pedidos/${id}`), {estado: "aprobado", aprobado_por: identities[role].uid, fecha_aprobacion: serverTimestamp()});
    batch.set(doc(client, `pedidos/${id}/historial_estado/APROBACION`), {estado_anterior: "pendiente", estado_nuevo: "aprobado", id_usuario: identities[role].uid, fecha_cambio: serverTimestamp()});
    await assertFails(batch.commit());
  }
  const client = env.authenticatedContext(identities.cliente.uid).firestore();
  await assertFails(updateDoc(doc(client, "lotes_productos/L1"), {cantidad_disponible: 100}));
});
test("dispositivos FCM: solo el UID propietario registra su instalación", async () => {
  const client = env.authenticatedContext(identities.cliente.uid).firestore();
  await assertSucceeds(setDoc(doc(client, "dispositivos_fcm/FID_OWN"), {
    uid: identities.cliente.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  const other = env.authenticatedContext(identities.otro.uid).firestore();
  await assertFails(setDoc(doc(other, "dispositivos_fcm/FID_FOREIGN"), {
    uid: identities.cliente.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  await assertFails(getDoc(doc(other, "dispositivos_fcm/FID_OWN")));
});

test("dispositivos FCM: un documento por cuenta evita el bloqueo tras logout sin red", async () => {
  const a = env.authenticatedContext(identities.cliente.uid).firestore();
  // Cuenta A activa con el documento histórico (ID = FID) y su documento por cuenta.
  await assertSucceeds(setDoc(doc(a, "dispositivos_fcm/FID_OFFLINE"), {
    uid: identities.cliente.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(a, `dispositivos_fcm/FID_OFFLINE__${identities.cliente.uid}`), {
    uid: identities.cliente.uid, fid: "FID_OFFLINE", activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  const b = env.authenticatedContext(identities.otro.uid).firestore();
  // B no puede reclamar el documento histórico activo de A...
  await assertFails(setDoc(doc(b, "dispositivos_fcm/FID_OFFLINE"), {
    uid: identities.otro.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  // ...pero sí puede registrar su propio documento por cuenta.
  await assertSucceeds(setDoc(doc(b, `dispositivos_fcm/FID_OFFLINE__${identities.otro.uid}`), {
    uid: identities.otro.uid, fid: "FID_OFFLINE", activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  // Tampoco puede modificar el documento por cuenta de A.
  await assertFails(updateDoc(doc(b, `dispositivos_fcm/FID_OFFLINE__${identities.cliente.uid}`), {
    activo: false, actualizado: serverTimestamp(),
  }));
});

test("límite de cuerpo, CORS y límite por usuario", async () => {
  assert.equal((await call("/api/orders", "cliente", {...order(), notes: "x".repeat(70000)})).status, 400);
  assert.equal((await call("/api/orders", "cliente", order(), {Origin: "https://malicioso.invalid"})).status, 403);
  const limited = createServer({db, auth: getAuth(app), limit: 1});
  await new Promise((resolve) => limited.listen(0, "127.0.0.1", resolve));
  try {
    const url = `http://127.0.0.1:${limited.address().port}/api/operations/missing`;
    const headers = {Authorization: `Bearer ${identities.cliente.token}`};
    assert.equal((await fetch(url, {headers})).status, 200);
    assert.equal((await fetch(url, {headers})).status, 429);
  } finally { await new Promise((resolve) => limited.close(resolve)); }
});

test("respuesta perdida después del commit se recupera sin duplicar el pedido", async () => {
  let socket, interrupted = false;
  const transportDb = {doc: db.doc.bind(db), collection: db.collection.bind(db), runTransaction: async (fn) => {
    const result = await db.runTransaction(fn);
    if (!interrupted) { interrupted = true; socket.destroy(); }
    return result;
  }};
  const interruptedServer = createServer({db: transportDb, auth: getAuth(app)});
  interruptedServer.on("request", (request) => { socket = request.socket; });
  await new Promise((resolve) => interruptedServer.listen(0, "127.0.0.1", resolve));
  try {
    const url = `http://127.0.0.1:${interruptedServer.address().port}/api/orders`;
    await assert.rejects(fetch(url, {method: "POST", headers: {Authorization: `Bearer ${identities.cliente.token}`, "Content-Type": "application/json"}, body: JSON.stringify(order("lost-response"))}));
    const recovered = await call("/api/operations/lost-response");
    assert.ok(recovered.body.data.orderId);
    assert.deepEqual((await call("/api/orders", "cliente", order("lost-response"))).body.data, recovered.body.data);
    assert.equal((await db.collection("pedidos").get()).size, 1);
    assert.equal((await db.doc("lotes_productos/L2").get()).get("cantidad_disponible"), 3);
  } finally { await new Promise((resolve) => interruptedServer.close(resolve)); }
});

test("emisor FCM encola una vez y envía solo al UID destinatario", async () => {
  const sent = [];
  const messaging = {send: async (message) => { sent.push(message); return "message-id"; }};
  const notifyServer = createServer({db, auth: getAuth(app), limit: 600, messaging});
  await new Promise((resolve) => notifyServer.listen(0, "127.0.0.1", resolve));
  const notifyBase = `http://127.0.0.1:${notifyServer.address().port}`;
  const notify = async (path, role, body) => {
    const response = await fetch(notifyBase + path, {method: "POST",
      headers: {Authorization: `Bearer ${identities[role].token}`, "Content-Type": "application/json"},
      body: JSON.stringify(body)});
    return {status: response.status, body: await response.json()};
  };
  try {
    await db.doc("dispositivos_fcm/FID_CLIENT").set({uid: identities.cliente.uid, activo: true});
    await db.doc("dispositivos_fcm/FID_OTHER").set({uid: identities.otro.uid, activo: true});
    await db.doc("dispositivos_fcm/FID_SELLER").set({uid: identities.vendedor.uid, activo: true});
    const created = await notify("/api/orders", "cliente", order("notify-1"));
    assert.equal(created.status, 200);
    assert.equal((await notify("/api/orders", "cliente", order("notify-1"))).status, 200);
    await waitFor(() => sent.some((message) => message.data.uid === identities.cliente.uid));
    await new Promise((resolve) => setTimeout(resolve, 100));
    const clientMessages = sent.filter((message) => message.data.uid === identities.cliente.uid);
    assert.equal(clientMessages.length, 1);
    assert.equal(clientMessages[0].fid, "FID_CLIENT");
    assert.equal(clientMessages[0].data.pedido_numero, "PED002");
    // Mensaje solo de datos: Android no puede mostrarlo sin pasar por el
    // filtro de UID del cliente.
    assert.equal(clientMessages[0].notification, undefined);
    assert.equal(clientMessages[0].android.priority, "high");
    assert.equal(clientMessages[0].data.mensaje, "Pedido PED002 recibido y en revisión.");
    const outbox = await db.collection("notificaciones_outbox").get();
    const clientEvents = outbox.docs.filter((doc) => doc.get("uid") === identities.cliente.uid);
    assert.equal(clientEvents.length, 1);
    assert.equal(clientEvents[0].get("estado_envio"), "enviado");
    await waitFor(async () => {
      const tasks = await db.collection("notificaciones_outbox").where("tipo", "==", "pedido_nuevo_vendedores").get();
      return tasks.size === 1 && tasks.docs[0].get("estado_envio") === "enviado";
    });
    await notifications.dispatchPending(db, messaging);
    const sellerMessages = sent.filter((message) => message.data.uid === identities.vendedor.uid);
    assert.equal(sellerMessages.length, 1);
    assert.match(sellerMessages[0].data.mensaje, /Nuevo pedido PED002/);
    assert.equal(sent.some((message) => message.data.uid === identities.otro.uid), false);
    const approve = `/api/orders/${created.body.data.orderId}/approve`;
    assert.equal((await notify(approve, "vendedor", {})).status, 200);
    await waitFor(() => sent.some((message) => message.data.estado === "aprobado"));
    assert.equal((await notify(approve, "vendedor", {})).status, 200);
    await notifications.dispatchPending(db, messaging);
    const approved = sent.filter((message) => message.data.estado === "aprobado");
    assert.equal(approved.length, 1);
    assert.equal(approved[0].data.uid, identities.cliente.uid);
    assert.equal(approved[0].notification, undefined);
  } finally {
    await new Promise((resolve) => notifyServer.close(resolve));
  }
});

test("FCM sin dispositivo reintenta, entrega tras registro y limita la espera", async () => {
  const now = Date.now();
  const sent = [];
  const messaging = {send: async (message) => { sent.push(message); return "ok"; }};
  const id = await notifications.enqueue(db, notifications.buildEvent({
    orderId: "ORD_NO_DEVICE", state: "aprobado", recipientUid: identities.cliente.uid,
    orderNumber: "PED901", now,
  }), now);
  const ref = db.doc(`notificaciones_outbox/${id}`);
  await notifications.dispatchPending(db, messaging, {now});
  assert.equal(sent.length, 0);
  assert.equal((await ref.get()).get("estado_envio"), "pendiente");
  assert.equal((await ref.get()).get("detalle"), "sin_dispositivos");
  await db.doc("dispositivos_fcm/FID_LATE").set({uid: identities.cliente.uid, activo: true});
  await notifications.dispatchPending(db, messaging, {now: now + notifications.retryDelay(1)});
  assert.equal(sent.length, 1);
  assert.equal(sent[0].data.uid, identities.cliente.uid);
  const delivered = await ref.get();
  assert.equal(delivered.get("estado_envio"), "enviado");
  assert.equal(delivered.get("detalle"), "completo");
  assert.equal(delivered.get("ultimo_error"), undefined);
  const orphan = await notifications.enqueue(db, notifications.buildEvent({
    orderId: "ORD_ORPHAN", state: "aprobado", recipientUid: "uid_sin_dispositivo", now,
  }), now);
  await db.doc(`notificaciones_outbox/${orphan}`).update({intentos: notifications.MAX_ATTEMPTS - 1});
  await notifications.dispatchPending(db, messaging, {now});
  assert.equal((await db.doc(`notificaciones_outbox/${orphan}`).get()).get("estado_envio"), "fallido");
});

test("FCM vendedores: filtra vínculos y recupera expansión sin duplicar avisos", async () => {
  const batch = db.batch();
  for (const kind of ["inactivo", "restringido", "duplicado", "sin_vinculo"]) {
    batch.set(db.doc(`usuarios/${kind}`), {rol: "vendedor", estado: kind !== "inactivo",
      credencial_estado: kind === "restringido" ? "error" : "normal"});
    if (kind !== "sin_vinculo") batch.set(db.doc(`empleado/${kind}`), {usuario_id: kind, cargo: "Vendedor", estado: true});
  }
  batch.set(db.doc("empleado/duplicado_extra"), {usuario_id: "duplicado", cargo: "Repartidor", estado: true});
  await batch.commit();
  const initial = db.batch();
  const id = notifications.enqueueSellersInTransaction(initial, db, {
    orderId: "ORD_SELLER", state: "pendiente", orderNumber: "PED_TEST", eventKey: "creation", now: Date.now(),
  });
  await initial.commit();
  await notifications.dispatchPending(db, {send: async () => "ok"});
  const children = await db.collection("notificaciones_outbox").where("tipo", "==", "pedido_estado").get();
  assert.deepEqual(children.docs.map((doc) => doc.get("uid")), [identities.vendedor.uid]);
  const child = children.docs[0];
  await child.ref.update({estado_envio: "enviado"});
  await db.doc(`notificaciones_outbox/${id}`).update({estado_envio: "pendiente"});
  await notifications.dispatchPending(db, {send: async () => { throw new Error("No debe reenviar"); }});
  assert.equal((await child.ref.get()).get("estado_envio"), "enviado");
  assert.equal((await db.collection("notificaciones_outbox").where("tipo", "==", "pedido_estado").get()).size, 1);
});

test("recupera eventos varados en enviando tras un reinicio de Render", async () => {
  const sent = [];
  const messaging = {send: async (message) => { sent.push(message); return "message-id"; }};
  await db.doc("dispositivos_fcm/FID_RECOVER").set({uid: identities.cliente.uid, activo: true});
  const old = Timestamp.fromMillis(Date.now() - notifications.CLAIM_TIMEOUT_MS - 60_000);
  await db.doc("notificaciones_outbox/EVT_RECOVER").set({
    tipo: "pedido_estado", pedido_id: "ORD_R", estado_pedido: "aprobado",
    uid: identities.cliente.uid, numero_comercial: "PED900", titulo: "PharmaLab",
    mensaje: "Pedido PED900 aprobado.", estado_envio: "enviando", intentos: 1,
    creado_en: old, siguiente_intento: old, actualizado_en: old,
  });
  const result = await notifications.dispatchPending(db, messaging, {limit: 10});
  assert.equal(result.processed, 1);
  assert.equal(sent.length, 1);
  const recovered = await db.doc("notificaciones_outbox/EVT_RECOVER").get();
  assert.equal(recovered.get("estado_envio"), "enviado");
});

test("no roba un envío en curso que aún no venció", async () => {
  const sent = [];
  const messaging = {send: async (message) => { sent.push(message); return "message-id"; }};
  await db.doc("dispositivos_fcm/FID_LIVE").set({uid: identities.cliente.uid, activo: true});
  const now = Timestamp.fromMillis(Date.now());
  await db.doc("notificaciones_outbox/EVT_LIVE").set({
    tipo: "pedido_estado", pedido_id: "ORD_L", estado_pedido: "aprobado",
    uid: identities.cliente.uid, numero_comercial: "PED901", titulo: "PharmaLab",
    mensaje: "Pedido PED901 aprobado.", estado_envio: "enviando", intentos: 1,
    creado_en: now, siguiente_intento: now, actualizado_en: now,
  });
  const result = await notifications.dispatchPending(db, messaging, {limit: 10});
  assert.equal(result.processed, 0);
  assert.equal(sent.length, 0);
  assert.equal((await db.doc("notificaciones_outbox/EVT_LIVE").get()).get("estado_envio"), "enviando");
});

test("envía una sola notificación aunque existan documento histórico y por cuenta", async () => {
  const sent = [];
  const messaging = {send: async (message) => { sent.push(message); return "message-id"; }};
  const uid = identities.cliente.uid;
  await db.doc("dispositivos_fcm/FID_DUP").set({uid, activo: true, plataforma: "android"});
  await db.doc(`dispositivos_fcm/FID_DUP__${uid}`).set({uid, fid: "FID_DUP", activo: true, plataforma: "android"});
  const now = Timestamp.fromMillis(Date.now());
  await db.doc("notificaciones_outbox/EVT_DUP").set({
    tipo: "pedido_estado", pedido_id: "ORD_D", estado_pedido: "aprobado",
    uid, numero_comercial: "PED902", titulo: "PharmaLab",
    mensaje: "Pedido PED902 aprobado.", estado_envio: "pendiente", intentos: 0,
    creado_en: now, siguiente_intento: now, actualizado_en: now,
  });
  const result = await notifications.dispatchPending(db, messaging, {limit: 10});
  assert.equal(result.processed, 1);
  assert.equal(sent.length, 1);
  assert.equal(sent[0].fid, "FID_DUP");
  assert.equal(sent[0].data.uid, uid);
});

test("dispositivos FCM: una instalación desactivada puede reasociarse a otra cuenta", async () => {
  const first = env.authenticatedContext(identities.cliente.uid).firestore();
  await assertSucceeds(setDoc(doc(first, "dispositivos_fcm/FID_SWITCH"), {
    uid: identities.cliente.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(doc(first, "dispositivos_fcm/FID_SWITCH"), {
    activo: false, actualizado: serverTimestamp(),
  }));
  const second = env.authenticatedContext(identities.otro.uid).firestore();
  await assertSucceeds(setDoc(doc(second, "dispositivos_fcm/FID_SWITCH"), {
    uid: identities.otro.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
  // Una instalación activa no puede ser reclamada por un tercero.
  const third = env.authenticatedContext(identities.vendedor.uid).firestore();
  await assertFails(setDoc(doc(third, "dispositivos_fcm/FID_SWITCH"), {
    uid: identities.vendedor.uid, activo: true, plataforma: "android", actualizado: serverTimestamp(),
  }));
});

test("npm start ejecuta el servidor real con configuración demo segura", async () => {
  const {execFile} = require("node:child_process");
  const output = await new Promise((resolve, reject) => execFile(process.execPath,
    [process.env.npm_execpath, "start", "--", "--smoke-test"], {
      env: {...process.env, PHARMALAB_ENV: "test", NODE_ENV: "test", FIREBASE_PROJECT_ID: projectId, PORT: "3017", GOOGLE_APPLICATION_CREDENTIALS: ""},
      timeout: 20000,
    }, (error, stdout) => error ? reject(error) : resolve(stdout)));
  assert.match(output, /npm start smoke: \/health OK/);
});
