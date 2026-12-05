"use strict";
const {randomBytes} = require("node:crypto");
const fail = (code, message) => { throw Object.assign(new Error(message), {code}); };
const id = v => typeof v === "string" && /^[\w-]{1,128}$/.test(v);
const roles = new Set(["vendedor", "repartidor", "administrador"]);
const cargo = {vendedor: "Vendedor", repartidor: "Repartidor", administrador: "Administrador"};
const seconds = () => Math.floor(Date.now() / 1000);
const validTime = (profile, token) => {
  const min = Object.hasOwn(profile, "credencial_desde") ? profile.credencial_desde : 0;
  return Number.isInteger(min) && min >= 0 && (min === 0 || (Number.isInteger(token.auth_time) && token.auth_time >= min));
};
function credentialsAllowed(profile, token = {}) {
  return (Object.hasOwn(profile, "credencial_estado") ? profile.credencial_estado : "normal") === "normal" && validTime(profile, token);
}
function recent(token) {
  if (!Number.isInteger(token.auth_time) || seconds() - token.auth_time > 300 || token.auth_time > seconds() + 5) {
    fail("unauthenticated", "Vuelve a iniciar sesión antes de realizar esta operación.");
  }
}
async function linked(tx, db, uid) {
  const ref = db.doc(`usuarios/${uid}`), snap = await tx.get(ref), profile = snap.data();
  if (!profile || !roles.has(profile.rol) || profile.estado !== true) fail("permission-denied", "Empleado activo requerido.");
  const matches = await tx.get(db.collection("empleado").where("usuario_id", "==", uid).limit(2));
  if (matches.size !== 1) fail("failed-precondition", "Vínculo de empleado inconsistente.");
  const employee = matches.docs[0];
  if ((profile.empleado_id != null && profile.empleado_id !== employee.id) || employee.get("estado") !== true || employee.get("cargo") !== cargo[profile.rol]) {
    fail("failed-precondition", "Vínculo de empleado inconsistente.");
  }
  return {ref, profile};
}
// Solo el servidor escribe estas banderas. Los estados intermedios cierran acceso.
async function reserve(db, token, target, mode, reason) {
  const op = randomBytes(16).toString("hex");
  return db.runTransaction(async tx => {
    if (mode === "reset") {
      const actor = (await tx.get(db.doc(`usuarios/${token.uid}`))).data();
      if (!actor || actor.rol !== "administrador" || actor.estado !== true || !credentialsAllowed(actor, token) || target === token.uid) fail("permission-denied", "Administrador activo requerido.");
    }
    const {ref, profile} = await linked(tx, db, target);
    const state = profile.credencial_estado ?? "normal";
    if (mode === "reset") {
      if (profile.rol === "administrador") fail("permission-denied", "La recuperación de administradores requiere al responsable de Firebase.");
      if (!["normal", "temporal", "error"].includes(state)) fail("failed-precondition", "Hay una operación de credenciales pendiente. Contacta al responsable técnico.");
    } else if (state !== "temporal" || !validTime(profile, token)) {
      fail("failed-precondition", "Inicia sesión con la contraseña temporal vigente.");
    }
    const audit = ref.collection("historial_credenciales").doc(op);
    tx.update(ref, {credencial_estado: mode === "reset" ? "restableciendo" : "cambiando", credencial_operacion: op});
    tx.create(audit, {actor_uid: token.uid, empleado_uid: target, tipo: mode, motivo: reason, fecha_inicio: new Date(), resultado: "pendiente"});
    return {ref, audit, op, email: profile.correo};
  });
}
async function finish(db, reserved, state, result) {
  await db.runTransaction(async tx => {
    const snap = await tx.get(reserved.ref);
    if (snap.get("credencial_operacion") !== reserved.op) fail("failed-precondition", "Operación de credenciales inconsistente.");
    tx.update(reserved.ref, {credencial_estado: state, credencial_desde: seconds() + 1});
    tx.update(reserved.audit, {resultado: result, fecha_fin: new Date()});
  });
}
async function perform(db, auth, token, target, mode, reason, password) {
  recent(token);
  const reserved = await reserve(db, token, target, mode, reason);
  try {
    const account = await auth.getUser(target);
    if (account.disabled || !account.email || (typeof reserved.email === "string" && reserved.email.toLowerCase() !== account.email.toLowerCase())) throw new Error("Cuenta Auth no disponible");
    await auth.updateUser(target, {password});
    await auth.revokeRefreshTokens(target);
    await finish(db, reserved, mode === "reset" ? "temporal" : "normal", "completado");
  } catch (_) {
    // No exponer mensajes SDK, contraseñas ni tokens. Si falla el cierre,
    // permanece bloqueado; jamás desbloquear una operación incierta.
    try { await finish(db, reserved, "error", "error"); } catch (_) { /* bloqueo conservado */ }
    fail("unavailable", "No se confirmó la operación. La cuenta queda restringida; contacta al administrador antes de reintentar.");
  }
  return {estado: mode === "reset" ? "temporal" : "normal"};
}
async function resetEmployeePassword(db, auth, token, target, body) {
  if (!id(target) || !id(token.uid) || typeof body.motivo !== "string" || !body.motivo.trim() || body.motivo.length > 500) fail("invalid-argument", "Indica empleado y motivo (hasta 500 caracteres).");
  const password = `PL-TMP!a7-${randomBytes(24).toString("base64url")}`;
  const result = await perform(db, auth, token, target, "reset", body.motivo.trim(), password);
  return {...result, passwordTemporal: password};
}
async function changeEmployeePassword(db, auth, token, body) {
  const password = body.password;
  if (!id(token.uid) || typeof password !== "string" || password.length < 12 || password.length > 128 || password.startsWith("PL-TMP!") || !/[a-z]/.test(password) || !/[A-Z]/.test(password) || !/[0-9]/.test(password)) fail("invalid-argument", "Usa 12 a 128 caracteres, mayúscula, minúscula y número.");
  return perform(db, auth, token, token.uid, "change", "Cambio obligatorio de contraseña", password);
}
module.exports = {credentialsAllowed, resetEmployeePassword, changeEmployeePassword};
