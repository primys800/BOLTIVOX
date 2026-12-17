"use strict";
const fs=require("node:fs");
const path=require("node:path");
const MAX_LEVEL=10;
const REVISION=3;
function loadLevel(id){
 if(!Number.isInteger(id)||id<1||id>MAX_LEVEL) throw new Error("invalid level");
 return JSON.parse(fs.readFileSync(path.join(__dirname,"levels",`level_${String(id).padStart(3,"0")}.json`),"utf8"));
}
class Round {
 constructor(level,slots=2){
  this.level=structuredClone(level); this.bolts=new Map(this.level.bolts.map(b=>[b.id,b]));
  this.active=[];this.reserve=[];this.removed=new Set();this.next=0;this.completed=0;this.slots=slots;this.status="playing";this.fill();
 }
 fill(){while(this.active.length<this.slots&&this.next<this.level.words.length){const word=this.level.words[this.next++];this.active.push({word,filled:Array(word.length).fill(false)});}}
 put(c){for(const frame of this.active)for(let i=0;i<frame.word.length;i++)if(!frame.filled[i]&&frame.word[i]===c){frame.filled[i]=true;return true;}return false;}
 settle(){let change=true;while(change){change=false;for(let i=this.active.length-1;i>=0;i--)if(this.active[i].filled.every(Boolean)){this.active.splice(i,1);this.completed++;change=true;this.fill();}
  for(let i=0;i<this.reserve.length;)if(this.put(this.reserve[i])){this.reserve.splice(i,1);change=true;}else i++;
 }}
 wave(){let min=Infinity;for(const b of this.bolts.values())if(!this.removed.has(b.id))min=Math.min(min,b.wave);return min;}
 available(id){const b=this.bolts.get(id);return this.status==="playing"&&!!b&&!this.removed.has(id)&&b.wave===this.wave()&&(b.blockedBy||[]).every(d=>this.removed.has(d))&&(b.unlock_after||[]).every(d=>this.removed.has(d))&&(!b.color_key||this.removed.has(b.color_key))&&this.completed>=(b.unlock_words||0);}
 tap(id){if(!this.available(id))return false;const b=this.bolts.get(id);if(![0,1].includes(b.kind||0))return false;this.removed.add(id);for(const c of b.letter){if(!this.put(c))this.reserve.push(c);this.settle();}
  if(this.reserve.length>=5)this.status="lost";else if(this.completed===this.level.words.length&&this.removed.size===this.bolts.size)this.status="won";return true;
 }
}
// Ranking phase one intentionally accepts only the default, no-booster campaign.
// Offline economic state, claimed level and user-entered timestamps are never trusted.
function verifyClear(id,revision,moves){
 if(revision!==REVISION||!Array.isArray(moves)||moves.length>200||moves.some(x=>typeof x!=="string"||!/^[a-zA-Z0-9_-]{1,32}$/.test(x)))return false;
 let r;try{r=new Round(loadLevel(id));}catch{return false;}
 if(moves.length!==r.bolts.size)return false;
 for(const m of moves)if(!r.tap(m))return false;
 return r.status==="won";
}
function validateBackup(value){
 if(!value||typeof value!=="object"||Array.isArray(value))return false;
 const encoded=JSON.stringify(value);
 if(Buffer.byteLength(encoded,"utf8")>160000)return false;
 return value.campaign_revision===REVISION&&Number.isInteger(value.level)&&value.level>=1&&value.level<=MAX_LEVEL+1;
}
function nickname(value){return typeof value==="string"&&/^[\p{L}0-9 _-]{3,16}$/u.test(value.trim())?value.trim():null;}
function canAdvance(current,id){return Number.isInteger(current)&&Number.isInteger(id)&&id>=1&&id<=MAX_LEVEL&&id===current+1;}
module.exports={Round,loadLevel,verifyClear,validateBackup,nickname,canAdvance,MAX_LEVEL,REVISION};
