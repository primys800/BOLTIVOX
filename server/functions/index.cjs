"use strict";
const {onRequest}=require("firebase-functions/v2/https");
const {initializeApp}=require("firebase-admin/app");
const {getAuth}=require("firebase-admin/auth");
const {getFirestore,Timestamp,FieldValue}=require("firebase-admin/firestore");
const {randomBytes,createHash,timingSafeEqual}=require("node:crypto");
const {verifyClear,validateBackup,nickname,canAdvance}=require("./replay.cjs");
initializeApp();
const db=getFirestore();
const auth=getAuth();
const secretHash=s=>createHash("sha256").update(s).digest("hex");
const hex=(s,n)=>typeof s==="string"&&s.length===n&&/^[0-9a-f]+$/.test(s);
const equal=(a,b)=>typeof a==="string"&&typeof b==="string"&&a.length===b.length&&timingSafeEqual(Buffer.from(a),Buffer.from(b));
class HttpError extends Error{constructor(code,message){super(message);this.code=code;}}
function requireThat(ok,code,message){if(!ok)throw new HttpError(code,message);}
async function identity(req){
 const header=req.get("authorization")||"";
 requireThat(header.startsWith("Bearer "),401,"sign-in required");
 try{return await auth.verifyIdToken(header.slice(7),true);}catch{throw new HttpError(401,"invalid or expired session");}
}
function pairRef(id){requireThat(hex(id,32),400,"invalid pairing id");return db.collection("pairings").doc(id);}
function isLive(v){return v&&v.expiresAt&&v.expiresAt.toMillis()>Date.now();}
function profileRef(uid){return db.collection("players").doc(uid);}
async function rateLimit(key,maximum,windowMs){
 const bucket=Math.floor(Date.now()/windowMs);
 const ref=db.collection("rateLimits").doc(secretHash(key+":"+bucket));
 await db.runTransaction(async tx=>{const snap=await tx.get(ref);const count=snap.exists?snap.data().count:0;
  requireThat(count<maximum,429,"try again later");
  tx.set(ref,{count:count+1,expiresAt:Timestamp.fromMillis((bucket+2)*windowMs)});
 });
}
exports.api=onRequest({region:"us-central1",timeoutSeconds:30,maxInstances:10},async(req,res)=>{
 res.set("Cache-Control","no-store");res.set("X-Content-Type-Options","nosniff");
 try{
 const route=req.path.replace(/\/$/,"");
 const body=req.body&&typeof req.body==="object"?req.body:{};
 const ip=String(req.ip||"unknown");
 if(req.method==="POST")requireThat(req.rawBody&&req.rawBody.length<=180000,413,"request too large");
 if(route==="/api/pair/start"&&req.method==="POST"){
  await rateLimit("pair:"+ip,12,300000);
  requireThat(hex(body.secretHash,64),400,"invalid device proof");
  const id=randomBytes(16).toString("hex");
  const code=String(randomBytes(4).readUInt32BE()%1000000).padStart(6,"0");
  await pairRef(id).create({secretHash:body.secretHash,code,status:"pending",expiresAt:Timestamp.fromMillis(Date.now()+300000)});
  return res.json({id,code,expiresIn:300});
 }
 if(route==="/api/pair/approve"&&req.method==="POST"){
  const user=await identity(req);
  requireThat(user.firebase?.sign_in_provider==="google.com",403,"Google sign-in required");
  await rateLimit("approve:"+user.uid,10,300000);
  const ref=pairRef(body.id);
  await db.runTransaction(async tx=>{
   const v=(await tx.get(ref)).data();
   requireThat(isLive(v)&&v.status==="pending"&&equal(v.code,body.code),400,"invalid or expired pairing");
   tx.update(ref,{status:"approved",uid:user.uid});
  });return res.json({ok:true});
 }
 if(route==="/api/pair/poll"&&req.method==="POST"){
  await rateLimit("poll:"+ip,150,300000);
  requireThat(hex(body.secret,64),400,"invalid device proof");
  const ref=pairRef(body.id);
  const result=await db.runTransaction(async tx=>{
   const v=(await tx.get(ref)).data();
   requireThat(isLive(v)&&equal(v.secretHash,secretHash(body.secret)),400,"invalid or expired pairing");
   if(v.status==="pending")return null;
   requireThat(v.status==="approved",409,"pairing already used");
   tx.update(ref,{status:"used",usedAt:FieldValue.serverTimestamp()});
   return v.uid;
  });
  if(!result)return res.json({status:"pending"});
  return res.json({status:"approved",customToken:await auth.createCustomToken(result)});
 }
 if(route==="/api/ranking"&&req.method==="GET"){
  await rateLimit("ranking:"+ip,60,60000);
  const rows=await db.collection("players").where("verifiedLevel",">",0).orderBy("verifiedLevel","desc").orderBy("reachedAt","asc").limit(100).get();
  let ownRank=0,ownLevel=0;
  if(req.get("authorization")){const user=await identity(req);const own=await profileRef(user.uid).get();ownLevel=own.get("verifiedLevel")||0;const at=rows.docs.findIndex(d=>d.id===user.uid);ownRank=at>=0?at+1:0;}
  return res.json({rows:rows.docs.map((d,i)=>({rank:i+1,nickname:d.get("nickname")||"Guest",avatar:d.get("avatar")||0,level:d.get("verifiedLevel")})),ownRank,ownLevel});
 }
 const user=await identity(req);
 const ref=profileRef(user.uid);
 await rateLimit("user:"+user.uid,100,60000);
 if(route==="/api/profile"&&req.method==="GET"){
  const s=await ref.get();const v=s.data()||{};
  return res.json({nickname:v.nickname||"Guest",avatar:v.avatar||0,verifiedLevel:v.verifiedLevel||0});
 }
 if(route==="/api/profile"&&req.method==="POST"){
  const name=nickname(body.nickname);
  requireThat(name&&Number.isInteger(body.avatar)&&body.avatar>=0&&body.avatar<=7,400,"invalid profile");
  await ref.set({nickname:name,avatar:body.avatar},{merge:true});
  return res.json({ok:true});
 }
 if(route==="/api/backup"&&req.method==="GET"){
  const snap=await ref.collection("private").doc("backup").get();
  return res.json(snap.exists?snap.data():{revision:0,state:null});
 }
 if(route==="/api/backup"&&req.method==="POST"){
  requireThat(Number.isInteger(body.expectedRevision)&&body.expectedRevision>=0&&validateBackup(body.state),400,"invalid backup");
  const target=ref.collection("private").doc("backup");
  const revision=await db.runTransaction(async tx=>{
   const existing=(await tx.get(target)).data();const current=existing?.revision||0;
   requireThat(current===body.expectedRevision,409,"backup conflict");
   const next=current+1;
   // A private backup is never allowed to set verifiedLevel or leaderboard fields.
   tx.set(target,{revision:next,state:body.state,savedAt:Date.now()});return next;
  });return res.json({revision});
 }
 if(route==="/api/clear"&&req.method==="POST"){
  requireThat(verifyClear(body.level,body.campaignRevision,body.moves),400,"invalid or assisted replay");
  const result=await db.runTransaction(async tx=>{
   const snap=await tx.get(ref);const current=snap.get("verifiedLevel")||0;
   if(body.level<=current)return {verifiedLevel:current,duplicate:true};
   requireThat(canAdvance(current,body.level),409,"previous verified levels required");
   tx.set(ref,{verifiedLevel:body.level,reachedAt:FieldValue.serverTimestamp()},{merge:true});
   return {verifiedLevel:body.level,duplicate:false};
  });return res.json(result);
 }
 throw new HttpError(404,"not found");
 }catch(e){const status=e instanceof HttpError?e.code:500;if(status===500)console.error("API failure",e.code||e.name);return res.status(status).json({error:status===500?"service unavailable":e.message});}
});
