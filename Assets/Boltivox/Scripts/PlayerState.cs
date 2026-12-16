using System;
using UnityEngine;
namespace Boltivox {
 [Serializable] public sealed class PlayerState {
  public int lives=5, coins=300, level=1, wordSlots=2, hints=3, extraSlots=1;
  public int magnets=2,clearReserves=1,secondChances=0;
  public long nextLifeUtc, infiniteUntilUtc,lastSeenUtc;
  public const int MaxLives=5, LifeSeconds=1800;
  public void Refresh(long utc){utc=Math.Max(utc,lastSeenUtc);lastSeenUtc=utc;lives=Math.Max(0,Math.Min(5,lives));if(lives==5){nextLifeUtc=0;return;}if(nextLifeUtc<=0)nextLifeUtc=utc+1800;while(lives<5&&utc>=nextLifeUtc){lives++;nextLifeUtc+=1800;}if(lives==5)nextLifeUtc=0;}
  public bool Infinite(long utc)=>infiniteUntilUtc>Math.Max(utc,lastSeenUtc);
  public bool CanPlay(long utc){Refresh(utc);return lives>0||Infinite(utc);}
  public void Lose(long utc,bool protectedAtStart){Refresh(utc);if(protectedAtStart||Infinite(utc)||lives==0)return;if(lives==5)nextLifeUtc=lastSeenUtc+1800;lives--;Save();}
  public bool BuyInfinite(int hours,long utc){Refresh(utc);int price=hours==6?5000:hours==12?9000:hours==24?16000:-1;if(price<0||coins<price)return false;coins-=price;infiniteUntilUtc=Math.Max(lastSeenUtc,infiniteUntilUtc)+hours*3600L;Save();return true;}
  public bool BuyWordSlot(){int price=wordSlots==2?2500:wordSlots==3?5000:-1;if(price<0||coins<price)return false;coins-=price;wordSlots++;Save();return true;}
  public bool Spend(int n){if(n<0||coins<n)return false;coins-=n;Save();return true;}
  public bool Win(int completedLevel,int reward){if(completedLevel!=level||reward<0)return false;coins+=reward;level++;Save();return true;}
  const string Key="boltivox.player.v1";
  public static PlayerState Load(){try{var s=PlayerPrefs.GetString(Key,"");return string.IsNullOrEmpty(s)?new PlayerState():JsonUtility.FromJson<PlayerState>(s)??new PlayerState();}catch{return new PlayerState();}}
  public void Save(){PlayerPrefs.SetString(Key,JsonUtility.ToJson(this));PlayerPrefs.Save();}
 }
}