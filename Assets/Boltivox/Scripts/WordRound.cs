using System;
using System.Collections.Generic;
using System.Linq;
namespace Boltivox {
 [Serializable] public sealed class BoltData {public string id,letter;public string[] blockedBy;public int plate,wave,kind;}
 [Serializable] public sealed class LevelData {public int id,reward;public string[] words;public BoltData[] bolts;public string[] solution;}
 public enum RoundStatus {Playing,Won,Lost}
 public sealed class WordRound {
  public sealed class Frame {public readonly string Word;public readonly bool[] Filled;public Frame(string word){Word=word;Filled=new bool[word.Length];}public bool Complete=>Filled.All(x=>x);public bool Put(char c){for(int i=0;i<Word.Length;i++)if(!Filled[i]&&Word[i]==c){Filled[i]=true;return true;}return false;}}
  public readonly LevelData Level;public readonly List<Frame> Active=new List<Frame>();public readonly List<char> Reserve=new List<char>();public readonly HashSet<string> Removed=new HashSet<string>();
  public int Completed{get;private set;}public int NextWord{get;private set;}public int Slots{get;private set;}public int Capacity{get;private set;}=5;public RoundStatus Status{get;private set;}
  public WordRound(LevelData level,int slots=2){Level=level;Slots=Math.Max(2,Math.Min(4,slots));Fill();}
  void Fill(){while(Active.Count<Slots&&NextWord<Level.words.Length)Active.Add(new Frame(Level.words[NextWord++]));}
  bool Put(char c){foreach(var f in Active)if(f.Put(c))return true;return false;}
  void Settle(){bool changed;do{changed=false;for(int i=Active.Count-1;i>=0;i--)if(Active[i].Complete){Active.RemoveAt(i);Completed++;changed=true;}Fill();for(int i=0;i<Reserve.Count;){if(Put(Reserve[i])){Reserve.RemoveAt(i);changed=true;}else i++;}}while(changed);}
  void Check(){if(Reserve.Count>=Capacity)Status=RoundStatus.Lost;else if(Completed==Level.words.Length&&Removed.Count==Level.bolts.Length)Status=RoundStatus.Won;}
  public int Wave=>Level.bolts.Where(b=>!Removed.Contains(b.id)).Select(b=>b.wave).DefaultIfEmpty(-1).Min();
  public bool Available(string id){var b=Level.bolts.FirstOrDefault(x=>x.id==id);return Status==RoundStatus.Playing&&b!=null&&b.wave==Wave&&!Removed.Contains(id)&&(b.blockedBy??Array.Empty<string>()).All(Removed.Contains);}
  public bool Needed(BoltData b)=>b.letter.Any(c=>Active.Any(f=>Enumerable.Range(0,f.Word.Length).Any(i=>!f.Filled[i]&&f.Word[i]==c)));
  public bool Tap(string id){if(!Available(id))return false;var b=Level.bolts.First(x=>x.id==id);Removed.Add(id);foreach(char c in b.letter){if(!Put(c))Reserve.Add(c);Settle();}Check();return true;}
  public bool ExpandReserve(){if(Status!=RoundStatus.Playing||Capacity>=6)return false;Capacity++;return true;}
  public bool ExpandWords(){if(Status!=RoundStatus.Playing||Slots>=4)return false;Slots++;Fill();Settle();Check();return true;}
 }
}