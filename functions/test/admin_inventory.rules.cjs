'use strict';
const {test,before,beforeEach,after}=require('node:test');
const assert=require('node:assert/strict');
const fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,deleteDoc,deleteField,getDoc,writeBatch,runTransaction,serverTimestamp,Timestamp}=require('firebase/firestore');
assert.match(process.env.FIRESTORE_EMULATOR_HOST||'',/^127\.0\.0\.1:8085$/);
let env;
const product={nombre:'Producto',precio:10,estado:true,unidad_medida:'Caja',unidad_por_envase:1,presentacion:'Caja',categoria_id:'CAT001'};
before(async()=>{env=await initializeTestEnvironment({projectId:'demo-pharmalab-inventory',firestore:{host:'127.0.0.1',port:8085,rules:fs.readFileSync(require('node:path').join(__dirname,'../..',process.env.INVENTORY_RENDER==='1'?'firestore.render.rules':'firestore.rules'),'utf8')}})});
after(async()=>env?.cleanup());
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async ctx=>{const db=ctx.firestore(); const b=writeBatch(db);for(const [id,data] of Object.entries({
 'usuarios/admin':{rol:'administrador',estado:true},'usuarios/client':{rol:'cliente',estado:true},'usuarios/seller':{rol:'vendedor',estado:true},'usuarios/inactive':{rol:'administrador',estado:false},
 'configuracion/contadores_productos':{ultimo_id:'PROD010',ultimo_numero:10},'configuracion/contadores_lotes':{ultimo_id:'LOTE004',ultimo_numero:4},'configuracion/contadores_categorias':{ultimo_id:'CAT001',ultimo_numero:1},
 'categorias/CAT001':{nombre:'Insumos',estado:true},'productos/PROD001':product,
 'lotes_productos/LOTE001':{producto_id:'PROD001',cantidad_disponible:8,estado:true},
 })) b.set(doc(db,id),data); await b.commit();});});
