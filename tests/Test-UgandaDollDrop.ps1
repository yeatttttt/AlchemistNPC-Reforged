# Production-extracted Uganda Doll drop contract; no game, saves or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$s=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/ModGlobalNPC.cs')
$armor=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/Armor/PinkGuyHead.cs')
$player=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornPlayer.cs')
if($armor -notmatch 'modPlayer\.PGSWear\s*=\s*true;' -or $player -notmatch 'PGSWear\s*=\s*false;'){throw 'Expected existing armor set state lifecycle'}
$a=$s.IndexOf('private static void DropUgandaDollsForPinkGuyPlayers')
$b=$s.IndexOf('public override void OnKill(NPC npc)',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing production drop helper'}
$helper=$s.Substring($a,$b-$a)
$onKill=$s.Substring($b,$s.IndexOf('public override void ModifyNPCLoot',$b)-$b)
if([regex]::Matches($onKill,'DropUgandaDollsForPinkGuyPlayers\(npc, source\);').Count -ne 1){throw 'Drop helper must be called exactly once from OnKill'}
$fixture=@"
using System;
using System.Collections.Generic;
namespace UgandaDollFixture {
 public static class NPCID { public const int MoonLordCore=398, Other=1; }
 public static class NetmodeID { public const int SinglePlayer=0, MultiplayerClient=1, Server=2; }
 public class Position { public float X=21.5f,Y=42.5f; }
 public interface IEntitySource {}
 public class Source:IEntitySource {}
 public class NPC { public int type,width=40,height=60; public Position position=new Position(); }
 public class AlchemistNPCRebornPlayer { public bool PGSWear; }
 public class Player {
   public bool active;
   public AlchemistNPCRebornPlayer ModPlayer=new AlchemistNPCRebornPlayer();
   public T GetModPlayer<T>() where T:class => ModPlayer as T;
 }
 public static class Main {
   public const int maxPlayers=255;
   public static Player[] player=new Player[maxPlayers];
   public static int netMode;
 }
 public static class Item {
   public static int Count;
   public static bool Valid;
   public static IEntitySource Expected;
   public static int NewItem(IEntitySource source,int x,int y,int width,int height,int type,int stack) {
     Valid &= source==Expected && x==21 && y==42 && width==40 && height==60 && type==500 && stack==1;
     Count++;
     return 0;
   }
 }
 namespace Items.Summoning { public class KnucklesUgandaDoll {} }
 public static class Actual {
   static int ItemType<T>()=>typeof(T)==typeof(Items.Summoning.KnucklesUgandaDoll)?500:-1;
   $helper
   public static void Run(NPC npc,IEntitySource source)=>DropUgandaDollsForPinkGuyPlayers(npc,source);
 }
 public static class Test {
   static int checks;
   static void Expect(int npcType,int mode, int drops,string label) {
     Main.netMode=mode; var source=new Source(); Item.Expected=source;Item.Count=0;Item.Valid=true;
     Actual.Run(new NPC{type=npcType},source);
     if(Item.Count!=drops || !Item.Valid)throw new Exception(label+" drops="+Item.Count);
     checks++;
   }
   static Player P(bool active,bool wearing)=>new Player{active=active,ModPlayer=new AlchemistNPCRebornPlayer{PGSWear=wearing}};
   public static int Run() {
     Array.Clear(Main.player,0,Main.player.Length);
     Expect(NPCID.MoonLordCore,NetmodeID.SinglePlayer,0,"no active player");
     Main.player[0]=P(true,false);
     Expect(NPCID.MoonLordCore,NetmodeID.SinglePlayer,0,"no set");
     Main.player[0]=P(true,true);
     Expect(NPCID.MoonLordCore,NetmodeID.SinglePlayer,1,"full set");
     Expect(NPCID.Other,NetmodeID.SinglePlayer,0,"non-Moon Lord");
     Expect(NPCID.MoonLordCore,NetmodeID.MultiplayerClient,0,"client no duplicate");
     Main.player[1]=P(false,true); Main.player[2]=P(true,false); Main.player[254]=P(true,true);
     Expect(NPCID.MoonLordCore,NetmodeID.Server,2,"per active wearer, last slot included");
     Main.player[0].ModPlayer.PGSWear=false;
     Expect(NPCID.MoonLordCore,NetmodeID.Server,1,"removed set");
     Main.player[254].active=false;
     Expect(NPCID.MoonLordCore,NetmodeID.Server,0,"inactive wearer excluded");
     return checks;
   }
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[UgandaDollFixture.Test]::Run()
Write-Output "UGANDA_DOLL_DROP_PASS scenarios=$n production-extracted helper; mocked authority modes; no game"
