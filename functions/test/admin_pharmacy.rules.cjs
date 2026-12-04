'use strict';
const {test, before, beforeEach, after} = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc, getDoc, getDocs, collection, query, where, orderBy, limit, setDoc, updateDoc,
  deleteDoc, writeBatch, runTransaction, serverTimestamp, Timestamp} = require('firebase/firestore');
assert.equal(process.env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:8085');
let env;
const dbFor = uid => env.authenticatedContext(uid).firestore();
before(async () => {
  env = await initializeTestEnvironment({projectId: 'demo-pharmalab-admin-pharmacy', firestore: {
    host: '127.0.0.1', port: 8085, rules: fs.readFileSync(process.env.PHARMACY_RENDER === '1'
      ? '../firestore.render.rules' : '../firestore.rules', 'utf8')}});
});
after(async () => env?.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async ctx => {
    const db = ctx.firestore(), batch = writeBatch(db);
    for (const [path, data] of Object.entries({
      'usuarios/admin': {rol:'administrador', estado:true},
      'usuarios/inactive': {rol:'administrador', estado:false},
      'usuarios/seller': {rol:'vendedor', estado:true},
      'usuarios/driver': {rol:'repartidor', estado:true},
      'usuarios/client': {rol:'cliente', estado:true, nombre:'Cliente', correo:'client@example.test'},
      'usuarios/other': {rol:'cliente', estado:true, nombre:'Otro'},
      'farmacia_cliente/FARM001': {usuario_id:'client', estado:true, nombre_farmacia:'Farmacia',
        responsable:'Cliente', nit:'12345678', telefono:'700', direccion_fiscal:'Av. A'},
      'farmacia_cliente/FARM002': {usuario_id:'other', estado:true, nombre_farmacia:'Otra'},
      'productos/PROD001': {estado:true, nombre:'Producto', precio:10},
      'pedidos/OWN': {id_cliente:'FARM001', fecha_pedido:Timestamp.now(), estado:'pendiente'},
      'pedidos/OTHER': {id_cliente:'FARM002', fecha_pedido:Timestamp.now(), estado:'pendiente'},
    })) batch.set(doc(db,path),data);
    await batch.commit();
  });
});

// Mismo contrato de lectura/actualización de AdminPharmacyRepository.
async function save(actor='admin', {active=true, debt=true, reason='Revisión comercial',
  omit='', eventId='EVENT', auditAdmin=actor, overrideUser={}, overrideFarm={}, overrideEvent={}}={}) {
  const db=dbFor(actor), userRef=doc(db,'usuarios/client'), farmRef=doc(db,'farmacia_cliente/FARM001');
  return runTransaction(db, async tx => {
    await tx.get(doc(db,'usuarios/'+actor));
    const u=(await tx.get(userRef)).data(), f=(await tx.get(farmRef)).data();
    if(omit!=='user') tx.update(userRef,{nombre:'Responsable nuevo', telefono:'777', direccion:'Av. B',
      estado:active, tiene_deuda_vencida:debt,
      ultimo_cambio_comercial:{farmacia_id:'FARM001',evento_id:eventId}, ...overrideUser});
    if(omit!=='farm') tx.update(farmRef,{nombre_farmacia:'Farmacia actualizada',responsable:'Responsable nuevo',
      telefono:'777',direccion_fiscal:'Av. B',estado:active,tiene_deuda_vencida:debt,...overrideFarm});
    if(omit!=='audit') tx.set(doc(db,'farmacia_cliente/FARM001/historial_comercial/'+eventId),{
      usuario_id:'client',administrador_uid:auditAdmin,motivo:reason,fecha:serverTimestamp(),
      usuario_anterior:{estado:u.estado,tiene_deuda_vencida:u.tiene_deuda_vencida===true},
      farmacia_anterior:{estado:f.estado,tiene_deuda_vencida:f.tiene_deuda_vencida===true},
      nuevo:{estado:active,tiene_deuda_vencida:debt},...overrideEvent});
  });
}