const admin=()=>env.authenticatedContext('admin').firestore();
function creation(db,withCounter=true){const b=writeBatch(db);b.set(doc(db,'productos/PROD011'),product);if(withCounter)b.update(doc(db,'configuracion/contadores_productos'),{ultimo_id:'PROD011',ultimo_numero:11});return b.commit();}
test('product create requires matching atomic counter; no standalone increments',async()=>{const db=admin();await assertFails(creation(db,false));await assertFails(updateDoc(doc(db,'configuracion/contadores_productos'),{ultimo_id:'PROD011',ultimo_numero:11}));await assertSucceeds(creation(db));await assertFails(creation(db));});
test('non-admin and inactive roles cannot write or delete inventory',async()=>{for(const uid of ['client','seller','inactive']){const db=env.authenticatedContext(uid).firestore();await assertFails(creation(db));await assertFails(updateDoc(doc(db,'productos/PROD001'),{precio:99}));await assertFails(deleteDoc(doc(db,'lotes_productos/LOTE001')));await assertFails(setDoc(doc(db,'categorias/CAT002'),{nombre:'X'}));}});
test('physical product, category and lot deletes are forbidden even for admin',async()=>{for(const p of ['productos/PROD001','categorias/CAT001','lotes_productos/LOTE001'])await assertFails(deleteDoc(doc(admin(),p)));});
test('price changes remain possible; invalid prices rejected',async()=>{const db=admin();await assertSucceeds(updateDoc(doc(db,'productos/PROD001'),{precio:12}));await assertFails(updateDoc(doc(db,'productos/PROD001'),{precio:-1}));});
test('legacy unit migrates atomically; alias cannot be added or edited',async()=>{
  await env.withSecurityRulesDisabled(async ctx=>{
    const legacy={...product,unidadMedida:'Frasco'}; delete legacy.unidad_medida;
    await setDoc(doc(ctx.firestore(),'productos/PROD002'),legacy);
  });
  const db=admin(), ref=doc(db,'productos/PROD002');
  await assertSucceeds(getDoc(ref));
  await assertSucceeds(updateDoc(ref,{precio:15}));
  await assertFails(updateDoc(ref,{unidadMedida:'Caja'}));
  await assertFails(updateDoc(ref,{unidadMedida:deleteField()}));
  await assertSucceeds(updateDoc(ref,{unidad_medida:'Frasco',unidadMedida:deleteField()}));
  const migrated=(await getDoc(ref)).data();
  assert.equal(migrated.unidad_medida,'Frasco'); assert.equal('unidadMedida' in migrated,false);
  await assertFails(updateDoc(ref,{unidadMedida:'Caja'}));
  await assertFails(updateDoc(ref,{unidad_medida:''}));
  const b=writeBatch(db);
  b.set(doc(db,'productos/PROD011'),{...product,unidadMedida:'Caja'});
  b.update(doc(db,'configuracion/contadores_productos'),{ultimo_id:'PROD011',ultimo_numero:11});
  await assertFails(b.commit());
});
function adjustment(db,delta,reason='Conteo fisico'){const b=writeBatch(db);const id='MOV'+Math.random().toString(36).slice(2);b.update(doc(db,'lotes_productos/LOTE001'),{cantidad_disponible:8+delta,ultimo_movimiento_id:id});b.set(doc(db,'movimientos_inventario/'+id),{lote_id:'LOTE001',producto_id:'PROD001',cantidad:delta,antes:8,despues:8+delta,motivo:reason,usuario_id:'admin',fecha:serverTimestamp()});return b.commit();}
test('adjustments require audit and cannot cause negative stock',async()=>{const db=admin();await assertFails(updateDoc(doc(db,'lotes_productos/LOTE001'),{cantidad_disponible:2}));await assertFails(adjustment(db,-9));await assertFails(adjustment(db,-1,''));await assertSucceeds(adjustment(db,-2));const m=await getDoc(doc(db,'lotes_productos/LOTE001'));assert.equal(m.data().cantidad_disponible,6);await assertFails(updateDoc(doc(db,'movimientos_inventario/'+m.data().ultimo_movimiento_id),{motivo:'rewrite'}));});
test('initial lot, product and both counters commit together',async()=>{const db=admin();const b=writeBatch(db);b.set(doc(db,'productos/PROD011'),{...product,requiere_vencimiento:true});b.update(doc(db,'configuracion/contadores_productos'),{ultimo_id:'PROD011',ultimo_numero:11});b.update(doc(db,'configuracion/contadores_lotes'),{ultimo_id:'LOTE005',ultimo_numero:5});b.set(doc(db,'lotes_productos/LOTE005'),{producto_id:'PROD011',cantidad_disponible:5,fecha_vencimiento:Timestamp.fromDate(new Date('2035-01-01')),ultimo_movimiento_id:'INITIAL'});b.set(doc(db,'movimientos_inventario/INITIAL'),{lote_id:'LOTE005',producto_id:'PROD011',cantidad:5,antes:0,despues:5,motivo:'Alta',usuario_id:'admin',fecha:serverTimestamp()});await assertSucceeds(b.commit());});
test('parallel transactions allocate distinct product IDs',async()=>{const db=admin();const allocate=async()=>{for(let attempt=0;;attempt++){try{return await runTransaction(db,async tx=>{const ref=doc(db,'configuracion/contadores_productos');const count=await tx.get(ref);const n=count.data().ultimo_numero+1;const id='PROD'+String(n).padStart(3,'0');const target=doc(db,'productos/'+id);assert.equal((await tx.get(target)).exists(),false);tx.update(ref,{ultimo_id:id,ultimo_numero:n});tx.set(target,product);return id;});}catch(e){if(e.code!=='permission-denied'||attempt>=2)throw e;}}};const ids=await Promise.all([allocate(),allocate()]);assert.equal(new Set(ids).size,2);assert.deepEqual(ids.sort(),['PROD011','PROD012']);});
