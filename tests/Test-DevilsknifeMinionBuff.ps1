# Original 96065b4863d06890ba0a6314688b7ae5de203125 Buffs/Devilsknife.cs:
# owning the actual minion sets the per-player flag and maintains buff lifetime.
# Execute current extracted buff and projectile AI methods together.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$buff=Get-Content -Raw -LiteralPath (Join-Path $root 'Buffs/Devilsknife.cs')
$projectile=Get-Content -Raw -LiteralPath (Join-Path $root 'Projectiles/Minions/Devilsknife.cs')
$m=[regex]::Match($buff,'(?s)public override void Update\(Player player, ref int buffIndex\).*?\r?\n\t\t}')
$a=[regex]::Match($projectile,'(?s)public override void AI\(\).*?\r?\n\t\t}')
if(!$m.Success -or !$a.Success){throw 'Missing production buff or AI method'}
$update=$m.Value.Replace('public override void','public void')
$ai=$a.Value.Replace('public override void','public void')
$fixture=@"
using System;
namespace DevilsknifeFixture {
 public class AlchemistNPCRebornPlayer {public bool devilsknife;}
 public class Player {
  public int[] ownedProjectileCounts=new int[600],buffTime=new int[10];
  public AlchemistNPCRebornPlayer ModPlayer=new AlchemistNPCRebornPlayer();
  public bool dead, hasBuff=true;public int direction=1,delCalls,delIndex=-1;
  public T GetModPlayer<T>() where T:class=>ModPlayer as T;
  public bool HasBuff(int id){if(id!=502)throw new Exception("wrong native buff identity");return hasBuff;}
  public void DelBuff(int index){delCalls++;delIndex=index;hasBuff=false;}
 }
 public class Projectile {
  public bool tileCollide=true;public int owner,timeLeft=1,spriteDirection;
 }
 public static class Main {public static Player[] player;}
 public static class ModContent {
  public static int ProjectileType<T>(){if(typeof(T)!=typeof(Projectiles.Minions.Devilsknife))throw new Exception("wrong minion identity");return 501;}
  public static int BuffType<T>(){if(typeof(T)!=typeof(Buffs.Devilsknife))throw new Exception("wrong buff identity");return 502;}
 }
 namespace Buffs { public class Devilsknife { $update } }
 namespace Projectiles.Minions { public class Devilsknife {public Projectile Projectile; $ai } }
 public static class Tests {
  static int checks;
  static void Check(bool success,string label){if(!success)throw new Exception(label);checks++;}
  public static int Run(){
   var p=new Player();var other=new Player();Main.player=new[]{p,other};
   var buff=new Buffs.Devilsknife();var minion=new Projectiles.Minions.Devilsknife{Projectile=new Projectile{owner=0}};
   int index=3;p.ownedProjectileCounts[501]=1;p.buffTime[index]=2;
   buff.Update(p,ref index);
   Check(p.ModPlayer.devilsknife&&p.hasBuff&&p.buffTime[index]==18000&&index==3&&p.delCalls==0,"owned Devilsknife preserves and refreshes existing buff");
   minion.AI();Check(minion.Projectile.timeLeft==2&&!minion.Projectile.tileCollide&&minion.Projectile.spriteDirection==-1,"alive owner buff retains native projectile refresh and movement behavior");
   p.ModPlayer.devilsknife=false;minion.Projectile.timeLeft=1;p.ownedProjectileCounts[501]=2;p.direction=-1;
   buff.Update(p,ref index);minion.AI();Check(p.ModPlayer.devilsknife&&minion.Projectile.timeLeft==2&&minion.Projectile.spriteDirection==1,"next reset tick with matching minions refreshes");
   int otherIndex=4;other.ownedProjectileCounts[500]=1;buff.Update(other,ref otherIndex);
   Check(!other.ModPlayer.devilsknife&&!other.hasBuff&&other.delCalls==1&&other.delIndex==4&&otherIndex==3&&p.ModPlayer.devilsknife,"another player or unrelated projectile cannot maintain buff");
   p.ModPlayer.devilsknife=false;p.ownedProjectileCounts[501]=0;p.buffTime[index]=7;buff.Update(p,ref index);
   Check(!p.ModPlayer.devilsknife&&!p.hasBuff&&p.delCalls==1&&p.delIndex==3&&index==2&&p.buffTime[3]==7,"no owned minion removes buff and adjusts index, no refresh");
   p=new Player();Main.player[0]=p;p.dead=true;p.ModPlayer.devilsknife=true;minion.Projectile.timeLeft=1;minion.AI();
   Check(!p.ModPlayer.devilsknife&&minion.Projectile.timeLeft==1,"dead owner never keeps minion alive through stale flag");
   p=new Player{hasBuff=false};Main.player[0]=p;p.ModPlayer.devilsknife=true;minion.Projectile.timeLeft=1;minion.AI();
   Check(!p.ModPlayer.devilsknife&&minion.Projectile.timeLeft==1,"removed buff never keeps minion alive through stale flag");
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[DevilsknifeFixture.Tests]::Run()
Write-Output "DEVILSKNIFE_MINION_BUFF_PASS groups=$n production-extracted buff and AI; mocked owner tick, no actual game"