test('admin actualiza perfil real, deuda y regularización con evento inmutable', async () => {
  await assertSucceeds(save());
  let u=(await getDoc(doc(dbFor('admin'),'usuarios/client'))).data();
  let f=(await getDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001'))).data();
  assert.equal(u.tiene_deuda_vencida,true); assert.equal(f.tiene_deuda_vencida,true);
  assert.equal(u.nombre,f.responsable); assert.equal(f.nit,'12345678'); assert.equal(f.usuario_id,'client');
  const e=(await getDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001/historial_comercial/EVENT'))).data();
  assert.equal(e.administrador_uid,'admin'); assert.equal(e.motivo,'Revisión comercial');
  assert.ok(e.fecha instanceof Timestamp); assert.equal(e.usuario_anterior.tiene_deuda_vencida,false);
  await assertSucceeds(save('admin',{debt:false,eventId:'REGULAR',reason:'Pago regularizado'}));
  u=(await getDoc(doc(dbFor('admin'),'usuarios/client'))).data();
  f=(await getDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001'))).data();
  assert.equal(u.tiene_deuda_vencida,false); assert.equal(f.tiene_deuda_vencida,false);
  for(const action of [()=>updateDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001/historial_comercial/EVENT'),{motivo:'Otro'}),
    ()=>deleteDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001/historial_comercial/EVENT'))]) await assertFails(action());
});
test('no permite escritura parcial, sin auditoría ni estados incoherentes',async()=>{
  for(const omit of ['user','farm','audit']) await assertFails(save('admin',{omit}));
  await assertFails(save('admin',{overrideFarm:{tiene_deuda_vencida:false}}));
  await assertFails(save('admin',{overrideFarm:{estado:false}}));
  await assertFails(updateDoc(doc(dbFor('admin'),'usuarios/client'),{estado:false}));
  const f=(await getDoc(doc(dbFor('admin'),'farmacia_cliente/FARM001'))).data();
  assert.equal(f.nombre_farmacia,'Farmacia');
});
test('no permite NIT, vínculo, rol ni auditoría falsa o reutilizada',async()=>{
  await assertFails(save('admin',{overrideFarm:{nit:'87654321'}}));
  await assertFails(save('admin',{overrideFarm:{usuario_id:'other'}}));
  await assertFails(save('admin',{overrideUser:{rol:'administrador'}}));
  await assertFails(save('admin',{reason:''}));
  await assertFails(save('admin',{auditAdmin:'seller'}));
  await assertFails(save('admin',{overrideEvent:{usuario_anterior:{estado:true,tiene_deuda_vencida:true}}}));
  await assertSucceeds(save());
  await assertFails(save('admin',{debt:false}));
});
test('clientes y otros roles no cambian estado comercial ni auditan',async()=>{
  for(const actor of ['client','other','seller','driver','inactive']) {
    const db=dbFor(actor);
    await assertFails(updateDoc(doc(db,'usuarios/client'),{tiene_deuda_vencida:false}));
    await assertFails(updateDoc(doc(db,'farmacia_cliente/FARM001'),{tiene_deuda_vencida:false}));
    await assertFails(setDoc(doc(db,'farmacia_cliente/FARM001/historial_comercial/FAKE'),{
      administrador_uid:actor,usuario_id:'client',fecha:serverTimestamp(),motivo:'Falso'}));
  }
});
test('deuda no desactiva: conserva catálogo e historial propio, no otro cliente',async()=>{
  await assertSucceeds(save());
  const db=dbFor('client');
  await assertSucceeds(getDocs(query(collection(db,'productos'),where('estado','==',true))));
  const orders=await assertSucceeds(getDocs(query(collection(db,'pedidos'),
    where('id_cliente','==','FARM001'),orderBy('fecha_pedido','desc'),limit(50))));
  assert.equal(orders.size,1);
  await assertFails(getDoc(doc(db,'pedidos/OTHER')));
  await assertFails(getDocs(collection(db,'farmacia_cliente/FARM001/historial_comercial')));
  await assertFails(updateDoc(doc(db,'usuarios/client'),{estado:false}));
});
test('desactivar y reactivar sincroniza ambos documentos sin cambiar deuda',async()=>{
  await assertSucceeds(save('admin',{active:false,debt:false}));
  await assertSucceeds(save('admin',{active:true,debt:false,eventId:'ACTIVE'}));
  for(const path of ['usuarios/client','farmacia_cliente/FARM001']){
    const data=(await getDoc(doc(dbFor('admin'),path))).data();
    assert.equal(data.estado,true);assert.equal(data.tiene_deuda_vencida,false);
  }
});
