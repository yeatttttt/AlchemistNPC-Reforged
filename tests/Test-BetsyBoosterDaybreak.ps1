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
 public class Item{} public class Projectile{}
 public static class BuffID {public const int Daybreak=189,BetsysCurse=203,Ichor=69;}
 public static class ModContent{public static int BuffType<T>(){return typeof(T)==typeof(Buffs.Corrosion)?400:401;}}
 public static class Buffs{public class Corrosion{}public class RainbowFlaskBuff{}}
 public class Player{public bool Rainbow;public bool HasBuff(int id){return Rainbow&&id==401;}}
 public class NPC{
  public bool friendly;public bool[] buffImmune=new bool[512];public struct HitInfo{}
  public List<int> Types=new List<int>();public List<int> Times=new List<int>();
  public void AddBuff(int type,int time){if(buffImmune[type])throw new Exception("Applied immune buff without clearing flag");Types.Add(type);Times.Add(time);}
 }
 public class ModPlayer{public Player Player=new Player();public virtual void OnHitNPCWithItem(Item item,NPC target,NPC.HitInfo hit,int damageDone){}public virtual void OnHitNPCWithProj(Projectile proj,NPC target,NPC.HitInfo hit,int damageDone){}}
 public class Actual:ModPlayer{public int BetsyBooster;$hooks}
 public static class Test{
  public static int Run(){int cases=0;
   foreach(int state in new[]{-1,0,1,2})foreach(bool friendly in new[]{false,true})foreach(bool immune in new[]{false,true})foreach(bool projectile in new[]{false,true}){
    var a=new Actual{BetsyBooster=state};var target=new NPC{friendly=friendly};target.buffImmune[BuffID.Daybreak]=immune;target.buffImmune[BuffID.Ichor]=true;target.buffImmune[17]=true;var other=new NPC();other.buffImmune[BuffID.Daybreak]=true;
    if(projectile)a.OnHitNPCWithProj(new Projectile(),target,new NPC.HitInfo(),20);else a.OnHitNPCWithItem(new Item(),target,new NPC.HitInfo(),20);
    bool expected=state==1&&!friendly;
    if(target.Types.Count!=(expected?1:0)||target.buffImmune[BuffID.Daybreak]!=(immune&&!expected)||!target.buffImmune[BuffID.Ichor]||!target.buffImmune[17]||!other.buffImmune[BuffID.Daybreak]||a.BetsyBooster!=state)throw new Exception("Wrong hit scope or immunity side effect");
    if(expected&&(target.Types[0]!=BuffID.Daybreak||target.Times[0]!=300))throw new Exception("Wrong Daybreak ID or duration");
    cases++;
   }
   foreach(int state in new[]{0,1}){
    var a=new Actual{BetsyBooster=state};a.Player.Rainbow=true;var target=new NPC();target.buffImmune[BuffID.Daybreak]=true;target.buffImmune[BuffID.BetsysCurse]=true;target.buffImmune[BuffID.Ichor]=true;
    a.OnHitNPCWithProj(new Projectile(),target,new NPC.HitInfo(),20);
    int offset=state==1?1:0;
    if(target.Types.Count!=4+offset||target.Types[offset]!=400||target.Types[offset+1]!=BuffID.BetsysCurse||target.Types[offset+2]!=BuffID.Ichor||target.Types[offset+3]!=BuffID.Daybreak)throw new Exception("Rainbow Flask changed");
    for(int i=offset;i<target.Times.Count;i++)if(target.Times[i]!=600)throw new Exception("Rainbow Flask duration changed");
    if(offset==1&&(target.Types[0]!=BuffID.Daybreak||target.Times[0]!=300))throw new Exception("Wrong booster effect overlap");cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BetsyDaybreakFixture.Test]::Run()
Write-Output "Betsy Booster: $count production-extracted typed hit, immunity and existing Rainbow Flask regression cases passed (synthetic only)"
