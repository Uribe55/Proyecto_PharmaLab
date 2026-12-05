"use strict";
// ONLY local emulators. Never run with production credentials or data.
const {test} = require('node:test');
const assert = require('node:assert/strict');
assert.match(process.env.FIRESTORE_EMULATOR_HOST || '', /^127\.0\.0\.1:(8080|8085)$/);
assert.match(process.env.FIREBASE_AUTH_EMULATOR_HOST || '', /^127\.0\.0\.1:(9099|9098)$/);
assert.ok(!process.env.GOOGLE_APPLICATION_CREDENTIALS);
const {initializeApp,deleteApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore} = require('firebase-admin/firestore');
const {createServer} = require('../src/http_app');
const {randomBytes} = require('node:crypto');
const delay = ms => new Promise(resolve=>setTimeout(resolve,ms));
test('HTTP/Auth/Firestore: reset real en emulador, cambio y revocación lógica',async()=>{
  const app=initializeApp({projectId:'demo-pharmalab'},'credentials-integration');
  const auth=getAuth(app),db=getFirestore(app);
  const server=createServer({db,auth,limit:60});
  const id=randomBytes(6).toString('hex');
  const adminEmail=`admin-${id}@example.test`,driverEmail=`driver-${id}@example.test`;
  const original='OriginalTest123!';
  const admin=await auth.createUser({email:adminEmail,password:original});
  const driver=await auth.createUser({email:driverEmail,password:original});
  const empId=`credential-test-${id}`;
  async function signIn(email,password){
    const response=await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-key`,{
      method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});
    const data=await response.json();return {ok:response.ok,token:data.idToken};
  }
  try{
    await db.doc(`usuarios/${admin.uid}`).set({rol:'administrador',estado:true,correo:adminEmail});
    await db.doc(`usuarios/${driver.uid}`).set({rol:'repartidor',estado:true,correo:driverEmail,empleado_id:empId});
    await db.doc(`empleado/${empId}`).set({usuario_id:driver.uid,cargo:'Repartidor',estado:true});
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const base=`http://127.0.0.1:${server.address().port}`;
    async function call(path,token,body){
      const response=await fetch(base+path,{method:'POST',headers:{Authorization:`Bearer ${token}`,'Content-Type':'application/json'},body:JSON.stringify(body)});
      return {status:response.status,data:await response.json()};
    }
    const adminSession=await signIn(adminEmail,original),old=await signIn(driverEmail,original);
    assert.ok(adminSession.ok&&old.ok);
    const path=`/api/employees/${driver.uid}/reset-password`;
    assert.equal((await call(path,old.token,{motivo:'prueba'})).status,403);
    const reset=await call(path,adminSession.token,{motivo:'prueba emulada'});
    assert.equal(reset.status,200);
    const temp=reset.data.data.passwordTemporal;
    assert.equal((await signIn(driverEmail,original)).ok,false);
    assert.equal((await db.doc(`usuarios/${driver.uid}`).get()).get('credencial_estado'),'temporal');
    assert.ok([401,403].includes((await call('/api/deliveries/test/transition',old.token,{state:'en_ruta'})).status));
    await delay(1500);
    const tempSession=await signIn(driverEmail,temp);assert.ok(tempSession.ok);
    const next='NewPersonalPass123!';
    assert.equal((await call('/api/employees/change-password',tempSession.token,{password:next})).status,200);
    assert.equal((await signIn(driverEmail,temp)).ok,false);
    assert.equal((await db.doc(`usuarios/${driver.uid}`).get()).get('credencial_estado'),'normal');
    assert.ok((await signIn(driverEmail,next)).ok);
    assert.ok([401,403].includes((await call('/api/deliveries/test/transition',old.token,{state:'en_ruta'})).status));
    const history=await db.collection(`usuarios/${driver.uid}/historial_credenciales`).get();
    assert.equal(history.size,2);
    const serialized=JSON.stringify(history.docs.map(d=>d.data()));
    assert.ok(!serialized.includes(temp)&&!serialized.includes(next));
  }finally{
    if(server.listening)await new Promise(resolve=>server.close(resolve));
    await db.recursiveDelete(db.doc(`usuarios/${driver.uid}`));
    await db.doc(`usuarios/${admin.uid}`).delete();
    await db.doc(`empleado/${empId}`).delete();
    await auth.deleteUser(driver.uid);await auth.deleteUser(admin.uid);
    await deleteApp(app);
  }
});
