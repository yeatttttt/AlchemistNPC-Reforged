# Original Betsy Booster Daybreak effect, extracted typed hooks (no game or networking).
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornPlayer.cs')
$start=$source.IndexOf('private void ApplyBetsyDaybreak(')
$end=$source.IndexOf('// Preserve the original Moon Lord', $start)
if($start -lt 0 -or $end -le $start){throw 'Scoped hit hooks missing'}
$hooks=$source.Substring($start,$end-$start)
$genericStart=$source.IndexOf('public override void OnHitNPC(NPC target')
if($genericStart -lt 0 -or $genericStart -ge $start){throw 'Generic hook missing'}
$generic=$source.Substring($genericStart,$start-$genericStart)
if($generic.Contains('ApplyBetsyDaybreak(') -or $generic.Contains('BetsyBooster')){throw 'Betsy effect duplicated in generic hook'}
if(([regex]::Matches($source,'ApplyBetsyDaybreak\(')).Count -ne 3){throw 'Expected one helper and exactly two typed call sites'}
$fixture=@"
using System;
using System.Collections.Generic;
namespace BetsyDaybreakFixture {
 public class Item{} public class Projectile{public static void NewProjectile(object source,float x,float y,float a,float b,int type,int damage,int knockback,int owner){Calls++;}public static int Calls;} public class ModBuff{public int Type=402;} public class ModProjectile{public int Type=403;} public class Mod{public T Find<T>(string name) where T:new(){return new T();}} public class Entity{public object GetSource_FromThis(string s){return null;}} public struct Point{public float X,Y;}
 public static class BuffID {public const int Daybreak=189,BetsysCurse=203,Ichor=69,Regeneration=2;}
 public static class ModContent{public static int BuffType<T>(){return typeof(T)==typeof(Buffs.Corrosion)?400:401;}}
 public static class Buffs{public class Corrosion{}public class RainbowFlaskBuff{}}
 public class Player:Entity{public bool Rainbow,Snatcher;public int whoAmI;public bool HasBuff(int id){return (Rainbow&&id==401)||(Snatcher&&id==402);}}
 public class NPC{
  public bool friendly;public Point Center;public bool[] buffImmune=new bool[512];public struct HitInfo{}
  public List<int> Types=new List<int>();public List<int> Times=new List<int>();
  public void AddBuff(int type,int time){if(buffImmune[type])throw new Exception("Applied immune buff without clearing flag");Types.Add(type);Times.Add(time);}
 }
 public class ModPlayer{public Player Player=new Player();public Mod Mod=new Mod();public virtual void OnHitNPC(NPC target,NPC.HitInfo hit,int damageDone){}public virtual void OnHitNPCWithItem(Item item,NPC target,NPC.HitInfo hit,int damageDone){}public virtual void OnHitNPCWithProj(Projectile proj,NPC target,NPC.HitInfo hit,int damageDone){}}
 public class Actual:ModPlayer{public int BetsyBooster,SnatcherCounter;public bool CursedMirror;$generic $hooks}
 public static class Test{
  public static int Run(){int cases=0;
   foreach(int state in new[]{-1,0,1,2})foreach(bool friendly in new[]{false,true})foreach(bool immune in new[]{false,true})foreach(bool projectile in new[]{false,true}){
    var a=new Actual{BetsyBooster=state};var target=new NPC{friendly=friendly};target.buffImmune[BuffID.Daybreak]=immune;target.buffImmune[BuffID.Ichor]=true;target.buffImmune[17]=true;var other=new NPC();other.buffImmune[BuffID.Daybreak]=true;
    a.OnHitNPC(target,new NPC.HitInfo(),20);if(projectile)a.OnHitNPCWithProj(new Projectile(),target,new NPC.HitInfo(),20);else a.OnHitNPCWithItem(new Item(),target,new NPC.HitInfo(),20);
    bool expected=state==1&&!friendly;
    if(target.Types.Count!=(expected?1:0)||target.buffImmune[BuffID.Daybreak]!=(immune&&!expected)||!target.buffImmune[BuffID.Ichor]||!target.buffImmune[17]||!other.buffImmune[BuffID.Daybreak]||a.BetsyBooster!=state)throw new Exception("Wrong hit scope or immunity side effect");
    if(expected&&(target.Types[0]!=BuffID.Daybreak||target.Times[0]!=300))throw new Exception("Wrong Daybreak ID or duration");
    cases++;
   }
   foreach(int state in new[]{-1,0,1,2})foreach(bool friendly in new[]{false,true})foreach(bool projectile in new[]{false,true})foreach(bool rainbow in new[]{false,true})foreach(bool immune in new[]{false,true}){
    var a=new Actual{BetsyBooster=state};a.Player.Rainbow=rainbow;var target=new NPC{friendly=friendly};
    target.buffImmune[BuffID.Daybreak]=immune;target.buffImmune[BuffID.BetsysCurse]=immune;target.buffImmune[BuffID.Ichor]=immune;target.buffImmune[17]=true;
    // Pinned PlayerLoader.OnHitNPCWithItem/OnHitNPCWithProj each dispatch generic first.
    a.OnHitNPC(target,new NPC.HitInfo(),20);
    if(projectile)a.OnHitNPCWithProj(new Projectile(),target,new NPC.HitInfo(),20);else a.OnHitNPCWithItem(new Item(),target,new NPC.HitInfo(),20);
    bool betsy=state==1&&!friendly, flask=rainbow&&!friendly;int offset=betsy?1:0;
    if(target.Types.Count!=offset+(flask?4:0))throw new Exception("Wrong per-hit application count");
    if(betsy&&(target.Types[0]!=BuffID.Daybreak||target.Times[0]!=300))throw new Exception("Wrong Betsy order/duration");
    if(flask){
     int[] types={400,BuffID.BetsysCurse,BuffID.Ichor,BuffID.Daybreak};
     for(int i=0;i<4;i++)if(target.Types[offset+i]!=types[i]||target.Times[offset+i]!=600)throw new Exception("Wrong Rainbow order/duration");
    }
    if(target.buffImmune[BuffID.Daybreak]!=(immune&&!betsy&&!flask)||target.buffImmune[BuffID.BetsysCurse]!=(immune&&!flask)||target.buffImmune[BuffID.Ichor]!=(immune&&!flask)||!target.buffImmune[17])throw new Exception("Wrong immunity side effect");
    cases++;
   }
   foreach(bool friendly in new[]{false,true})foreach(bool projectile in new[]{false,true}){
    var a=new Actual{BetsyBooster=0,SnatcherCounter=12500,CursedMirror=true};a.Player.Snatcher=true;var target=new NPC{friendly=friendly};Projectile.Calls=0;
    a.OnHitNPC(target,new NPC.HitInfo(),20);
    if(projectile)a.OnHitNPCWithProj(new Projectile(),target,new NPC.HitInfo(),20);else a.OnHitNPCWithItem(new Item(),target,new NPC.HitInfo(),20);
    if(Projectile.Calls!=0||target.Types.Count!=1||target.Types[0]!=BuffID.Regeneration||target.Times[0]!=100)throw new Exception("Outgoing hit must not reflect; CursedMirror unchanged");
    cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BetsyDaybreakFixture.Test]::Run()
Write-Output "Betsy Booster: $count production-extracted generic+typed dispatch, immunity, Rainbow order and unrelated generic regression cases passed (synthetic only)"
