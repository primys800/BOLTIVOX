using Boltivox;
using System.Text.Json;
static void Check(bool pass,string label){if(!pass)throw new Exception(label);Console.WriteLine("PASS "+label);}
var options=new JsonSerializerOptions{IncludeFields=true};
var root=args.Length>0?args[0]:"Assets/Boltivox/Resources";
foreach(var path in Directory.GetFiles(root,"level_*.json").Order()){
 var level=JsonSerializer.Deserialize<LevelData>(File.ReadAllText(path),options);
 foreach(int slots in new[]{2,3,4}){var round=new WordRound(level,slots);
 foreach(var id in level.solution)if(!round.Tap(id))throw new Exception($"Level {level.id}: {id}, slots {slots}");
 Check(round.Status==RoundStatus.Won&&round.Reserve.Count==0,$"level {level.id}, {slots} word slots");}}
LevelData Make()=>new(){id=99,words=new[]{"CAT","DOG","FISHES"},bolts="CATDOGFISHES".Select((c,i)=>new BoltData{id="b"+i,letter=c.ToString(),blockedBy=Array.Empty<string>(),wave=0,plate=i/3}).ToArray()};
var r=new WordRound(Make());
for(int i=6;i<10;i++)Check(r.Tap("b"+i),"reserve move "+i);
Check(r.Reserve.Count==4&&r.Status==RoundStatus.Playing,"4 letters safe");
Check(r.Tap("b10")&&r.Status==RoundStatus.Lost,"5th letter loses");
Check(r.SecondChance()&&r.Reserve.Count==0&&r.ProtectedLetters.Count==5,"second chance preserves all letters");
foreach(int i in new[]{0,1,2,3,4,5,11})r.Tap("b"+i);
Check(r.Status==RoundStatus.Won&&r.ProtectedLetters.Count==0,"rescue permits final win");
r=new WordRound(Make());Check(r.ExpandReserve(),"extra slot");
for(int i=6;i<11;i++)r.Tap("b"+i);
Check(r.Status==RoundStatus.Playing&&r.Reserve.Count==5,"5 safe with extra slot");
Check(r.Tap("b11")&&r.Status==RoundStatus.Lost,"6th loses with extra slot");
r=new WordRound(Make());r.Tap("b6");Check(r.ClearReserve()&&r.ProtectedLetters.Count==1,"clear preserves letter");
foreach(int i in new[]{0,1,2,3,4,5,7,8,9,10,11})r.Tap("b"+i);
Check(r.Status==RoundStatus.Won,"clear reserve win");
var m=Make();m.bolts[0].blockedBy=new[]{"b6"};r=new WordRound(m);Check(!r.Available("b0")&&r.Magnet("b0"),"magnet extracts blocked needed letter");
var p=new PlayerState();long t=100000;p.Lose(t,false);Check(p.lives==4&&p.nextLifeUtc==t+1800,"loss and timer");p.Refresh(t+1799);Check(p.lives==4,"not early");p.Refresh(t+1800);Check(p.lives==5&&p.nextLifeUtc==0,"30 minute refill");
p.coins=40000;Check(p.BuyInfinite(6,t+1800),"buy 6h");long end=p.infiniteUntilUtc;Check(p.BuyInfinite(12,t+1800)&&p.infiniteUntilUtc==end+43200,"stack 12h");p.Lose(t+1800,false);Check(p.lives==5,"infinite prevents loss");p.Refresh(p.infiniteUntilUtc);Check(!p.Infinite(p.infiniteUntilUtc),"infinite expires");Check(p.BuyInfinite(24,p.infiniteUntilUtc),"buy 24h");
p.coins=0;Check(!p.BuyWordSlot()&&!p.Spend(1),"insufficient funds");p.coins=10000;Check(p.BuyWordSlot()&&p.BuyWordSlot()&&!p.BuyWordSlot()&&p.wordSlots==4,"four word limit");
int old=p.coins;Check(p.Win(1,50)&&!p.Win(1,50)&&p.coins==old+50,"reward once");
Console.WriteLine("ALL CORE CHECKS PASSED");