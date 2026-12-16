using System;
using System.Linq;
using System.Collections.Generic;
using UnityEngine;

namespace Boltivox {
 public sealed class Game : MonoBehaviour {
  const float W=540,H=960;
  static readonly Color Gold=new Color(1f,.72f,.20f), Wood=new Color(.56f,.27f,.12f), Dark=new Color(.12f,.085f,.09f), Cream=new Color(1f,.94f,.78f);
  readonly Color[] colors={new Color(.10f,.58f,.91f),new Color(.65f,.24f,.83f),new Color(.12f,.68f,.51f),new Color(.97f,.52f,.09f),new Color(.89f,.25f,.43f),new Color(.46f,.72f,.10f)};
  readonly Dictionary<string,Texture2D> textures=new Dictionary<string,Texture2D>();
  PlayerState player; WordRound round; readonly List<Plate> plates=new List<Plate>();
  readonly HashSet<string> thawed=new HashSet<string>();
  string screen="home",notice="",hintId=""; float noticeUntil,transitionAt; int shownWave=-1;bool protectedStart,charged,paused,credited; int selectedLevel=1,startSlots=2; readonly List<string> journal=new List<string>(); const string SessionKey="boltivox.session.v1"; [Serializable] class Session {public int level,slots;public bool protection;public string[] moves,thawed;}
  long Utc=>DateTimeOffset.UtcNow.ToUnixTimeSeconds();
  class Plate {public GameObject go;public Rigidbody2D body;public PlatePhysics physics;public BoltData[] bolts;public Vector2 center;public float angle;public int index;public bool released;public Vector2[] anchors;}
  [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)] static void Boot(){if(FindFirstObjectByType<Game>()==null){var g=new GameObject("Boltivox runtime");DontDestroyOnLoad(g);g.AddComponent<Game>();}}
  void Awake(){Application.targetFrameRate=60;Screen.sleepTimeout=SleepTimeout.NeverSleep;player=PlayerState.Load();player.Refresh(Utc);player.Save();Physics2D.gravity=new Vector2(0,-12);selectedLevel=Math.Min(10,player.level);RestoreRound();}
  void OnApplicationPause(bool p){if(p){player.Save();SaveRound();}}
  void OnApplicationQuit(){player.Save();SaveRound();}
  void Update(){player.Refresh(Utc);if(screen=="game"&&round!=null&&round.Status==RoundStatus.Playing&&!paused&&round.Wave!=shownWave&&Time.unscaledTime>=transitionAt)SpawnWave();}
  void SaveRound(){if(round==null||round.Status==RoundStatus.Won||charged){PlayerPrefs.DeleteKey(SessionKey);}else{var session=new Session{level=selectedLevel,slots=startSlots,protection=protectedStart,moves=journal.ToArray(),thawed=thawed.ToArray()};PlayerPrefs.SetString(SessionKey,JsonUtility.ToJson(session));}PlayerPrefs.Save();}
  void RestoreRound(){try{var raw=PlayerPrefs.GetString(SessionKey,"");if(string.IsNullOrEmpty(raw))return;var state=JsonUtility.FromJson<Session>(raw);if(state==null||state.level<1||state.level>10||state.level>player.level)throw new Exception("Invalid saved session");var res=Resources.Load<TextAsset>("level_"+state.level.ToString("000"));if(res==null)throw new Exception("Missing level");round=new WordRound(JsonUtility.FromJson<LevelData>(res.text),state.slots);foreach(var action in state.moves??Array.Empty<string>()){bool ok=round.Apply(action);if(!ok)throw new Exception("Invalid saved move");journal.Add(action);}if(round.Status==RoundStatus.Won)throw new Exception("Closed round");foreach(var id in state.thawed??Array.Empty<string>())thawed.Add(id);selectedLevel=state.level;startSlots=state.slots;protectedStart=state.protection;charged=false;credited=false;screen="game";SpawnWave();}catch{ClearBoard();round=null;journal.Clear();thawed.Clear();screen="home";PlayerPrefs.DeleteKey(SessionKey);PlayerPrefs.Save();}}
  void Notify(string s){notice=s;noticeUntil=Time.unscaledTime+3;}
  void ClearBoard(){foreach(var p in plates)if(p.go)Destroy(p.go);plates.Clear();}
  void OpenLevel(int id){if(round!=null&&round.Status==RoundStatus.Lost)Charge();if(!player.CanPlay(Utc)){screen="shop";Notify("No lives. Wait or refill.");return;}var resource=Resources.Load<TextAsset>("level_"+id.ToString("000"));if(resource==null){Notify("No more test levels.");return;}ClearBoard();round=new WordRound(JsonUtility.FromJson<LevelData>(resource.text),player.wordSlots);selectedLevel=id;protectedStart=player.Infinite(Utc);charged=false;credited=false;paused=false;thawed.Clear();journal.Clear();startSlots=player.wordSlots;hintId="";screen="game";shownWave=-1;SpawnWave();SaveRound();}
  Vector2 World(Vector2 p)=>new Vector2(p.x/100f,-p.y/100f);
  Vector2 Gui(Vector2 p)=>new Vector2(p.x*100f,-p.y*100f);
  void SpawnWave(){
   ClearBoard();shownWave=round.Wave;if(shownWave<0)return;
   var groups=round.Level.bolts.Where(b=>b.wave==shownWave).GroupBy(b=>b.plate).OrderByDescending(g=>g.Key);
   foreach(var group in groups){
    int index=group.Key;var bolts=group.ToArray();if(bolts.All(b=>round.Removed.Contains(b.id)))continue;int row=index%3,layer=index/3;
    var center=new Vector2(270+(layer==0?0:layer%2==1?20:-20),380+row*122+layer*16);
    float angle=(row==0?-9:row==1?10:-6)+(layer==0?0:layer*9);
    var go=new GameObject("Plate "+index);go.transform.position=World(center);go.transform.rotation=Quaternion.Euler(0,0,-angle);
    var body=go.AddComponent<Rigidbody2D>();body.mass=1.5f;body.linearDamping=.35f;body.angularDamping=.7f;
    var collider=go.AddComponent<BoxCollider2D>();collider.size=new Vector2(3.7f,.72f);collider.enabled=false;
    var physics=go.AddComponent<PlatePhysics>();var anchors=new Vector2[bolts.Length];
    for(int i=0;i<bolts.Length;i++){float dx=(i-(bolts.Length-1)/2f)*113f;Vector2 off=new Vector2(dx,0);float rad=angle*Mathf.Deg2Rad;anchors[i]=center+new Vector2(off.x*Mathf.Cos(rad),off.x*Mathf.Sin(rad));if(!round.Removed.Contains(bolts[i].id))physics.Attach(bolts[i].id,World(anchors[i]));}
    plates.Add(new Plate{go=go,body=body,physics=physics,bolts=bolts,anchors=anchors,center=center,angle=angle,index=index});
   }
  }
  void Tap(BoltData b,Plate plate){
   if(paused||!round.Available(b.id))return;
   if(b.kind==1&&!thawed.Contains(b.id)){thawed.Add(b.id);SaveRound();return;}
   if(!round.Tap(b.id))return;journal.Add(b.id);hintId="";plate.physics.Release(b.id);
   if(plate.bolts.All(x=>round.Removed.Contains(x.id))){plate.released=true;plate.go.GetComponent<BoxCollider2D>().enabled=true;plate.body.AddForce(new Vector2(plate.index%2==0?.2f:-.2f,-.2f),ForceMode2D.Impulse);}
   if(round.Status==RoundStatus.Won){credited=player.Win(selectedLevel,round.Level.reward);player.Save();transitionAt=Time.unscaledTime+.6f;}
   else if(round.Status==RoundStatus.Lost)Notify("Reserve full — use a second chance or retry");
   else if(round.Wave!=shownWave)transitionAt=Time.unscaledTime+.65f;SaveRound();
  }
  void UseMagnet(){if(player.magnets<=0||round.Status!=RoundStatus.Playing)return;var b=round.Level.bolts.FirstOrDefault(x=>x.wave==round.Wave&&!round.Removed.Contains(x.id)&&x.letter.Length==1&&round.Needed(x));if(b==null){Notify("No matching letter in this layer");return;}var plate=plates.FirstOrDefault(x=>x.bolts.Any(y=>y.id==b.id));if(plate==null||!round.Magnet(b.id))return;player.magnets--;journal.Add("@magnet:"+b.id);plate.physics.Release(b.id);if(plate.bolts.All(x=>round.Removed.Contains(x.id))){plate.released=true;plate.go.GetComponent<BoxCollider2D>().enabled=true;plate.body.AddForce(Vector2.down,ForceMode2D.Impulse);}if(round.Status==RoundStatus.Won){credited=player.Win(selectedLevel,round.Level.reward);transitionAt=Time.unscaledTime+.6f;}else if(round.Wave!=shownWave)transitionAt=Time.unscaledTime+.65f;player.Save();SaveRound();}
  void Charge(){if(charged)return;charged=true;player.Lose(Utc,protectedStart);}
  void Leave(){if(round!=null&&round.Status!=RoundStatus.Won){Charge();}ClearBoard();round=null;paused=false;screen="home";player.Save();SaveRound();}
  Texture2D Tex(Color col,bool circle=false){
   string key=ColorUtility.ToHtmlStringRGBA(col)+(circle?"c":"r");if(textures.TryGetValue(key,out var t))return t;
   int n=96;t=new Texture2D(n,n,TextureFormat.RGBA32,false);t.wrapMode=TextureWrapMode.Clamp;
   for(int y=0;y<n;y++)for(int x=0;x<n;x++){
    float u=(x+.5f)/n,v=(y+.5f)/n;float dx=Mathf.Abs(u-.5f),dy=Mathf.Abs(v-.5f);
    float dist=circle?Mathf.Sqrt(dx*dx+dy*dy)-.47f:Mathf.Sqrt(Mathf.Pow(Mathf.Max(dx-.33f,0),2)+Mathf.Pow(Mathf.Max(dy-.33f,0),2))-.14f;
    float alpha=Mathf.Clamp01(-dist*180);float edge=Mathf.Clamp01((-dist-.012f)*35);
    float light=.73f+.34f*v+.14f*Mathf.Exp(-Mathf.Pow((v-.82f)*9,2));
    Color c=Color.Lerp(new Color(.32f,.18f,.07f),col*light,edge);c.a=alpha*col.a;t.SetPixel(x,y,c);
   }t.Apply();textures[key]=t;return t;
  }
  void Panel(Rect r,Color col,bool circle=false){GUI.DrawTexture(new Rect(r.x+2,r.y+5,r.width,r.height),Tex(new Color(0,0,0,.32f),circle));GUI.DrawTexture(r,Tex(col,circle));}
  void Label(Rect r,string s,int size=24,Color? col=null,TextAnchor anchor=TextAnchor.MiddleCenter){var st=new GUIStyle(GUI.skin.label){fontSize=size,fontStyle=FontStyle.Bold,alignment=anchor,wordWrap=false,clipping=TextClipping.Clip};st.normal.textColor=col??Cream;GUI.Label(r,s,st);}
  bool Btn(Rect r,string s,Color col,int size=24,bool enabled=true){Panel(r,enabled?col:new Color(.32f,.29f,.29f));Label(r,s,size);bool old=GUI.enabled;GUI.enabled=enabled;bool hit=GUI.Button(r,GUIContent.none,GUIStyle.none);GUI.enabled=old;return hit;}
  void Bg(){GUI.DrawTexture(new Rect(0,0,W,H),Tex(new Color(.29f,.16f,.11f)),ScaleMode.StretchToFill);for(int i=0;i<12;i++){float y=i*84;GUI.color=new Color(.18f,.09f,.03f,.40f);GUI.DrawTexture(new Rect(0,y,W,2),Texture2D.whiteTexture);GUI.color=Color.white;}Panel(new Rect(15,15,510,930),new Color(.27f,.19f,.18f));}
  string Timer(long sec){sec=Math.Max(0,sec);return sec>=3600?(sec/3600).ToString("00")+":"+((sec/60)%60).ToString("00")+":"+(sec%60).ToString("00"):TimeSpan.FromSeconds(sec).ToString(@"mm\:ss");}
  void Header(string title){Panel(new Rect(15,12,510,82),Wood);Label(new Rect(20,17,500,40),title,33,Gold);Label(new Rect(24,57,245,32),player.Infinite(Utc)?"INF  "+Timer(player.infiniteUntilUtc-Utc):"LIVES "+player.lives+"/5"+(player.lives<5?"  "+Timer(player.nextLifeUtc-Utc):""),20);Label(new Rect(280,57,230,32),"COINS  "+player.coins,23,Gold);}
  void Home(){
   Header("BOLTIVOX");Panel(new Rect(35,115,470,350),Wood);Label(new Rect(35,125,470,55),"SCREW WORD PUZZLE",24,Gold);
   string w="BOLT";for(int i=0;i<4;i++){var r=new Rect(64+i*104,230+(i%2)*36,96,120);Panel(r,colors[i]);Panel(new Rect(r.x+12,r.y+18,72,72),new Color(.75f,.80f,.86f),true);Label(new Rect(r.x+12,r.y+18,72,72),w[i].ToString(),43,Dark);}
   Label(new Rect(40,385,460,46),"UNSCREW • COLLECT • SPELL",21);
   if(Btn(new Rect(55,480,430,98),player.level>10?"REPLAY TEST LEVELS":"PLAY   LEVEL "+player.level,colors[2],36)){if(player.level>10)screen="levels";else OpenLevel(player.level);}
   if(Btn(new Rect(35,602,228,84),"LEVELS",colors[0],28))screen="levels";
   if(Btn(new Rect(277,602,228,84),"SHOP",colors[1],28))screen="shop";
   if(Btn(new Rect(35,704,228,84),"RANKING",colors[3],24))screen="ranking";
   if(Btn(new Rect(277,704,228,84),"SETTINGS",colors[0],24))screen="settings";
   Panel(new Rect(35,815,470,60),Wood);Label(new Rect(35,815,470,60),"WORKSHOP PROGRESS   "+Math.Min(10,player.level-1)+"/10",23,Gold);
   Label(new Rect(20,902,500,35),"Version "+Application.version,17);
  }
  void Levels(){Header("LEVELS");for(int i=1;i<=10;i++){int k=i-1;var r=new Rect(42+(k%3)*154,138+(k/3)*135,140,112);if(Btn(r,i<=player.level?"LEVEL "+i+(i<player.level?"  ✓":""):"LOCKED",colors[k%colors.Length],20,i<=player.level))OpenLevel(i);}if(Btn(new Rect(35,850,470,70),"HOME",Wood))screen="home";}
  void Shop(){Header("SHOP");string[] names={"Hint +1","Reserve +1","Refill lives","Unlock word","Infinite lives 6h","Infinite lives 12h","Infinite lives 24h","Magnet +1","Clear reserve +1","Second chance +1"};int[] prices={50,300,300,player.wordSlots==2?2500:5000,5000,9000,16000,150,150,250};
   for(int i=0;i<names.Length;i++){float y=110+i*70;Panel(new Rect(30,y,480,65),Wood);Label(new Rect(48,y,302,65),names[i],21,Cream,TextAnchor.MiddleLeft);if(Btn(new Rect(350,y+5,145,55),prices[i].ToString(),colors[i%colors.Length],21,player.coins>=prices[i]&&(i!=3||player.wordSlots<4)&&(i!=2||player.lives<5))){if(i==0&&player.Spend(prices[i]))player.hints++;else if(i==1&&player.Spend(prices[i]))player.extraSlots++;else if(i==2&&player.Spend(prices[i])){player.lives=5;player.nextLifeUtc=0;}else if(i==3)player.BuyWordSlot();else if(i>=4&&i<=6)player.BuyInfinite(i==4?6:i==5?12:24,Utc);else if(i==7&&player.Spend(prices[i]))player.magnets++;else if(i==8&&player.Spend(prices[i]))player.clearReserves++;else if(i==9&&player.Spend(prices[i]))player.secondChances++;player.Save();Notify("Purchased");}}
   if(Btn(new Rect(30,850,480,72),"HOME",Wood))screen="home";
  }
  void Frame(Rect r,WordRound.Frame f,Color col){Panel(r,Gold);Panel(new Rect(r.x+4,r.y+4,r.width-8,r.height-8),col);Panel(new Rect(r.x+9,r.y+8,14,14),Gold,true);Panel(new Rect(r.xMax-23,r.y+8,14,14),Gold,true);Label(new Rect(r.x+26,r.y+2,r.width-52,30),f.Word,23);float cell=Mathf.Min(40,(r.width-16)/f.Word.Length);float x=r.center.x-cell*f.Word.Length/2;for(int j=0;j<f.Word.Length;j++){var q=new Rect(x+j*cell+2,r.y+34,cell-4,33);Panel(q,Cream);Label(q,f.Filled[j]?f.Word[j].ToString():"_",23,f.Filled[j]?Dark:new Color(.57f,.43f,.26f));}}
  void Board(){
   Panel(new Rect(25,300,490,420),new Color(.16f,.12f,.12f));Panel(new Rect(38,312,464,395),Wood);
   foreach(var p in plates){
    if(!p.go)continue;
    bool visible=p.bolts.Any(b=>round.Removed.Contains(b.id)||round.Available(b.id))||p.released;
    if(!visible){var old=GUI.color;GUI.color=new Color(1,1,1,.40f);var c=Gui(p.body.position);Panel(new Rect(c.x-184,c.y-36,368,72),colors[p.index%colors.Length]);GUI.color=old;continue;}
    Vector2 pos=Gui(p.body.position);if(pos.y>830)continue;var matrix=GUI.matrix;GUIUtility.RotateAroundPivot(-p.body.rotation,pos);Panel(new Rect(pos.x-184,pos.y-36,368,72),colors[p.index%colors.Length]);GUI.matrix=matrix;
   }
   if(round.Status!=RoundStatus.Playing||paused)return;
   foreach(var p in plates)for(int i=0;i<p.bolts.Length;i++){
    var b=p.bolts[i];if(!round.Available(b.id))continue;Vector2 c=p.anchors[i];var r=new Rect(c.x-35,c.y-35,70,70);
    Panel(r,hintId==b.id?Gold:new Color(.74f,.79f,.86f),true);Panel(new Rect(r.x+6,r.y+6,r.width-12,r.height-12),colors[p.index%colors.Length],true);Panel(new Rect(r.x+11,r.y+11,r.width-22,r.height-22),new Color(.85f,.88f,.91f),true);
    Label(r,b.letter,34,Dark);if(b.kind==1&&!thawed.Contains(b.id)){Panel(new Rect(r.x+45,r.y-6,30,30),colors[0],true);Label(new Rect(r.x+45,r.y-6,30,30),"2",19);}
    if(GUI.Button(r,GUIContent.none,GUIStyle.none)){Tap(b,p);return;}
   }
  }
  void GameScreen(){
   Header("LEVEL "+selectedLevel);Label(new Rect(20,100,500,30),"WORDS   "+round.Completed+" / "+round.Level.words.Length,21,Gold);
   for(int i=0;i<4;i++){var r=new Rect(22+(i%2)*250,136+(i/2)*78,245,73);if(i<round.Active.Count)Frame(r,round.Active[i],colors[i]);else if(i>=round.Slots){int price=round.Slots==2?2500:5000;if(Btn(r,"+ WORD   "+price,Wood,20,i==round.Slots&&player.coins>=price&&!paused&&round.Status==RoundStatus.Playing)){if(player.BuyWordSlot()&&round.ExpandWords()){journal.Add("@word");SaveRound();}}}else{Panel(r,new Color(.27f,.24f,.24f));Label(r,"COMPLETE",18,Gold);}}
   Board();
   Panel(new Rect(22,735,496,86),Wood);float cell=Mathf.Min(80,478f/round.Capacity);for(int i=0;i<round.Capacity;i++){var r=new Rect(30+i*cell,745,cell-6,66);bool danger=i==round.Capacity-1&&round.Reserve.Count>=round.Capacity-1;Panel(r,danger?new Color(.89f,.13f,.20f):i<round.Reserve.Count?Gold:new Color(.25f,.19f,.17f));Label(r,i<round.Reserve.Count?round.Reserve[i].ToString():"·",30,i<round.Reserve.Count?Dark:Cream);}
   bool playing=round.Status==RoundStatus.Playing&&!paused;
   if(Btn(new Rect(22,832,160,50),"HINT "+player.hints,colors[0],20,playing&&player.hints>0)){var b=round.Level.bolts.FirstOrDefault(x=>round.Available(x.id)&&round.Needed(x));if(b!=null){hintId=b.id;player.hints--;player.Save();}else Notify("No matching accessible bolt");}
   if(Btn(new Rect(190,832,160,50),"+ SLOT "+player.extraSlots,colors[1],20,playing&&player.extraSlots>0&&round.Capacity==5)){if(round.ExpandReserve()){player.extraSlots--;player.Save();journal.Add("@slot");SaveRound();}}
   if(Btn(new Rect(358,832,160,50),"PAUSE",Wood,20,playing))paused=true;
   if(Btn(new Rect(22,890,160,50),"MAGNET "+player.magnets,colors[3],19,playing&&player.magnets>0))UseMagnet();
   if(Btn(new Rect(190,890,328,50),"CLEAR RESERVE "+player.clearReserves,colors[2],20,playing&&player.clearReserves>0&&round.Reserve.Count>0)){if(round.ClearReserve()){player.clearReserves--;player.Save();journal.Add("@clear");SaveRound();}}
   if(round.Status==RoundStatus.Won&&Time.unscaledTime>=transitionAt){Panel(new Rect(45,300,450,360),Wood);Label(new Rect(45,325,450,70),"LEVEL COMPLETE!",36,Gold);Label(new Rect(45,405,450,55),!credited?"REPLAY COMPLETE":"REWARD +"+round.Level.reward,28);if(Btn(new Rect(80,480,380,70),selectedLevel<10?"NEXT LEVEL":"HOME",colors[2],29)){if(selectedLevel<10&&selectedLevel+1<=player.level)OpenLevel(selectedLevel+1);else Leave();}if(Btn(new Rect(80,565,380,65),"HOME",colors[0]))Leave();}
   if(round.Status==RoundStatus.Lost){Panel(new Rect(45,290,450,400),Wood);Label(new Rect(45,310,450,60),"RESERVE FULL!",34);Label(new Rect(45,375,450,45),"LIVES   "+player.lives+"/5",27);if(Btn(new Rect(80,430,380,64),player.secondChances>0?"USE SECOND CHANCE":"RESCUE   250 COINS",colors[3],23,player.secondChances>0||player.coins>=250)){if(player.secondChances>0)player.secondChances--;else player.coins-=250;if(round.SecondChance()){journal.Add("@rescue");player.Save();SaveRound();}}if(Btn(new Rect(80,510,380,65),"TRY AGAIN",colors[2],29))OpenLevel(selectedLevel);if(Btn(new Rect(80,590,380,65),"HOME",colors[0]))Leave();}
   if(paused){Panel(new Rect(45,300,450,360),Wood);Label(new Rect(45,325,450,70),"PAUSED",36,Gold);if(Btn(new Rect(80,415,380,70),"CONTINUE",colors[2]))paused=false;if(Btn(new Rect(80,500,380,65),"LEAVE (-1 LIFE)",colors[3],22))Leave();}
  }
  void OnGUI(){
   float scale=Mathf.Min(Screen.width/W,Screen.height/H);GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-W*scale)/2,(Screen.height-H*scale)/2,0),Quaternion.identity,new Vector3(scale,scale,1));
   Bg();switch(screen){case "home":Home();break;case "levels":Levels();break;case "shop":Shop();break;case "game":GameScreen();break;case "ranking":Header("LEADERBOARD");Label(new Rect(30,300,480,90),"ONLINE SERVICE NOT CONNECTED",23);if(Btn(new Rect(30,850,480,70),"HOME",Wood))screen="home";break;case "settings":Header("SETTINGS");Label(new Rect(30,200,480,70),"Game version "+Application.version,26);Label(new Rect(30,300,480,80),"Offline mechanics test",24);if(Btn(new Rect(30,850,480,70),"HOME",Wood))screen="home";break;}
   if(Time.unscaledTime<noticeUntil){Panel(new Rect(35,680,470,45),Dark);Label(new Rect(35,680,470,45),notice,19);}
   GUI.matrix=Matrix4x4.identity;
  }
 }
}