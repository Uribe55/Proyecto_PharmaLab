"use strict";
const {test} = require("node:test");
const assert = require("node:assert/strict");
const {
  MAX_ATTEMPTS,
  eventId,
  retryDelay,
  messageFor,
  buildEvent,
} = require("../src/notifications");

test("el ID de evento es determinista y separa destinatarios", () => {
  const first = eventId({orderId: "ORD_1", state: "aprobado", recipientUid: "uid-a"});
  assert.equal(first, eventId({orderId: "ORD_1", state: "aprobado", recipientUid: "uid-a"}));
  assert.notEqual(first, eventId({orderId: "ORD_1", state: "aprobado", recipientUid: "uid-b"}));
  assert.notEqual(first, eventId({orderId: "ORD_2", state: "aprobado", recipientUid: "uid-a"}));
  assert.match(first, /^EVT_[a-f0-9]{40}$/);
});

test("la clave de ocurrencia distingue transiciones legítimas repetidas", () => {
  const base = {orderId: "ORD_1", state: "reprogramado", recipientUid: "uid-a"};
  const first = eventId({...base, eventKey: "1000"});
  const retry = eventId({...base, eventKey: "1000"});
  const second = eventId({...base, eventKey: "2000"});
  assert.equal(first, retry);
  assert.notEqual(first, second);
  assert.notEqual(first, eventId(base));
});

test("el evento conserva la clave de ocurrencia para deduplicar reintentos", () => {
  const event = buildEvent({
    orderId: "ORD_1",
    state: "aprobado",
    recipientUid: "uid-a",
    orderNumber: "PED001",
    now: 1_000,
    eventKey: "1000",
  });
  assert.equal(event.event_key, "1000");
  assert.equal(
    eventId({
      orderId: event.pedido_id,
      state: event.estado_pedido,
      recipientUid: event.uid,
      eventKey: event.event_key,
    }),
    eventId({orderId: "ORD_1", state: "aprobado", recipientUid: "uid-a", eventKey: "1000"}),
  );
});

test("los mensajes describen el estado sin exponer datos privados", () => {
  assert.match(messageFor("aprobado", "PED010"), /PED010/);
  assert.match(messageFor("asignada", "PED010"), /nueva entrega/i);
  assert.doesNotMatch(messageFor("entregado", "PED010"), /uid|token|fid/i);
});

test("el evento nace pendiente con reintento inmediato", () => {
  const event = buildEvent({
    orderId: "ORD_1",
    state: "pendiente",
    recipientUid: "uid-a",
    orderNumber: "PED001",
    now: 1_000,
  });
  assert.equal(event.estado_envio, "pendiente");
  assert.equal(event.intentos, 0);
  assert.equal(event.uid, "uid-a");
  assert.equal(event.mensaje, "Pedido PED001 recibido y en revisión.");
  assert.equal(event.siguiente_intento.toMillis(), 1_000);
});

test("el reintento crece y tiene un límite", () => {
  assert.equal(retryDelay(1), 60_000);
  assert.equal(retryDelay(2), 120_000);
  assert.ok(retryDelay(MAX_ATTEMPTS) <= 3_600_000);
  assert.ok(retryDelay(20) <= 3_600_000);
});
