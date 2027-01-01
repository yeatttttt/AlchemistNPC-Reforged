# Original fixed Dungeon Guardian spawn request, synthetic actual-method fixture; no game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/Summoning/HorrifyingSkull.cs')
$signature='public override bool? UseItem(Player player)'
$start=$source.IndexOf($signature,[StringComparison]::Ordinal)
if($start -lt 0 -or $start -ne $source.LastIndexOf($signature,[StringComparison]::Ordinal)){throw 'Missing/duplicate UseItem'}
$open=$source.IndexOf('{',$start);$depth=1;$end=$open+1
while($depth -gt 0 -and $end -lt $source.Length){if($source[$end] -eq '{'){$depth++}elseif($source[$end] -eq '}'){$depth--};$end++}
if($depth -ne 0){throw 'Unbalanced UseItem'}
$method=$source.Substring($start,$end-$start)
if($source -notmatch 'Item\.consumable\s*=\s*true;' -or $source -notmatch 'Item\.useTime\s*=\s*30;'){throw 'Original item contract changed'}
$fixture=@"
using System;
namespace SkullPlacementFixture {
 public struct Vector2{public float X,Y;public Vector2(float x,float y){X=x;Y=y;}}
 public sealed class Item{}public abstract class ModItem{public Item Item=new Item();public virtual bool? UseItem(Player p)=>null;}
 public sealed class UseSource{public Player Player;public Item Item;}
 public sealed class Player{public int whoAmI;public Vector2 position;public UseSource GetSource_ItemUse(Item item)=>new UseSource{Player=this,Item=item};}
 public static class Main{public static int myPlayer,netMode,maxTilesX=8400,maxTilesY=2400,maxNPCs=200;}
 public static class NetmodeID{public const int SinglePlayer=0,MultiplayerClient=1,Server=2;}
 public static class NPCID{public const int DungeonGuardian=68;}
 public static class MessageID{public const int SpawnBossUseLicenseStartEvent=61;}
 public static class NPC{public static int FixedCalls,LegacyCalls,X,Y,Type,Slot,Owner;public static UseSource Source;public static int NewNPC(UseSource source,int x,int y,int type){FixedCalls++;Source=source;X=x;Y=y;Type=type;return Slot;}public static void SpawnOnPlayer(int owner,int type){LegacyCalls++;Owner=owner;Type=type;}}
 public static class NetMessage{public static int Calls,Message,Owner;public static float Type;public static void SendData(int msgType,int remoteClient=-1,int ignoreClient=-1,object text=null,int number=0,float number2=0){Calls++;Message=msgType;Owner=number;Type=number2;}}
 public sealed class Actual:ModItem{$method}
 public static class Test{
  static void Assert(bool a,string label){if(!a)throw new Exception(label);}
  static void Clear(){NPC.FixedCalls=NPC.LegacyCalls=NetMessage.Calls=0;NPC.Source=null;}
  public static string Run(){var m=new Actual();var p=new Player{whoAmI=7};Main.myPlayer=7;Main.netMode=0;int cases=0;
   foreach(var pos in new[]{new Vector2(1024.75f,1400.5f),new Vector2(0,350),new Vector2(134399.75f,38749.75f)})foreach(int slot in new[]{0,42,199,200,-1}){
    Clear();p.position=pos;NPC.Slot=slot;bool expected=slot>=0&&slot<200;Assert(m.UseItem(p)==expected,"Wrong valid/slot failure consumption result");Assert(NPC.FixedCalls==1&&NPC.LegacyCalls==0&&NetMessage.Calls==0,"SP must request one fixed native spawn only");Assert(NPC.X==(int)pos.X&&NPC.Y==(int)pos.Y-350&&NPC.Type==68&&NPC.Source!=null&&NPC.Source.Player==p&&NPC.Source.Item==m.Item,"Wrong original coordinates or typed source");cases++;
   }
   foreach(var pos in new[]{new Vector2(-0.1f,400),new Vector2(134400,400),new Vector2(100,349.99f),new Vector2(100,38750),new Vector2(float.NaN,1000),new Vector2(100,float.NaN),new Vector2(float.PositiveInfinity,1000),new Vector2(100,float.NegativeInfinity),new Vector2(float.MaxValue,float.MaxValue)}){
    Clear();p.position=pos;Assert(m.UseItem(p)==false,"Invalid world position must decline use");Assert(NPC.FixedCalls==0&&NPC.LegacyCalls==0&&NetMessage.Calls==0,"Invalid position must not spawn or message");cases++;
   }
   // Existing client/server/remote-user dispatch deliberately unchanged; mock only.
   foreach(int net in new[]{0,1,2})foreach(bool local in new[]{false,true}){if(net==0&&local)continue;Clear();Main.netMode=net;Main.myPlayer=local?7:255;p.position=new Vector2(float.NaN,float.NaN);Assert(m.UseItem(p)==true,"Existing non-SP/remote return changed");Assert(NPC.FixedCalls==0&&NPC.LegacyCalls==(net==2&&local?1:0)&&NetMessage.Calls==(net==1&&local?1:0),"Existing client/server/remote route changed");if(net==2&&local)Assert(NPC.Owner==7&&NPC.Type==68,"Wrong server spawn route");if(net==1&&local)Assert(NetMessage.Message==61&&NetMessage.Owner==7&&NetMessage.Type==68,"Wrong client message");cases++;}
   return "cases="+cases;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ('HORRIFYING_SKULL_PLACEMENT_PASS '+[SkullPlacementFixture.Test]::Run()+'; actual extracted hook, synthetic SP/MP-mode routing only')
