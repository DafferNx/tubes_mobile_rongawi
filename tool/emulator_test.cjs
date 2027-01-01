// Requires tool/seed.cjs. All SDKs are explicitly bound to loopback.
const {initializeApp}=require('firebase/app');
const {getAuth,GoogleAuthProvider,signInWithCredential,connectAuthEmulator,signInWithEmailAndPassword,sendPasswordResetEmail,createUserWithEmailAndPassword,deleteUser}=require('firebase/auth');
const {getFirestore,connectFirestoreEmulator,getDoc,doc,setDoc,updateDoc,serverTimestamp,GeoPoint,writeBatch,deleteDoc, setLogLevel}=require('firebase/firestore');
const {getStorage,connectStorageEmulator,ref,uploadBytes,getDownloadURL,deleteObject}=require('firebase/storage');
const assert=require('node:assert/strict');
const projectId='demo-rongawi';
const host='127.0.0.1';
const trial='check'+Date.now();
const created=[];
setLogLevel('silent');
async function client(role,name){
  const app=initializeApp({projectId,apiKey:'demo-key',storageBucket:projectId+'.appspot.com'},name);
  const auth=getAuth(app),db=getFirestore(app),storage=getStorage(app);
  connectAuthEmulator(auth,'http://'+host+':9099',{disableWarnings:true});
  connectFirestoreEmulator(db,host,8080);
  connectStorageEmulator(storage,host,9199);
  const result=await signInWithEmailAndPassword(auth,role+'@rongawi.test','Rongawi123!');
  return {auth,db,storage,uid:result.user.uid,at:path=>doc(db,path)};
}
async function run(){
  const a=await client('user','phone1'),b=await client('user','phone2'),m=await client('admin','admin');
  const mine='users/'+a.uid;
  assert.equal((await getDoc(a.at(mine))).data().fullName,'Pengguna Rongawi');
  await assert.rejects(getDoc(m.at(mine)),{code:'permission-denied'});
  await assert.rejects(setDoc(a.at('admins/'+a.uid),{admin:true}),{code:'permission-denied'});
  await assert.rejects(updateDoc(a.at(mine),{role:'admin'}),{code:'permission-denied'});
  const fav=mine+'/favorites/'+trial;
  await setDoc(a.at(fav),{userId:a.uid,restaurantName:'Kopi Toko Djawa'});
  assert.equal((await getDoc(b.at(fav))).data().restaurantName,'Kopi Toko Djawa');
  await deleteDoc(b.at(fav));
  console.log('PASS profile isolation, admin role protection, favorites across clients');
  const key=mine+'/places/'+trial;
  const img=ref(a.storage,key);
  await assert.rejects(uploadBytes(ref(m.storage,key),new Uint8Array([1]),{contentType:'image/jpeg'}),{code:'storage/unauthorized'});
  await uploadBytes(img,require('node:fs').readFileSync('assets/images/image_09.jpg'),{contentType:'image/jpeg'});
  assert.match(await getDownloadURL(img),/127\.0\.0\.1/);
  await deleteObject(img);
  console.log('PASS photo upload, download URL and owner permission');
  async function create(path,value){await setDoc(a.at(path),value);created.push(path);}
  await create('forum/'+trial,{uid:a.uid,author:'Uji',createdAt:serverTimestamp(),text:'Forum',rating:5,restaurant:'Kopi Toko Djawa',placeKey:'kopi'});
  await create('comments/'+trial,{uid:a.uid,postId:trial,author:'Uji',createdAt:serverTimestamp(),text:'Komentar'});
  const vote='votes/'+trial+'_'+a.uid;
  await create(vote,{postId:trial,uid:a.uid,value:-1});
  await updateDoc(b.at(vote),{value:1});
  await assert.rejects(updateDoc(m.at(vote),{value:-1,uid:m.uid}),{code:'permission-denied'});
  assert.equal((await getDoc(b.at(vote))).data().value,1);
  console.log('PASS posts, comments and one vote per account');
  for(const status of ['approved','rejected']){
    const id=trial+status;
    const path='submissions/'+id;
    const data={id,name:'Kedai Uji',ownerId:a.uid,submittedByEmail:a.auth.currentUser.email,status:'pending',address:'Jl. Braga',mapsUrl:'',imagePath:'',category:'Cafe',location:'Braga'};
    await create(path,data);
    await assert.rejects(updateDoc(a.at(path),{status}),{code:'permission-denied'});
    await updateDoc(m.at(path),{mapsUrl:'-6.91,107.62'});
    const batch=writeBatch(m.db);
    if(status==='approved'){
      batch.set(m.at('restaurants/'+id),{name:data.name,coordinates:new GeoPoint(-6.91,107.62)});
      created.push('restaurants/'+id);
    }
    batch.update(m.at(path),{status,rejectionReason:status==='approved'?null:'Cek alamat'});
    if(status==='approved'){
      const notification={submissionId:id,ownerId:a.uid,status,title:'Pengajuan disetujui',body:'Kedai Uji',createdAt:serverTimestamp()};
      await assert.rejects(setDoc(a.at(mine+'/notifications/'+id),notification),{code:'permission-denied'});
      batch.set(m.at(mine+'/notifications/'+id),notification);
    }
    await batch.commit();
    assert.equal((await getDoc(b.at(path))).data().status,status);
    await assert.rejects(updateDoc(m.at(path),{status:'pending'}),{code:'permission-denied'});
    const inbox=mine+'/notifications/'+id;
    created.push(inbox);
    for(let n=0;n<40 && !(await getDoc(b.at(inbox))).exists();n++) await new Promise(r=>setTimeout(r,500));
    assert.equal((await getDoc(b.at(inbox))).data()?.status,status);
    console.log('PASS submission '+status+' + notification event');
  }
  const tmp=await createUserWithEmailAndPassword(b.auth,trial+'@example.test','LocalTest123!');
  const participants=[a.uid,tmp.user.uid].sort();
  const pair='friendships/'+participants.join('_');
  const member='members/'+tmp.user.uid;
  const existing=await getDoc(a.at('members/'+a.uid));
  if(!existing.exists())await create('members/'+a.uid,{name:'User',category:'Cafe'});
  await setDoc(b.at(member),{name:'Teman',category:'Cafe'});
  created.push(member);
  await create(pair,{sender:a.uid,participants,status:'pending'});
  await assert.rejects(updateDoc(a.at(pair),{status:'friend'}),{code:'permission-denied'});
  await assert.rejects(getDoc(m.at(pair)),{code:'permission-denied'});
  await updateDoc(b.at(pair),{status:'friend'});
  assert.equal((await getDoc(a.at(pair))).data().status,'friend');
  await deleteDoc(b.at(pair));
  console.log('PASS friend invite, recipient-only approval and removal');
  await sendPasswordResetEmail(b.auth,tmp.user.email);
  const codes=await (await fetch('http://127.0.0.1:9099/emulator/v1/projects/demo-rongawi/oobCodes')).json();
  assert(codes.oobCodes.some(c=>c.email===tmp.user.email));
  const tmpProfile='users/'+tmp.user.uid;
  await setDoc(b.at(tmpProfile),{fullName:'Temp'});
  await assert.rejects(deleteDoc(a.at(tmpProfile)),{code:'permission-denied'});
  await deleteDoc(b.at(tmpProfile));
  assert(!(await getDoc(b.at(tmpProfile))).exists());
  console.log('PASS owner-only profile removal');
  await deleteUser(tmp.user);
  console.log('PASS registration and password reset link');
  const email=trial+'@example.test';
  const invitation='adminInvites/'+email;
  const endpoint='http://127.0.0.1:8080/v1/projects/demo-rongawi/databases/(default)/documents/';
  const grant=await fetch(endpoint+invitation,{method:'PATCH',headers:{Authorization:'Bearer owner','Content-Type':'application/json'},body:JSON.stringify({fields:{provider:{stringValue:'google.com'}}})});
  assert(grant.ok);created.push(invitation);
  await assert.rejects(getDoc(a.at(invitation)),{code:'permission-denied'});
  const login=await signInWithCredential(b.auth,GoogleAuthProvider.credential(JSON.stringify({sub:trial,email,email_verified:true,name:'Google tester'})));
  try {
    assert((await getDoc(b.at(invitation))).exists());
    const place='restaurants/'+trial;
    await setDoc(b.at(place),{name:'Google admin test',coordinates:new GeoPoint(-6.9,107.6)});
    created.push(place);
    console.log('PASS invited verified Google administrator and regular account isolation');
  }finally{await deleteUser(login.user);}
}
run().catch(e=>{console.error(e.message);process.exitCode=1;}).finally(async()=>{
  for(const path of created)await fetch('http://127.0.0.1:8080/v1/projects/demo-rongawi/databases/(default)/documents/'+path,{method:'DELETE',headers:{Authorization:'Bearer owner'}});
  process.exit(process.exitCode||0);
});
