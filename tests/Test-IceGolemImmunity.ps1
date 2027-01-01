# Production-extracted Ice Golem immunity and mode/booster gates. No game, saves or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$buff=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/AntiBuff.cs')
$player=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornPlayer.cs')
$item=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/Boosters/IceGolemBooster.cs')
$start=$buff.IndexOf('public override void Update(Player player, ref int buffIndex)')
$end=$buff.IndexOf('if (modPlayer.PigronBooster == 1)',$start)
$a=$buff.IndexOf('if (modPlayer.IceGolemBooster == 1)',$start)
if($start -lt 0 -or $a -lt 0 -or $end -le $a){throw 'Missing production immunity block'}
$branch=$buff.Substring($a,$end-$a)
$ids=@([regex]::Matches($branch,'player\.buffImmune\[BuffID\.([A-Za-z0-9]+)\] = true;')|ForEach-Object {$_.Groups[1].Value})
if($ids.Count -ne 3 -or ($ids|Sort-Object -Unique).Count -ne 3 -or (($ids|Sort-Object) -join ',') -cne 'Chilled,Frostburn,Frozen'){throw 'Expected exactly three distinct promised named immunities'}
if([regex]::Matches($branch,'player\.buffImmune\[').Count -ne 3){throw 'Unexpected immunity assignment'}
if($buff -notmatch 'Provides immunity to Chilled, Frozen and Frostburn debuffs'){throw 'Original tooltip changed'}
$a=$player.IndexOf('if (AlchemistNPCRebornWorld.foundAntiBuffMode)')
$end=$player.IndexOf('if (Shield < 0)',$a)
if($a -lt 0 -or $end -le $a){throw 'Missing original mode gate'}
$mode=$player.Substring($a,$end-$a)
$a=$item.IndexOf('public override bool? UseItem(Player player)')
if($a -lt 0){throw 'Missing booster toggle'}
# This method is last in the class; capture its complete block without class/namespace closers.
$toggle=$item.Substring($a)
$match=[regex]::Match($toggle,'(?s)^.*?return base\.UseItem\(player\);\s*}')
if(-not $match.Success){throw 'Missing original toggle end'}
$toggle=$match.Value
$fixture=@"
using System;
using System.Linq;
namespace IceGolemFixture {
 public static class BuffID {public const int Chilled=46,Frozen=47,Frostburn=44,Unrelated=5,Frostburn2=324;}
 public class Player {
  public readonly bool[] buffImmune=new bool[512];
  public readonly AlchemistNPCRebornPlayer ModPlayer=new AlchemistNPCRebornPlayer();
  public int buffCalls=0,buffType,buffTime;
  public T GetModPlayer<T>() where T:class => ModPlayer as T;
  public void AddBuff(int id,int duration){buffCalls++;buffType=id;buffTime=duration;}
 }
 public class AlchemistNPCRebornPlayer {public int IceGolemBooster;}
 public static class AlchemistNPCRebornWorld {public static bool foundAntiBuffMode;}
 namespace Buffs { public class AntiBuff{} }
 public static class ModContent {public static int BuffType<T>()=>500;}
 public class ModItem {public virtual bool? UseItem(Player p)=>null;}
 public class ActualBooster:ModItem {
  $toggle
 }
 public class Actual {
  public Player Player;
  public void ResetModeGate() {
   $mode
  }
  public void UpdateBranch(Player player){
   var modPlayer=player.GetModPlayer<AlchemistNPCRebornPlayer>();
   $branch
  }
 }
 public static class Test {
  static int checks;
  static void Check(bool success,string msg){if(!success)throw new Exception(msg);checks++;}
  static void RunBranch(Actual a,Player p,bool mode,int booster,bool unrelated) {
   Array.Clear(p.buffImmune,0,p.buffImmune.Length);p.buffImmune[BuffID.Unrelated]=unrelated;
   p.ModPlayer.IceGolemBooster=booster;AlchemistNPCRebornWorld.foundAntiBuffMode=mode;
   p.buffCalls=0;p.buffType=0;p.buffTime=0;
   // Mode controls actual reapplication; no claim about how the game expires a previous buff.
   a.ResetModeGate();
   Check(p.buffCalls==(mode?1:0),"mode must control reapplication");
   if(mode){Check(p.buffType==500&&p.buffTime==2,"original buff/duration");a.UpdateBranch(p);}
   bool expected=mode&&booster==1;
   foreach(int id in new[]{BuffID.Chilled,BuffID.Frozen,BuffID.Frostburn})Check(p.buffImmune[id]==expected,"exact immunity");
   Check(p.buffImmune[BuffID.Unrelated]==unrelated,"unrelated existing immunity unchanged");
   Check(!p.buffImmune[BuffID.Frostburn2],"no additional immunity");
   Check(p.buffImmune.Count(x=>x)==(expected?3:0)+(unrelated?1:0),"no unexpected flags");
  }
  public static int Run(){
   var p=new Player();var a=new Actual{Player=p};var item=new ActualBooster();
   foreach(bool mode in new[]{false,true})foreach(int booster in new[]{0,1})foreach(bool unrelated in new[]{false,true})RunBranch(a,p,mode,booster,unrelated);
   p.ModPlayer.IceGolemBooster=0;
   foreach(int next in new[]{1,0,1,0}){
    Check(item.UseItem(p)==true&&p.ModPlayer.IceGolemBooster==next,"original repeated item toggle");
    RunBranch(a,p,true,next,true);
   }
   RunBranch(a,p,false,1,true);
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[IceGolemFixture.Test]::Run()
Write-Output "ICE_GOLEM_IMMUNITY_PASS checks=$n unique_named_ids=3 actual_mode_gate_and_booster_toggle synthetic_only"
