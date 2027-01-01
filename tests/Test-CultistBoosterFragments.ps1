# Production-derived Cultist Booster loot block contract; no engine, network or save.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/ModGlobalNPC.cs')
$gate=$s.IndexOf('if (modPlayer.CultistBooster == 1)')
$start=$s.LastIndexOf('for (int k = 0; k < 255; k++)',$gate)
if($gate -lt 0 -or $start -lt 0){throw 'Missing exact Cultist loop'}
$open=$s.IndexOf('{',$start)
$depth=1;$end=$open+1
while($depth -gt 0 -and $end -lt $s.Length){if($s[$end] -eq '{'){$depth++}elseif($s[$end] -eq '}'){$depth--};$end++}
if($depth -ne 0){throw 'Unbalanced actual Cultist loop'}
$block=$s.Substring($start,$end-$start)
if([regex]::Matches($block,'Item\.NewItem\(').Count -ne 4){throw 'Expected four original drop routes'}
if([regex]::Matches($block,'Main\.rand\.NextBool\(5\)').Count -ne 4){throw 'Original chance altered'}
$fixture=@"
using System;
using System.Collections.Generic;
namespace CultistFragmentFixture {
 public class AlchemistNPCRebornPlayer {public int CultistBooster;}
 public class Player {public bool active;public AlchemistNPCRebornPlayer Counter=new AlchemistNPCRebornPlayer();public T GetModPlayer<T>() where T:class=>Counter as T;}
 public struct Position {public float X,Y;}
 public class Source {}
 public class NPC {public int type,width=42,height=56;public Position position=new Position{X=6123.5f,Y=2456.5f};public Source GetSource_FromAI()=>new Source();}
 public class Rng {public int Calls;public Queue<bool> Results=new Queue<bool>();public bool NextBool(int n){if(n!=5)throw new Exception("wrong chance");Calls++;return Results.Dequeue();}}
 public static class Main {public static readonly Player[] player=new Player[256];public static Rng rand;}
 public static class NPCID {
  public const int StardustWormHead=402,StardustCellBig=405,StardustJellyfishBig=407,StardustSpiderBig=409,StardustSoldier=411,
   SolarCrawltipedeHead=412,SolarDrakomire=415,SolarDrakomireRider=416,SolarSroller=417,SolarCorite=418,SolarSolenian=419,
   NebulaBrain=420,NebulaHeadcrab=421,NebulaBeast=423,NebulaSoldier=424,VortexRifleman=425,VortexHornetQueen=426,VortexHornet=427,VortexSoldier=429;
 }
 public static class ItemID {public const int FragmentVortex=3456,FragmentNebula=3457,FragmentSolar=3458,FragmentStardust=3459;}
 public class Drop { public int X,Y,Width,Height,Type,Stack; public Source Source; }
 public static class Item {
  public static readonly List<Drop> Drops=new List<Drop>();
  // Matches the installed tML all-integer overload; omitted Stack would otherwise default to one.
  public static int NewItem(Source source,int X,int Y,int Width,int Height,int Type,int Stack=1){Drops.Add(new Drop{X=X,Y=Y,Width=Width,Height=Height,Type=Type,Stack=Stack,Source=source});return 0;}
 }
 public static class Actual {public static void Run(NPC npc,Player player) {var source=npc.GetSource_FromAI();$block}}
 public static class Test {
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  static void Reset(params bool[] rolls){for(int i=0;i<Main.player.Length;i++)Main.player[i]=new Player();Main.rand=new Rng{Results=new Queue<bool>(rolls)};Item.Drops.Clear();}
  static void Enable(int index,bool active=true,int booster=1){Main.player[index].active=active;Main.player[index].Counter.CultistBooster=booster;}
  static void AssertDrop(Drop d,NPC n,int reward){Check(d.Type==reward&&d.Stack==1,"exact fragment and stack");Check(d.X==(int)n.position.X&&d.Y==(int)n.position.Y&&d.Width==n.width&&d.Height==n.height,"exact NPC position and bounds");Check(d.Source!=null,"NPC source retained");}
  public static int Run(){
   int[][] groups={new[]{402,405,407,409,411},new[]{412,415,416,417,418,419},new[]{420,421,423,424},new[]{425,426,427,429}};
   int[] rewards={3459,3458,3457,3456};
   for(int g=0;g<groups.Length;g++)foreach(int id in groups[g]) {
    var npc=new NPC{type=id};
    foreach(bool roll in new[]{false,true})foreach(int slot in new[]{0,17,254}){
     Reset(roll);Enable(slot);Actual.Run(npc,Main.player[0]);Check(Main.rand.Calls==1&&Main.rand.Results.Count==0,"one roll for one eligible active player");Check(Item.Drops.Count==(roll?1:0),"per-player 1/5 result");if(roll)AssertDrop(Item.Drops[0],npc,rewards[g]);
    }
    Reset(true,false,true);Enable(0);Enable(17);Enable(254);Enable(1,false);Enable(2,true,0);Enable(255);Actual.Run(npc,Main.player[0]);
    Check(Main.rand.Calls==3&&Main.rand.Results.Count==0,"only three active booster slots; no sentinel");Check(Item.Drops.Count==2,"two successful rolls");foreach(var d in Item.Drops)AssertDrop(d,npc,rewards[g]);
    Reset();Enable(0,true,0);Enable(17,false);Enable(255);Actual.Run(npc,Main.player[0]);Check(Main.rand.Calls==0&&Item.Drops.Count==0,"inactive/disabled/sentinel no roll");
   }
   foreach(int id in new[]{0,403,404,406,408,410,413,414,422,428,430,9999}){Reset();Enable(0);Enable(17);Actual.Run(new NPC{type=id},Main.player[0]);Check(Main.rand.Calls==0&&Item.Drops.Count==0,"unrelated NPC no roll");}
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[CultistFragmentFixture.Test]::Run()
Write-Output "CULTIST_FRAGMENT_DROP_PASS checks=$n NPCs=19 exact_original_groups and loop; synthetic native overload contract only"

