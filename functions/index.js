const {onDocumentUpdated} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
initializeApp();

exports.submissionStatus = onDocumentUpdated("submissions/{id}", async event => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before.status !== "pending" || !["approved","rejected"].includes(after.status)) return;
  const user = getFirestore().collection("users").doc(after.ownerId);
  const notification = {
    title: after.status === "approved" ? "Pengajuan disetujui" : "Pengajuan ditolak",
    body: after.name + (after.status === "approved" ? " sudah tampil di peta." : ". Buka riwayat untuk melihat alasannya.")
  };
  const data = {ownerId:after.ownerId, submissionId:event.params.id, status:after.status};
  await user.collection("notifications").doc(event.params.id).set({
    ...notification,...data,createdAt:FieldValue.serverTimestamp()
  });
  // The Emulator Suite has no FCM server. Never send test events to real devices.
  if (process.env.FUNCTIONS_EMULATOR || process.env.FIRESTORE_EMULATOR_HOST) return;
  const devices = (await user.collection("devices").get()).docs;
  for(let i=0;i<devices.length;i+=500){
    const group=devices.slice(i,i+500);
    const result=await getMessaging().sendEachForMulticast({
      tokens:group.map(d=>d.get("token")),notification,data
    });
    await Promise.all(result.responses.map((r,j)=>
      r.error?.code==="messaging/registration-token-not-registered" ? group[j].ref.delete() : undefined));
  }
});
