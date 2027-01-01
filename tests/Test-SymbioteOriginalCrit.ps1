# Legacy behavior reference: VVV101/AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125
# Items/Equippable/Symbiote.cs: independent melee/ranged/magic/thrown crit +5/+7/+10.
# tModLoader v2026.10.3.1 DamageClass.cs: vanilla damage classes inherit Generic.
# Execute the actual accessory method against a focused model, not native runtime.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/Equippable/Symbiote.cs')
$m=[regex]::Match($src,'(?s)public override void UpdateAccessory\(Player player, bool hideVisual\).*?\r?\n        }')
if(!$m.Success){throw 'Missing production Symbiote.UpdateAccessory body'}
$body=$m.Value.Replace('public override void','public void')
$fixture=@"
using System;
using System.Collections.Generic;
namespace SymbioteParityFixture {
 public static class DamageClass {
  public const int Generic=0,Melee=1,Ranged=2,Magic=3,Throwing=4,Summon=5;
 }
 public static class Main {public static bool hardMode;}
 public static class NPC {public static bool downedMoonlord;}
 public class AlchemistNPCRebornPlayer {public bool Symbiote;}
 public class Item {public int potionDelay;}
 public class Player {
  public readonly AlchemistNPCRebornPlayer Stats=new AlchemistNPCRebornPlayer();
  public float[] damage={1f,1f,1f,1f,1f,1f}, crit={2f,30f,31f,32f,33f,34f};
  public int lifeRegen=10,statDefense=20,statLife,statLifeMax2=100;
  public float endurance=0.1f;public bool longInvince;
  public List<int> Buffs=new List<int>();
  public T GetModPlayer<T>() where T:class=>Stats as T;
  public ref float GetDamage(int type)=>ref damage[type];
  public ref float GetCritChance(int type)=>ref crit[type];
  public float EffectiveCrit(int type)=>crit[type]+(type==DamageClass.Generic?0:crit[DamageClass.Generic]);
  public void AddBuff(int id,int duration,bool quiet){if(duration!=2||!quiet)throw new Exception("legacy buff args changed");Buffs.Add(id);}
 }
 public class ModBuff {public int Type;}
 public class Mod {
  public List<int> Calls=new List<int>();public Player ExpectedOwner;
  public T Find<T>(string name) where T:ModBuff,new(){if(name!="SymbOff"&&name!="SymbDef")throw new Exception("unexpected buff lookup");return new T{Type=name=="SymbOff"?1:2};}
  public void Call(string method,Player owner,int amount){if(method!="AddRogueCrit"||!ReferenceEquals(owner,ExpectedOwner))throw new Exception("optional call identity changed");Calls.Add(amount);}
 }
 public static class ModLoader {
  public static Mod Calamity;public static int Lookups;
  public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("unexpected optional lookup");Lookups++;mod=Calamity;return mod!=null;}
 }
 public class Symbiote {
  public static int p=5,r=2,d=2,e=2,s=10;public static bool show,SS;
  public Item Item=new Item();public Mod Mod=new Mod();
  $body
 }
 public static class Tests {
  static int checks;
  static void Check(bool ok,string name){if(!ok)throw new Exception(name);checks++;}
  static bool Near(float a,float b)=>Math.Abs(a-b)<0.0001f;
  public static int Run(){
   for(int tier=0;tier<3;tier++){
    Main.hardMode=tier!=0;NPC.downedMoonlord=tier==2;
    foreach(int hp in new[]{49,50,51})foreach(bool optional in new[]{false,true}){
     var p=new Player{statLife=hp};Symbiote.p=5;Symbiote.r=2;Symbiote.d=2;Symbiote.e=2;Symbiote.s=10;Symbiote.show=false;Symbiote.SS=false;
     float[] before=new float[6];for(int c=0;c<6;c++)before[c]=p.EffectiveCrit(c);
     var mod=optional?new Mod{ExpectedOwner=p}:null;ModLoader.Calamity=mod;ModLoader.Lookups=0;
     var accessory=new Symbiote();accessory.UpdateAccessory(p,false);
     int bonus=new[]{5,7,10}[tier];int regen=new[]{2,4,6}[tier],def=new[]{2,4,6}[tier],reduction=new[]{5,7,10}[tier],speed=new[]{10,15,20}[tier];
     Check(p.crit[DamageClass.Generic]==2&&p.crit[DamageClass.Summon]==34,"Generic/Summon must stay unchanged, tier="+tier);
     foreach(int c in new[]{DamageClass.Melee,DamageClass.Ranged,DamageClass.Magic,DamageClass.Throwing})
      Check(Near(p.EffectiveCrit(c),before[c]+bonus),"exact single class bonus tier="+tier+" class="+c);
     Check(Near(p.EffectiveCrit(DamageClass.Summon),before[DamageClass.Summon]),"unrelated inherited crit unchanged");
     if(hp<50){regen+=new[]{3,6,9}[tier];def+=new[]{8,11,14}[tier];reduction+=new[]{5,8,10}[tier];}
     Check(Near(p.damage[DamageClass.Generic],1f+bonus/100f)&&p.damage[DamageClass.Melee]==1f&&p.damage[DamageClass.Ranged]==1f&&p.damage[DamageClass.Magic]==1f&&p.damage[DamageClass.Throwing]==1f&&p.damage[DamageClass.Summon]==1f,"existing generic damage only");
     Check(p.lifeRegen==10+regen&&p.statDefense==20+def&&Near(p.endurance,0.1f+reduction/100f),"existing progression and defensive stats");
     Check(Symbiote.p==bonus&&Symbiote.r==regen&&Symbiote.d==def&&Symbiote.e==reduction&&Symbiote.s==speed&&Symbiote.show,"existing tooltip values");
     Check(accessory.Item.potionDelay==2100&&p.longInvince,"existing potion delay and invincibility");
     Check(p.Stats.Symbiote==(hp>50)&&Symbiote.SS==(hp>50)&&p.Buffs.Count==(hp==50?0:1)&&(hp==50||p.Buffs[0]==(hp>50?1:2)),"existing HP mode including exact half");
     Check(ModLoader.Lookups==1&&(!optional||(mod.Calls.Count==1&&mod.Calls[0]==bonus)),"existing optional call retained");
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[SymbioteParityFixture.Tests]::Run()
Write-Output "SYMBIOTE_ORIGINAL_CRIT_PASS groups=$n production-extracted progression/HP modes + Generic inheritance model, not native runtime"
