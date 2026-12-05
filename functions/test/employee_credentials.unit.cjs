"use strict";
const test = require('node:test');
const assert = require('node:assert/strict');
const {credentialsAllowed, resetEmployeePassword, changeEmployeePassword} = require('../src/employee_credentials');
const now = () => Math.floor(Date.now()/1000);
const token = uid => ({uid, auth_time: now()});
// Doble de Firestore/Auth: prueba la lógica del módulo, no los SDK ni reglas.
function fixture() {
  const rows = new Map(Object.entries({
    'usuarios/admin': {rol:'administrador',estado:true},
    'usuarios/driver': {rol:'repartidor',estado:true,empleado_id:'EMP002',correo:'driver@rep.pharma.com'},
    'usuarios/otheradmin': {rol:'administrador',estado:true,empleado_id:'EMP003'},
    'usuarios/client': {rol:'cliente',estado:true},
    'empleado/EMP002': {usuario_id:'driver',cargo:'Repartidor',estado:true},
    'empleado/EMP003': {usuario_id:'otheradmin',cargo:'Administrador',estado:true},
  }));
  const ref = path => ({path, collection: name => ({doc: id => ref(`${path}/${name}/${id}`)})});
  const snap = (path,data) => ({id:path.split('/').at(-1),data:()=>data,get:k=>data?.[k]});
  const db = {
    doc: ref,
    collection: name => ({where: (_k,_op,uid) => ({limit: ()=>({name,uid})})}),
    runTransaction: async fn => {
      const writes = [];
      const tx = {
        get: async r => {
          if(r.path) return snap(r.path, rows.get(r.path));
          const docs = [...rows].filter(([p,v])=>p.startsWith(r.name+'/')&&v.usuario_id===r.uid).map(([p,v])=>snap(p,v));
          return {size:docs.length,docs};
        },
        create: (r,data)=>writes.push(()=>{assert.ok(!rows.has(r.path));rows.set(r.path,data);}),
        update: (r,data)=>writes.push(()=>{assert.ok(rows.has(r.path));rows.set(r.path,{...rows.get(r.path),...data});}),
      };
      const result = await fn(tx); writes.forEach(w=>w());return result;
    },
  };
  const calls = [];
  const auth = {getUser:async()=>({email:'driver@rep.pharma.com',disabled:false}), updateUser:async(uid,data)=>{calls.push(['update',uid,data.password]);}, revokeRefreshTokens:async uid=>calls.push(['revoke',uid])};
  return {db,auth,rows,calls};
}
const reason = {motivo:'Prueba ficticia'};
test('perfiles heredados conservan acceso y credenciales pendientes o tokens antiguos se bloquean',()=>{
  assert.equal(credentialsAllowed({},{}),true);
  assert.equal(credentialsAllowed({credencial_estado:'temporal'},token('driver')),false);
  assert.equal(credentialsAllowed({credencial_estado:'restableciendo'},token('driver')),false);
  assert.equal(credentialsAllowed({credencial_estado:'normal',credencial_desde:123},{auth_time:122}),false);
  assert.equal(credentialsAllowed({credencial_estado:'normal',credencial_desde:123},{auth_time:123}),true);
});
test('reset autorizado, contraseña aleatoria, revocación y auditoría sin secretos',async()=>{
  const {db,auth,rows,calls}=fixture();
  const result=await resetEmployeePassword(db,auth,token('admin'),'driver',reason);
  assert.match(result.passwordTemporal,/^PL-TMP!/);
  assert.equal(rows.get('usuarios/driver').credencial_estado,'temporal');
  assert.deepEqual(calls[1],['revoke','driver']);
  assert.equal(calls[0][2],result.passwordTemporal);
  assert.ok(!JSON.stringify([...rows]).includes(result.passwordTemporal));
  const audit=[...rows].find(([p])=>p.includes('/historial_credenciales/'))[1];
  assert.equal(audit.actor_uid,'admin'); assert.equal(audit.resultado,'completado');
});
test('rechaza no admin, auto reset, administrador objetivo, sesión antigua y motivo vacío',async()=>{
  const {db,auth,calls}=fixture();
  for (const [actor,target,body] of [['client','driver',reason],['admin','admin',reason],['admin','otheradmin',reason],['admin','driver',{motivo:' '} ]])
    await assert.rejects(resetEmployeePassword(db,auth,token(actor),target,body));
  await assert.rejects(resetEmployeePassword(db,auth,{uid:'admin',auth_time:now()-301},'driver',reason),{code:'unauthenticated'});
  assert.equal(calls.length,0);
});
test('cambio solo temporal vigente; contraseña nueva no usa prefijo temporal',async()=>{
  const {db,auth,rows}=fixture();
  const res=await resetEmployeePassword(db,auth,token('admin'),'driver',reason);
  await assert.rejects(changeEmployeePassword(db,auth,token('driver'),{password:'NuevaClave12345'}),{code:'failed-precondition'});
  // Representa una autenticación posterior al umbral de revocación.
  rows.get('usuarios/driver').credencial_desde=now();
  await assert.rejects(changeEmployeePassword(db,auth,token('driver'),{password:res.passwordTemporal}),{code:'invalid-argument'});
  await changeEmployeePassword(db,auth,token('driver'),{password:'NuevaClave12345'});
  assert.equal(rows.get('usuarios/driver').credencial_estado,'normal');
  assert.ok(!JSON.stringify([...rows]).includes('NuevaClave12345'));
  assert.equal(credentialsAllowed(rows.get('usuarios/driver'),token('driver')),false);
});
test('fallo parcial en Auth mantiene la cuenta restringida',async()=>{
  const {db,auth,rows}=fixture();
  auth.revokeRefreshTokens=async()=>{throw new Error('falla simulada');};
  await assert.rejects(resetEmployeePassword(db,auth,token('admin'),'driver',reason),{code:'unavailable'});
  assert.equal(rows.get('usuarios/driver').credencial_estado,'error');
  assert.equal(credentialsAllowed(rows.get('usuarios/driver'),token('driver')),false);
});
test('operación pendiente no se repite ni desactiva otra cuenta',async()=>{
  const {db,auth,rows,calls}=fixture();
  rows.get('usuarios/driver').credencial_estado='restableciendo';
  await assert.rejects(resetEmployeePassword(db,auth,token('admin'),'driver',reason),{code:'failed-precondition'});
  assert.equal(calls.length,0);
});
