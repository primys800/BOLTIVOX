import { before, after, test } from "node:test";
import { initializeTestEnvironment, assertSucceeds, assertFails } from "@firebase/rules-unit-testing";
import { doc, collection, getDoc, getDocs, setDoc, deleteDoc, query, limit, where, orderBy } from "firebase/firestore";
import { readFileSync } from "node:fs";
const projectId="demo-boltivox";
let env;
before(async()=>{
 env=await initializeTestEnvironment({projectId,firestore:{rules:readFileSync(new URL("../firestore.spark.rules",import.meta.url),"utf8")}});
 await env.clearFirestore();
});
after(async()=>{if(env)await env.cleanup();});
const google=(id)=>env.authenticatedContext(id,{firebase:{sign_in_provider:"google.com"}}).firestore();
const anon=()=>env.unauthenticatedContext().firestore();
const save=(db,id)=>doc(db,"sparkBackups",id);
const score=(db,id)=>doc(db,"sparkScores",id);
const payload=JSON.stringify({campaign_revision:3,level:2,coins:450});
test("Google owner can create and update only its own backup",async()=>{
 const alice=google("alice");
 const ref=save(alice,"alice");
 await assertSucceeds(setDoc(ref,{revision:1,payload}));
 await assertSucceeds(getDoc(ref));
 await assertSucceeds(setDoc(ref,{revision:2,payload}));
 await assertFails(setDoc(ref,{revision:2,payload}));
 await assertFails(setDoc(ref,{revision:4,payload}));
 await assertFails(setDoc(ref,{revision:3,payload,verifiedLevel:10}));
 await assertFails(deleteDoc(ref));
});
test("other users, anonymous and non-Google sessions cannot access backup",async()=>{
 const bob=google("bob");
 await assertFails(getDoc(save(bob,"alice")));
 await assertFails(setDoc(save(bob,"alice"),{revision:3,payload}));
 await assertFails(getDoc(save(anon(),"alice")));
 const nonGoogle=env.authenticatedContext("alice",{firebase:{sign_in_provider:"password"}}).firestore();
 await assertFails(getDoc(save(nonGoogle,"alice")));
 await assertFails(getDocs(query(collection(bob,"sparkBackups"),limit(10))));
});
test("backup field types and length enforced",async()=>{
 const db=google("charlie"),ref=save(db,"charlie");
 await assertFails(setDoc(ref,{revision:2,payload}));
 await assertFails(setDoc(ref,{revision:"1",payload}));
 await assertFails(setDoc(ref,{revision:1,payload:{level:2}}));
 await assertFails(setDoc(ref,{revision:1,payload:"x".repeat(120001)}));
 await assertSucceeds(setDoc(ref,{revision:1,payload}));
});
test("unverified score is public only by bounded query; owner can publish",async()=>{
 const alice=google("alice"),ref=score(alice,"alice");
 await assertSucceeds(setDoc(ref,{nickname:"Майстер_7",avatar:2,level:4}));
 await assertSucceeds(getDoc(ref));
 await assertFails(setDoc(ref,{nickname:"Guest",avatar:8,level:4}));
 await assertFails(setDoc(ref,{nickname:"Guest",avatar:1,level:11}));
 await assertFails(setDoc(ref,{nickname:"<script>",avatar:1,level:4}));
 await assertFails(setDoc(ref,{nickname:"Guest",avatar:1,level:4,verifiedLevel:10}));
 await assertFails(setDoc(score(google("bob"),"alice"),{nickname:"Guest",avatar:1,level:4}));
 await assertFails(setDoc(score(anon(),"alice"),{nickname:"Guest",avatar:1,level:4}));
 await assertSucceeds(getDocs(query(collection(anon(),"sparkScores"),where("level",">",0),orderBy("level","desc"),limit(100))));
 await assertFails(getDocs(collection(anon(),"sparkScores")));
 await assertFails(getDocs(query(collection(anon(),"sparkScores"),limit(101))));
});
test("legacy verified scores are never writable by a client",async()=>{
 const db=google("alice");
 await assertFails(setDoc(doc(db,"players","alice"),{verifiedLevel:10}));
 await assertFails(getDoc(doc(db,"players","alice")));
 await assertFails(setDoc(doc(db,"pairings","example"),{status:"approved"}));
});
