// Local emulators only. Refuse to accidentally seed a real Firebase project.
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const {createRequire} = require('node:module');
const fromFunctions = createRequire(require('node:path').resolve(__dirname, '../functions/package.json'));
const {initializeApp} = fromFunctions('firebase-admin/app');
const {getAuth} = fromFunctions('firebase-admin/auth');
const {getFirestore,GeoPoint} = fromFunctions('firebase-admin/firestore');
initializeApp({projectId:'demo-rongawi'});
const db=getFirestore(),auth=getAuth();
async function seed(){
  const records=JSON.parse(require('node:child_process').execSync('dart tool/catalog.dart',{encoding:'utf8'}));
  for(const place of records){
    const id=place.name.toLowerCase().replace(/[^a-z0-9]+/g,'_');
    const ref=db.collection('restaurants').doc(id);
    if(!(await ref.get()).exists)await ref.create({...place,coordinates:new GeoPoint(place.latitude,place.longitude)});
  }
  for(const role of ['user','admin']){
    const uid='local-'+role;
    const email=role+'@rongawi.test';
    const name=role==='admin'?'Admin Rongawi':'Pengguna Rongawi';
    try{await auth.getUser(uid);}catch(e){
      if(e.code!=='auth/user-not-found')throw e;
      await auth.createUser({uid,email,password:'Rongawi123!',displayName:name,emailVerified:true});
    }
    const ref=db.collection('users').doc(uid);
    if(!(await ref.get()).exists)await ref.create({fullName:name,location:'Bandung'});
    if(role==='admin')await db.collection('admins').doc(uid).set({local:true});
  }
  console.log('demo-rongawi: '+records.length+' restaurants, user and admin ready.');
  await db.terminate();
}
seed().catch(e=>{console.error(e.message);process.exit(1)});
