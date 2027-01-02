$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/YoungBrewer.cs')
$flaskStart=$source.IndexOf('shop = new NPCShop(Type, Shop2)')
$flaskEnd=$source.IndexOf('shop.Register();',$flaskStart)
if($flaskStart -lt 0 -or $flaskEnd -lt $flaskStart){throw 'Missing Flasks shop'}
$flasks=$source.Substring($flaskStart,$flaskEnd-$flaskStart)
$row='.AddModItemToShop<RainbowFlask>(1000000, CanBuyRainbowFlask)'
if(([regex]::Matches($source,[regex]::Escape($row))).Count -ne 1 -or !$flasks.Contains($row)){throw 'Missing, duplicated, mispriced or misplaced Rainbow Flask offer'}
$helper=[regex]::Match($source,'(?s)private static bool CanBuyRainbowFlask\(\)\s*\{.*?\r?\n        \}')
if(!$helper.Success){throw 'Missing live predicate'}
$fixture=@"
using System;
using System.Linq;
namespace RainbowFlaskFixture {
 public static class NetmodeID{public const int SinglePlayer=0;}
 public class Item{public int type,stack;public bool IsAir=>type==0||stack<=0;}
 public class Player{public bool active;public Item[] inventory;public Item[] armor;}
 public static class Main{public static int netMode,myPlayer;public static Player[] player;public static Player LocalPlayer=>player[myPlayer];}
 namespace Items.Weapons{public class WatcherAmulet{}}
 namespace Items.Equippable{public class Autoinjector{} }
 public static class ModContent{public static int ItemType<T>(){if(typeof(T)==typeof(Items.Weapons.WatcherAmulet))return 1;if(typeof(T)==typeof(Items.Equippable.Autoinjector))return 2;throw new Exception("Unexpected type");}}
 public static class Actual{
 $($helper.Value)
 public static bool Available()=>CanBuyRainbowFlask();
 }
 public static class Test{
 static int n;
 static void Check(bool expected){if(Actual.Available()!=expected)throw new Exception("Unexpected availability at scenario "+n);n++;}
 public static string Run(){
 var a=new Player{active=true,inventory=new Item[3],armor=new[]{new Item{type=1,stack=1}}};
 var b=new Player{active=true,inventory=new[]{new Item{type=2,stack=1}}};
 Main.player=new[]{a,b};Main.myPlayer=0;Main.netMode=0;
 Check(false); a.inventory[0]=new Item{type=1,stack=0};Check(false);a.inventory[0].stack=1;Check(true);
 a.inventory[1]=new Item{type=2,stack=2};Check(true);a.inventory[0]=null;Check(true);
 a.inventory[1].type=3;Check(false);a.inventory[1].type=0;Check(false);
 a.inventory[1]=new Item{type=2,stack=-1};Check(false);a.inventory[1].stack=1;
 a.active=false;Check(false);a.active=true;Check(true);
 Main.netMode=1;Check(false);Main.netMode=2;Check(false);Main.netMode=0;
 Main.myPlayer=1;Check(true);Main.myPlayer=-1;Check(false);Main.myPlayer=2;Check(false);
 Main.myPlayer=0;a.inventory=null;Check(false);Main.player[0]=null;Check(false);
 Main.player=null;Check(false);
 return n+" predicate scenarios, one exact registered row";
 }
 }
}
"@
Add-Type -TypeDefinition $fixture
Write-Output ("RAINBOW_FLASK_SHOP_PASS "+[RainbowFlaskFixture.Test]::Run())
