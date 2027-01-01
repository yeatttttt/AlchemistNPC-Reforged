# Original behavior reference: VVV101/AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125
# Buffs/Hate.cs: original thrownCrit +15, not summon. Pinned modern DamageClass.Throwing
# is the class intended for modded throwing items. Execute actual extracted Update body.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/Hate.cs')
$m=[regex]::Match($src,'(?s)public override void Update\(Player player, ref int buffIndex\).*?\r?\n        }')
if(!$m.Success){throw 'Missing production Hate.Update body'}
$body=$m.Value.Replace('public override void','public void')
$fixture=@"
using System;
namespace HateParityFixture {
 public class DamageClass {
  public static readonly int Generic=0,Melee=1,Ranged=2,Magic=3,Throwing=4,Summon=5;
 }
 public class Player {
  public int statLife=50,statLifeMax2=100,lifeRegen=3,statDefense=40,HealCalls,HealAmount;
  public float endurance=0.25f;
  public float[] damage={1f,1f,1f,1f,1f,1f}, crit={2f,3f,4f,5f,6f,7f};
  public ref float GetDamage(int type)=>ref damage[type];
  public ref float GetCritChance(int type)=>ref crit[type];
  public void HealEffect(int amount,bool broadcast){if(!broadcast)throw new Exception("legacy heal flag changed");HealCalls++;HealAmount=amount;}
 }
 public class Mod {
  public int Calls;
  public void Call(string method,Player owner,int amount){
   if(method!="AddRogueCrit"||owner==null||amount!=15)throw new Exception("Calamity call changed");
   Calls++;
  }
 }
 public static class ModLoader {
  public static Mod Calamity;
  public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("unexpected optional lookup");mod=Calamity;return mod!=null;}
 }
 public class Hate {
  public static int count=0;
  $body
 }
 public static class Tests {
  static int checks;
  static void Check(bool ok,string name){if(!ok)throw new Exception(name);checks++;}
  static bool Near(float a,float b)=>Math.Abs(a-b)<0.0001f;
  public static int Run(){
   var p=new Player();int index=2;Hate.count=0;ModLoader.Calamity=null;new Hate().Update(p,ref index);
   Check(p.crit[DamageClass.Melee]==18&&p.crit[DamageClass.Ranged]==19&&p.crit[DamageClass.Magic]==20,"legacy melee/ranged/magic +15 retained");
   Check(p.crit[DamageClass.Throwing]==21,"legacy thrown +15 restored");
   Check(p.crit[DamageClass.Summon]==7&&p.crit[DamageClass.Generic]==2,"summon/generic critical untouched");
   Check(Near(p.damage[DamageClass.Generic],1.15f)&&p.lifeRegen==23&&Near(p.endurance,0.10f)&&p.statDefense==10,"other buff stats unchanged");
   Check(index==2&&Hate.count==1&&p.statLife==50&&p.HealCalls==0,"normal healing counter and index unchanged");
   p=new Player();Hate.count=12;new Hate().Update(p,ref index);
   Check(p.statLife==55&&p.HealCalls==1&&p.HealAmount==5&&Hate.count==1,"existing healing threshold and effect retained");
   p=new Player{statLife=100};Hate.count=12;ModLoader.Calamity=new Mod();new Hate().Update(p,ref index);
   Check(Hate.count==12&&p.statLife==100&&p.HealCalls==0,"full health no healing/counter change");
   Check(ModLoader.Calamity.Calls==1,"existing optional Calamity exact call once");
   Check(p.crit[DamageClass.Throwing]==21&&p.crit[DamageClass.Summon]==7,"throwing not summon even with optional call");
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[HateParityFixture.Tests]::Run()
Write-Output "HATE_ORIGINAL_THROWING_CRIT_PASS groups=$n production-extracted vanilla stat and optional-call fixture; no real mod/game"