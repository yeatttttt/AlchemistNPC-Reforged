# Actual extracted booster branches: throwing crit is not summoner crit. No game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/AntiBuff.cs')
$start=$source.IndexOf('public override void Update(Player player, ref int buffIndex)')
if($start -lt 0){throw 'Missing production buff update'}
function Branch([string]$name,[string]$next){
 $a=$source.IndexOf("if (modPlayer.$name == 1)",$start)
 $b=$source.IndexOf("if (modPlayer.$next == 1)",[Math]::Max(0,$a))
 if($a -lt 0 -or $b -le $a){throw "Missing production branch $name"}
 return $source.Substring($a,$b-$a)
}
$skel=Branch 'SkeletronBooster' 'CustomBooster2'
$plant=Branch 'PlanteraBooster' 'GolemBooster'
$fish=Branch 'FishronBooster' 'MartianSaucerBooster'
$fixture=@"
using System;
namespace BoosterCritFixture {
 public enum DamageClass { Generic, Melee, Ranged, Magic, Throwing, Summon }
 public class Player {
  public float[] Crit=new float[6]; public float[] Damage=new float[6];
  public ref float GetCritChance(DamageClass d){return ref Crit[(int)d];}
  public ref float GetDamage(DamageClass d){return ref Damage[(int)d];}
  public struct Vec {public float X,Y;} public Vec velocity;
  public bool pStone,ZoneOverworldHeight; public float MountFishronSpecialCounter,moveSpeed,endurance; public int statDefense;
 }
 public class Mod {public int Calls,Bonus;public object Call(string method,Player player,int amount){if(method!="AddRogueCrit")throw new Exception("Unexpected call");Calls++;Bonus+=amount;return null;}}
 public static class ModLoader {public static Mod Candidate;public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("Unexpected mod");mod=Candidate;return mod!=null;}}
 public class State {public int SkeletronBooster,PlanteraBooster,FishronBooster;}
 public static class Actual {public static void Update(Player player,State modPlayer){$skel $plant $fish}}
 public static class Test {
  public static int Run(){int cases=0;
   for(int mask=0;mask<8;mask++)foreach(bool moving in new[]{false,true})foreach(bool surface in new[]{false,true})foreach(bool calamity in new[]{false,true}){
    var s=new State{SkeletronBooster=mask&1,PlanteraBooster=(mask>>1)&1,FishronBooster=(mask>>2)&1};
    var p=new Player{velocity=new Player.Vec{X=moving?1f:0f},ZoneOverworldHeight=surface};p.Crit[(int)DamageClass.Summon]=7;
    ModLoader.Candidate=calamity?new Mod():null;
    Actual.Update(p,s);
    bool a=s.SkeletronBooster==1,b=s.PlanteraBooster==1&&moving,c=s.FishronBooster==1&&surface;
    int expected=(a?10:0)+(b?5:0)+(c?4:0);
    foreach(var d in new[]{DamageClass.Melee,DamageClass.Ranged,DamageClass.Magic,DamageClass.Throwing}) if(p.Crit[(int)d]!=expected)throw new Exception("Missing original attack-class crit");
    if(p.Crit[(int)DamageClass.Summon]!=7||p.Crit[(int)DamageClass.Generic]!=0)throw new Exception("Changed unrelated class crit");
    if(Math.Abs(p.Damage[(int)DamageClass.Generic]-expected/100f)>0.00001f||p.pStone!=b||p.MountFishronSpecialCounter!=(s.FishronBooster==1?60f:0f)||p.statDefense!=(c?4:0)||Math.Abs(p.moveSpeed-(c?.1f:0f))>0.00001f||Math.Abs(p.endurance-(c?.04f:0f))>0.00001f)throw new Exception("Changed original noncrit effects");
    if(calamity&&(ModLoader.Candidate.Bonus!=expected||ModLoader.Candidate.Calls!=(a?1:0)+(b?1:0)+(c?1:0)))throw new Exception("Changed original optional Rogue calls");
    cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[BoosterCritFixture.Test]::Run()
Write-Output "Booster throwing crit: $count production-extracted cases passed (synthetic only)"
