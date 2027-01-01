# Original MoonLord booster incoming NPC/projectile mitigation using extracted modern hooks.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornPlayer.cs')
$matches=[regex]::Matches($source,'(?s)public override void ModifyHitBy(?:NPC|Projectile)\([^\r\n]+\)\s*\{[^{}]*\}')
if($matches.Count-ne 2){throw 'Expected exactly two scoped incoming hit hooks'}
$hooks=($matches|ForEach-Object Value) -join "`n"
$fixture=@"
using System;
namespace MoonLordMitigationFixture {
 public class NPC{} public class Projectile{}
 public class Player {public struct HurtModifiers {public bool PvP;public float FinalDamage,SourceDamage,Other;}}
 public class ModPlayer {
  public virtual void ModifyHitByNPC(NPC npc,ref Player.HurtModifiers modifiers){}
  public virtual void ModifyHitByProjectile(Projectile proj,ref Player.HurtModifiers modifiers){}
 }
 public class Actual:ModPlayer {public int MoonLordBooster; $hooks}
 public static class Test {
  public static int Run(){int cases=0;
   foreach(int state in new[]{-1,0,1,2})foreach(bool npc in new[]{false,true})foreach(bool pvp in new[]{false,true})foreach(float original in new[]{.65f,1f,1.25f}){
    var actual=new Actual{MoonLordBooster=state};var hit=new Player.HurtModifiers{PvP=pvp,FinalDamage=original,SourceDamage=.8f,Other=3f};
    if(npc)actual.ModifyHitByNPC(new NPC(),ref hit);else actual.ModifyHitByProjectile(new Projectile(),ref hit);
    float expected=state==1&&!pvp?original*.9f:original;
    if(Math.Abs(hit.FinalDamage-expected)>0.00001f||hit.SourceDamage!=.8f||hit.Other!=3f||hit.PvP!=pvp||actual.MoonLordBooster!=state)throw new Exception("Wrong scoped mitigation or side effect");
    cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[MoonLordMitigationFixture.Test]::Run()
Write-Output "Moon Lord booster: $count production-extracted NPC/projectile state, PvP and modifier cases passed (synthetic only)"
