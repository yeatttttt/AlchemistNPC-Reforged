# Original Alchemist shop reward (VVV101 96065b4 NPCs/Alchemist.cs:706-729).
# One local SP inventory entitlement, no actual player, save, game, or network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$src=Get-Content -Raw -LiteralPath (Join-Path $root 'NPCs/Alchemist.cs')
$start=$src.IndexOf('var shop = new NPCShop(Type, BaseShop)')
$end=$src.IndexOf('shop.Register();',[Math]::Max(0,$start))
if($start -lt 0 -or $end -le $start){throw 'BaseShop not found'}
$base=$src.Substring($start,$end-$start) -replace '(?s)/\*.*?\*/','' -replace '(?m)//.*$',''
$entry=[regex]::Matches($src,'\.AddModItemToShop<Items\.Materials\.EmagledFragmentation>\([^\r\n]+\)')
if($entry.Count -ne 1 -or !$base.Contains($entry[0].Value)){throw 'One EmagledFragmentation offer in BaseShop only'}
$tail=[regex]::Match($base,'(?s)\.Add\(new Item\(678\).*?Condition\.ForTheWorthyWorld\)\s*\.AddModItemToShop<Items\.Materials\.EmagledFragmentation>\([^\r\n]+\);\s*$').Value
if(!$tail){throw 'Existing shop order must remain, new row appended'}
$allEntries=[regex]::Matches($base,'\.Add(?:ModItemToShop)?(?:<[^>]+>)?\(').Count
if($allEntries -gt 39){throw 'Native 40-slot chest must leave a final empty slot'}
$helper=Get-Content -Raw -LiteralPath (Join-Path $root 'ExternalHelpers/AlchemistHelper.cs')
if($helper -notmatch 'AddModItemToShop<T>\(this NPCShop shop, int price, Func<bool> predicate\).*?where T : ModItem' -or $helper -notmatch 'shop\.Add\(new Item\(ModContent\.ItemType<T>\(\)\) \{ shopCustomPrice = price \}, new Condition\("", predicate\)\);'){throw 'Production registration must retain the live predicate and exact item price'}
$method=[regex]::Match($src,'(?s)private static bool CanBuyEmagledFragmentation\(\)\s*\{.*?\r?\n        \}').Value
if(!$method){throw 'Missing live predicate implementation'}
$offer=$entry[0].Value
$fixture=@"
using System;
using System.Collections.Generic;
namespace EmagledShopFixture {
 public static class NetmodeID { public const int SinglePlayer=0; }
 public static class Main {public static int netMode,myPlayer;public static bool gameMenu;public static Player[] player;}
 public class Player {public bool active;public Item[] inventory;public Item[] armor;}
 public class Item { public int type,stack; public Item(int t,int s){type=t;stack=s;} }
 public static class Items { public static class Equippable {public class OtherworldlyAmulet{} public class Autoinjector{}} public static class Materials {public class EmagledFragmentation{}} }
 public static class ModContent {public static int ItemType<T>(){if(typeof(T)==typeof(Items.Equippable.OtherworldlyAmulet))return 1;if(typeof(T)==typeof(Items.Equippable.Autoinjector))return 2;if(typeof(T)==typeof(Items.Materials.EmagledFragmentation))return 3;throw new Exception("Unexpected item identity");}}
 public class Shop {
  public readonly List<(int type,int price,Func<bool> gate)> Entries=new List<(int,int,Func<bool>)>();
  public Shop AddModItemToShop<T>(int price,Func<bool> predicate){Entries.Add((ModContent.ItemType<T>(),price,predicate));return this;}
 }
 public static class Test {
  $method
  public static int Run(){
   int checks=0;
   Main.gameMenu=true;Main.player=null;Main.myPlayer=0;
   var shop=new Shop() $offer;
   if(shop.Entries.Count!=1 || shop.Entries[0].type!=3 || shop.Entries[0].price!=100000)throw new Exception("Wrong legacy item or base price");checks++;
   var live=shop.Entries[0].gate;
   Action<bool> verify=(expected)=>{if(live()!=expected)throw new Exception("Incorrect safe live inventory entitlement");checks++;};
   verify(false);
   foreach(int local in new[]{0,1}) foreach(int mode in new[]{0,1,2}) foreach(bool menu in new[]{false,true}) foreach(bool active in new[]{false,true}) foreach(int amuletStack in new[]{-1,0,1,3}) foreach(int injectorStack in new[]{-1,0,1,3}) {
    Main.myPlayer=local;Main.netMode=mode;Main.gameMenu=menu;
    var holder=new Player{active=active,inventory=new Item[]{null,new Item(99,2),new Item(1,amuletStack),new Item(2,injectorStack)},armor=new Item[]{new Item(1,1),new Item(2,1)}};
    var other=new Player{active=true,inventory=new Item[]{new Item(1,1),new Item(2,1)}};
    Main.player=local==0?new[]{holder,other}:new[]{other,holder};
    verify(mode==0&&!menu&&active&&(amuletStack>0||injectorStack>0));
   }
   Main.gameMenu=false;Main.netMode=0;Main.myPlayer=0;
   Main.player=null;verify(false);
   Main.player=new Player[0];verify(false);
   Main.player=new Player[]{null};verify(false);
   Main.player=new Player[]{new Player{active=true,inventory=null}};verify(false);
   Main.player=new Player[]{new Player{active=true,inventory=new Item[0]}};verify(false);
   Main.player=new Player[]{new Player{active=true,inventory=new Item[]{null,new Item(1,1)}}};Main.myPlayer=-1;verify(false);Main.myPlayer=1;verify(false);Main.myPlayer=0;verify(true);
   Main.player[0].inventory=new Item[]{new Item(2,1),new Item(1,1)};verify(true);Main.player[0].inventory[0].stack=0;verify(true);Main.player[0].inventory[1].stack=0;verify(false);
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[EmagledShopFixture.Test]::Run()
Write-Output "PASS $count production-extracted local SP EmagledFragmentation shop checks; 1 unique native row, original 100000 price, $allEntries maximum registered base entries; synthetic only."
