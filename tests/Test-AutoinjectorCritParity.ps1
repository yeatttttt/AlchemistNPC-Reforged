# Verify original individual-class crit bonuses using exact production accessory hooks. No game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
function Extract([string]$name){
 $s=Get-Content -Raw -LiteralPath (Join-Path $root "Items/Equippable/$name.cs")
 $start=$s.IndexOf('public override void UpdateAccessory(Player player, bool hideVisual)')
 if($start-lt 0){throw "Missing $name accessory hook"}
 $open=$s.IndexOf('{',$start); $depth=0
 for($i=$open;$i-lt $s.Length;$i++){
  if($s[$i]-eq '{'){$depth++}elseif($s[$i]-eq '}'){$depth--;if($depth-eq 0){return $s.Substring($start,$i-$start+1)}}
 }
 throw "Unbalanced $name method"
}
$first=Extract 'Autoinjector'; $second=Extract 'AutoinjectorMK2'
$fixture=@"
using System;
using System.Collections.Generic;
namespace AutoinjectorCritFixture {
 public enum DamageClass { Generic, Melee, Ranged, Magic, Throwing, Summon }
 public class AlchemistNPCRebornPlayer {public bool AutoinjectorMK2;}
 public class Player {
  public float[] Crit=new float[6]; public float[] Damage=new float[6]; public bool pStone,longInvince;
  public readonly AlchemistNPCRebornPlayer State=new AlchemistNPCRebornPlayer();
  public readonly List<int> Buffs=new List<int>();
  public T GetModPlayer<T>() where T:class{return State as T;}
  public ref float GetCritChance(DamageClass d){return ref Crit[(int)d];}
  public ref float GetDamage(DamageClass d){return ref Damage[(int)d];}
  public void AddBuff(int id,int duration){if(duration!=2)throw new Exception("Changed buff duration");Buffs.Add(id);}
  // Pinned tML VanillaDamageClasses and DamageClass default inheritance: individual crit + Generic exactly once.
  public float TotalCrit(DamageClass d){return Crit[(int)d]+(d==DamageClass.Generic?0:Crit[0]);}
 }
 public class ModBuff {public int Type;}
 public class Mod {
  public int Calls,Bonus;
  public object Call(string method,Player p,int amount){if(method!="AddRogueCrit")throw new Exception("Unexpected call");Calls++;Bonus+=amount;return null;}
  public T Find<T>(string name) where T:class {if(name!="UniversalComb"&&name!="CalamityComb")throw new Exception("Unexpected buff");return new ModBuff{Type=name=="UniversalComb"?100:101} as T;}
 }
 public static class ModLoader {public static Mod Candidate;public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("Unexpected mod");mod=Candidate;return mod!=null;}}
 public class ModItem {public Mod Mod=new Mod();public virtual void UpdateAccessory(Player p,bool hideVisual){}}
 public class Tier1:ModItem {$first}
 public class Tier2:ModItem {$second}
 public static class Test {
  public static int Run(){int cases=0;
   foreach(int tier in new[]{1,2})foreach(bool hide in new[]{false,true})foreach(bool calamity in new[]{false,true})foreach(int baseline in new[]{4,17}){
    var p=new Player(); for(int i=0;i<6;i++)p.Crit[i]=i==0?baseline:i*2; p.Damage[0]=.2f;
    float[] before=new float[6];for(int i=0;i<6;i++)before[i]=p.TotalCrit((DamageClass)i);
    ModLoader.Candidate=calamity?new Mod():null;ModItem item=tier==1?(ModItem)new Tier1():new Tier2();item.UpdateAccessory(p,hide);
    int expected=tier==1?8:10;
    foreach(var d in new[]{DamageClass.Melee,DamageClass.Ranged,DamageClass.Magic,DamageClass.Throwing})if(p.TotalCrit(d)-before[(int)d]!=expected)throw new Exception("Incorrect inherited total crit");
    if(p.Crit[0]!=baseline||p.TotalCrit(DamageClass.Summon)!=before[(int)DamageClass.Summon])throw new Exception("Generic or unrelated crit changed");
    if(Math.Abs(p.Damage[0]-(.2f+(tier==1?.1f:.15f)))>0.00001f||!p.pStone||!p.longInvince||p.State.AutoinjectorMK2!=(tier==2))throw new Exception("Changed original noncrit effects");
    if(p.Buffs.Count!=(calamity&&tier==2?2:1)||p.Buffs[0]!=100||(calamity&&tier==2&&p.Buffs[1]!=101))throw new Exception("Changed original buff grants");
    if(calamity&&(ModLoader.Candidate.Calls!=1||ModLoader.Candidate.Bonus!=expected))throw new Exception("Changed optional Rogue call");
    cases++;
   }return cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[AutoinjectorCritFixture.Test]::Run()
Write-Output "Autoinjector crit parity: $count production-extracted cases passed (synthetic only)"
