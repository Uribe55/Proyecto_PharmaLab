"use strict";
const {test} = require("node:test");
const assert = require("node:assert/strict");
const {employeeLinkMatches, driverAssignable} = require("../src/employee_access");
const profile = {rol: "repartidor", estado: true, empleado_id: "EMP001", credencial_estado: "normal"};
const employee = {cargo: "Repartidor", estado: true, usuario_id: "driver"};
const assign = (p = profile, e = employee) => driverAssignable(p, e, "EMP001", "driver");
test("repartidor normal y legado pueden recibir entregas", () => {
  assert.equal(assign(), true);
  assert.equal(assign({rol: "repartidor", estado: true}), true);
  assert.equal(assign({...profile, credencial_desde: 123}), true);
});
test("no asigna credenciales restringidas o inválidas", () => {
  for (const state of ["temporal", "error", "restableciendo", "cambiando", null, "otro"]) {
    assert.equal(assign({...profile, credencial_estado: state}), false);
  }
  for (const since of [-1, 0.5, "123", null]) assert.equal(assign({...profile, credencial_desde: since}), false);
});
test("no asigna empleados inactivos ni perfiles incoherentes", () => {
  assert.equal(assign({...profile, estado: false}), false);
  assert.equal(assign({...profile, empleado_id: "EMP002"}), false);
  assert.equal(assign({...profile, rol: "vendedor"}), false);
  assert.equal(assign(profile, {...employee, estado: false}), false);
  assert.equal(assign(profile, {...employee, usuario_id: "other"}), false);
  assert.equal(assign(profile, {...employee, cargo: "Vendedor"}), false);
  assert.equal(driverAssignable(undefined, employee, "EMP001", "driver"), false);
});
test("vendedor requiere el vínculo y el cargo correctos", () => {
  const seller = {rol: "vendedor", estado: true, empleado_id: "EMP001"};
  assert.equal(employeeLinkMatches(seller, {...employee, cargo: "Vendedor"}, "EMP001", "driver"), true);
  assert.equal(employeeLinkMatches(seller, employee, "EMP001", "driver"), false);
});
