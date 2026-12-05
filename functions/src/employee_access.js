"use strict";
// Contrato compartido por las operaciones comerciales del backend Render.
const cargos = {vendedor: "Vendedor", repartidor: "Repartidor"};
function employeeLinkMatches(profile, employee, employeeId, uid) {
  return !!profile && !!employee && typeof uid === "string" && uid.length > 0 &&
    typeof employeeId === "string" && employeeId.length > 0 &&
    Object.hasOwn(cargos, profile.rol) && profile.estado === true &&
    employee.estado === true && employee.cargo === cargos[profile.rol] &&
    employee.usuario_id === uid &&
    (profile.empleado_id == null || profile.empleado_id === employeeId);
}
function driverAssignable(profile, employee, employeeId, uid) {
  // No se comprueba auth_time del candidato: no es el actor de la solicitud.
  // Un repartidor con revocación histórica puede volver a autenticarse.
  if (profile?.rol !== "repartidor" || !employeeLinkMatches(profile, employee, employeeId, uid)) return false;
  const state = Object.hasOwn(profile, "credencial_estado") ? profile.credencial_estado : "normal";
  const since = Object.hasOwn(profile, "credencial_desde") ? profile.credencial_desde : 0;
  return state === "normal" && Number.isInteger(since) && since >= 0;
}
module.exports = {employeeLinkMatches, driverAssignable};
