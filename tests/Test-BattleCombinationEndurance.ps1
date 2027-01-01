# Original 96065b4863d06890ba0a6314688b7ae5de203125:
# Buffs/BattleComb.cs sets DR10; AlchemistNPCPlayer.cs:1568 applies +0.10 endurance once.
# Execute both current production methods in the same simulated buff/equipment tick.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$buff=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/BattleComb.cs')
$player=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornPlayer.cs')
$m=[regex]::Match($buff,'(?s)public override void Update\(Player player, ref int buffIndex\).*?\r?\n        }')
$e=[regex]::Match($player,'(?s)public override void UpdateEquips\(\).*?\r?\n        }')
if(!$m.Success -or !$e.Success){throw 'Missing production methods'}
$update=$m.Value.Replace('public override void','public void')
$equips=$e.Value.Replace('public override void','public void')
$fixture=@"
using System;
using System.Linq;
namespace BattleCombinationFixture {
 public class DamageClass {public const int Generic=0,Melee=1,Ranged=2,Magic=3,Throwing=4,Summon=5;}
 public class ModBuff {public int Type;}
 public class Buffs {public class CalamityComb {}}
 public static class ModContent{public static int BuffType<T>()=>500;}
 public class Mod {
  public bool TryFind<T>(string name,out T buff) where T:class {buff=null;return false;}
  public void Call(string method,Player owner,int amount){throw new Exception("Unavailable optional buff should not call");}
 }
 public static class ModLoader {
  public static Mod Calamity;
  public static bool TryGetMod(string name,out Mod mod){if(name!="CalamityMod")throw new Exception("unexpected optional lookup");mod=Calamity;return mod!=null;}
 }
 public class Metrics{public bool HasHeartLantern,HasCampfire;}
 public static class Main{public static Metrics SceneMetrics=new Metrics();}
 public class Player {
  public float endurance=0.25f,moveSpeed=1f,pickSpeed=1f,manaCost=1f;
  public int statDefense=12,lifeRegen=3,statLifeMax=200,statLifeMax2=200,maxMinions=1,statManaMax2=20,manaRegenBonus;
  public bool lifeForce,ammoBox;public bool[] buffImmune=new bool[600];
  public float[] damage={1f,1f,1f,1f,1f,1f},crit=new float[6],pen=new float[6];
  public AlchemistNPCRebornPlayer ModPlayer;
  public Player(){ModPlayer=new AlchemistNPCRebornPlayer{Player=this};}
  public T GetModPlayer<T>() where T:class=>ModPlayer as T;
  public bool HasBuff(int type)=>false;
  public ref float GetDamage(int type)=>ref damage[type];
  public ref float GetCritChance(int type)=>ref crit[type];
  public ref float GetArmorPenetration(int type)=>ref pen[type];
 }
 public class AlchemistNPCRebornPlayer {
  public Player Player;
  public bool AllDamage10,AllCrit10,Defense8,DR10,Regeneration,Lifeforce,MS,Bewitched,Sharpen,Clairvoyance,AmmoBox,SugarRush,Lamps;
  $equips
 }
 public class BattleComb { $update }
 public static class Tests {
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static bool Near(float a,float b)=>Math.Abs(a-b)<0.0001f;
  public static int Run(){
   ModLoader.Calamity=null;int index=3;var p=new Player();var buff=new BattleComb();
   buff.Update(p,ref index);
   Check(p.ModPlayer.DR10&&Near(p.endurance,0.25f),"Battle buff sets DR10 without duplicate direct endurance");
   Check(p.ModPlayer.AllDamage10&&p.ModPlayer.AllCrit10&&p.ModPlayer.Defense8&&p.ModPlayer.Regeneration&&p.ModPlayer.Lifeforce,"all original benefit flags preserved");
   Check(index==3&&p.buffImmune.Select((v,i)=>(v,i)).Where(x=>x.v).Select(x=>x.i).SequenceEqual(new[]{2,5,113,114,115,117}),"exact original immunity flags; unchanged buff index");
   p.ModPlayer.UpdateEquips();
   Check(Near(p.endurance,0.35f),"single Battle combination resistance exactly +0.10");
   Check(p.statDefense==20&&p.lifeRegen==7&&p.lifeForce&&p.statLifeMax2==240,"native no-optional other stats retained");
   Check(Near(p.damage[0],1.1f)&&p.crit.Skip(1).Take(4).All(v=>v==10)&&p.crit[5]==0,"other damage/critical bonuses retained");
   p=new Player();p.ModPlayer.DR10=true;buff.Update(p,ref index);p.ModPlayer.UpdateEquips();
   Check(Near(p.endurance,0.35f),"preexisting shared DR10 flag does not double-apply");
   p=new Player();p.ModPlayer.UpdateEquips();Check(Near(p.endurance,0.25f),"no potion no added resistance");
   p=new Player();ModLoader.Calamity=new Mod();buff.Update(p,ref index);p.ModPlayer.UpdateEquips();
   Check(Near(p.endurance,0.35f),"same single +0.10 under mocked optional-presence branch");
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[BattleCombinationFixture.Tests]::Run()
Write-Output "BATTLE_ORIGINAL_ENDURANCE_PASS groups=$n production-extracted BattleComb.Update and UpdateEquips; mocked tick, no real game"