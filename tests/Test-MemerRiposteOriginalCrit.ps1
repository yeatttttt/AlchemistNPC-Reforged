# Legacy behavior reference: VVV101/AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125
# Items/Equippable/MemerRiposte.cs: four independent class penalties -25/-15.
# tModLoader v2026.10.3.1 DamageClass.cs: vanilla damage classes inherit Generic.
# Execute actual production UpdateAccessory body against a focused model of that inheritance.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/Equippable/MemerRiposte.cs')
$m=[regex]::Match($src,'(?s)public override void UpdateAccessory\(Player player, bool hideVisual\).*?\r?\n        }')
if(!$m.Success){throw 'Missing production MemerRiposte.UpdateAccessory body'}
$body=$m.Value.Replace('public override void','public void')
$fixture=@"
using System;
using System.Collections.Generic;
namespace MemerRiposteParityFixture {
 public static class DamageClass {
  public const int Generic=0,Melee=1,Ranged=2,Magic=3,Throwing=4,Summon=5;
 }
 public class AlchemistNPCRebornPlayer {
  public bool AutoinjectorMK2,MemersRiposte;
 }
 public class Player {
  public readonly AlchemistNPCRebornPlayer Stats=new AlchemistNPCRebornPlayer();
  public float[] damage={1f,1f,1f,1f,1f,1f}, crit={2f,30f,31f,32f,33f,34f};
  public T GetModPlayer<T>() where T:class=>Stats as T;
  public ref float GetDamage(int type)=>ref damage[type];
  public ref float GetCritChance(int type)=>ref crit[type];
  public float EffectiveCrit(int type)=>crit[type]+(type==DamageClass.Generic?0:crit[DamageClass.Generic]);
 }
 public class Mod {
  public List<int> Calls=new List<int>();
  public Player ExpectedOwner;
  public void Call(string method,Player owner,int amount){
   if(method!="AddRogueCrit"||!ReferenceEquals(owner,ExpectedOwner))throw new Exception("optional call identity changed");
   Calls.Add(amount);
  }
 }
 public static class ModLoader {
  public static Mod Calamity;
  public static int Lookups;
  public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("unexpected optional lookup");Lookups++;mod=Calamity;return mod!=null;}
 }
 public class MemerRiposte {
  $body
 }
 public static class Tests {
  static int checks;
  static void Check(bool ok,string name){if(!ok)throw new Exception(name);checks++;}
  static bool Near(float a,float b)=>Math.Abs(a-b)<0.0001f;
  public static int Run(){
   foreach(bool mk2 in new[]{false,true}){
    foreach(bool optional in new[]{false,true}){
     var p=new Player();p.Stats.AutoinjectorMK2=mk2;
     float[] before=new float[6];for(int c=0;c<6;c++)before[c]=p.EffectiveCrit(c);
     var mod=optional?new Mod{ExpectedOwner=p}:null;ModLoader.Calamity=mod;ModLoader.Lookups=0;
     new MemerRiposte().UpdateAccessory(p,false);
     int penalty=mk2?15:25;
     Check(p.crit[DamageClass.Generic]==2&&p.crit[DamageClass.Summon]==34,"Generic/Summon must stay unchanged, MK2="+mk2);
     foreach(int c in new[]{DamageClass.Melee,DamageClass.Ranged,DamageClass.Magic,DamageClass.Throwing})
      Check(Near(p.EffectiveCrit(c),before[c]-penalty),"exact single class penalty, MK2="+mk2+" class="+c);
     Check(Near(p.EffectiveCrit(DamageClass.Summon),before[DamageClass.Summon]),"unrelated inherited crit unchanged");
     Check(Near(p.damage[DamageClass.Generic],1.15f)&&p.damage[DamageClass.Melee]==1f&&p.damage[DamageClass.Ranged]==1f&&p.damage[DamageClass.Magic]==1f&&p.damage[DamageClass.Throwing]==1f&&p.damage[DamageClass.Summon]==1f,"existing generic damage only");
     Check(p.Stats.MemersRiposte&&p.Stats.AutoinjectorMK2==mk2&&ModLoader.Lookups==1,"existing flags and optional lookup");
     if(optional)Check(mod.Calls.Count==(mk2?2:1)&&mod.Calls[0]==-25&&(!mk2||mod.Calls[1]==10),"existing optional Calamity calls retained");
    }
   }
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[MemerRiposteParityFixture.Tests]::Run()
Write-Output "MEMER_RIPOSTE_ORIGINAL_CRIT_PASS groups=$n production-extracted branch + Generic inheritance model, not native runtime"
