# Production-extracted native shop entry contract; no engine startup, saves or network.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Operator.cs')
$a=$s.IndexOf('private static bool TryGetKingSlimeBagPrice')
$b=$s.IndexOf('public override void AddShops()',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing exact native entry helper'}
$helpers=$s.Substring($a,$b-$a)
$a=$s.IndexOf('shop = new NPCShop(Type, VanillaBagsShop)')
$b=$s.IndexOf('shop.Register();',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing native vanilla bags shop registration'}
$shop=$s.Substring($a,$b-$a)
if([regex]::Matches($shop,'\.Add\(CreateKingSlimeBagOffer\(\)\)').Count -ne 1 -or $shop -match 'ItemID\.KingSlimeBossBag'){throw 'Expected exactly one King Slime sale entry and no legacy gold-only duplicate'}
if($shop -notmatch 'InformatingNote>\(\)\)\s*\{\s*shopCustomPrice\s*=\s*30000\s*\},\s*new Condition\("",\s*\(\)\s*=>\s*!NPC\.downedBoss3\)'){throw 'Existing pre-Skeletron information note changed'}
$fixture=@"
using System;
using System.Collections.Generic;
namespace KingSlimeBagPriceFixture {
 public class NPC {public static bool downedBoss3;}
 public static class Main {public static bool expertMode;}
 public static class ItemID {public const int KingSlimeBossBag=3318;}
 public class Item {
  public int type,shopSpecialCurrency=-1; public int? shopCustomPrice;
  public Item(int t){type=t;}
  public Item Clone()=>new Item(type){shopSpecialCurrency=shopSpecialCurrency,shopCustomPrice=shopCustomPrice};
  public void TurnToAir(){type=0;shopCustomPrice=null;shopSpecialCurrency=-1;}
 }
 public class Condition { public Func<bool> Predicate; public Condition(string _,Func<bool> p){Predicate=p;} }
 public class NPCShop {
  public class Entry {
   public Item Item; public Condition Condition;
   public Action<Item,NPC> Callback;
   public Entry(Item i,Condition g){Item=i;Condition=g;}
   public Entry AddShopOpenedCallback(Action<Item,NPC> cb){Callback=cb;return this;}
   public Item Open(){if(!Condition.Predicate())return null;var clone=Item.Clone();Callback(clone,new NPC());return clone;}
  }
 }
 public class ModConfiguration {public bool CoinsDrop;}
 public static class AlchemistNPCRebornAgain {public static ModConfiguration modConfiguration;public static int ReversivityCoinTier1ID=17;}
 public class ReversivityCoinTier1Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public static class Actual {
  $helpers
  public static NPCShop.Entry Create()=>CreateKingSlimeBagOffer();
 }
 public static class Test {
  static int checks;
  static void Assert(bool ok,string label){if(!ok)throw new Exception(label);checks++;}
  static void Config(bool? setting)=>AlchemistNPCRebornAgain.modConfiguration=setting.HasValue?new ModConfiguration{CoinsDrop=setting.Value}:null;
  static void ItemPrice(Item item,int expectedPrice,int expectedCurrency,string label){
   Assert(item!=null&&item.type==ItemID.KingSlimeBossBag&&item.shopCustomPrice==expectedPrice&&item.shopSpecialCurrency==expectedCurrency,label);
  }
  public static int Run(){
   var currencies=Terraria.GameContent.UI.CustomCurrencyManager.Currencies;
   currencies[17]=new ReversivityCoinTier1Data();
   var entry=Actual.Create();
   foreach(bool? setting in new bool?[]{null,false,true})foreach(bool expert in new[]{false,true})foreach(bool skeletron in new[]{false,true}){
    Config(setting);Main.expertMode=expert;NPC.downedBoss3=skeletron;
    var item=entry.Open();
    if(!setting.HasValue||!expert||!skeletron)Assert(item==null,"no offer before progression or invalid config");
    else if(setting.Value)ItemPrice(item,5,17,"five tier-one coins");
    else ItemPrice(item,250000,-1,"twenty-five gold");
   }
   Main.expertMode=true;NPC.downedBoss3=true;
   // Same registration reopens under live configuration; no mutation of the template/previous clones.
   Config(true);var first=entry.Open();ItemPrice(first,5,17,"initial currency offer");
   Config(false);var second=entry.Open();ItemPrice(second,250000,-1,"cash fallback on reopen");ItemPrice(first,5,17,"previous cloned item unchanged");
   Config(true);ItemPrice(entry.Open(),5,17,"currency again");ItemPrice(entry.Item,250000,-1,"template remains unchanged");
   currencies.Remove(17);Assert(entry.Open()==null,"missing currency must not fall back to cash");
   currencies[17]=new Terraria.GameContent.UI.CustomCurrencySystem();Assert(entry.Open()==null,"wrong currency type must not fall back to cash");
   Config(false);ItemPrice(entry.Open(),250000,-1,"cash remains available without custom currency");
   Config(true);currencies[17]=new ReversivityCoinTier1Data();Assert(entry.Condition.Predicate(),"registered currency eligible");
   currencies.Clear();var stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"currency lost after condition: no sale");
   currencies[17]=new ReversivityCoinTier1Data();Assert(entry.Condition.Predicate(),"config eligible");Config(null);stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"config lost after condition: no sale");
   return checks;
  }
 }
}
namespace Terraria.GameContent.UI {
 public class CustomCurrencySystem{}
 public static class CustomCurrencyManager {
  public static Dictionary<int,CustomCurrencySystem> Currencies=new Dictionary<int,CustomCurrencySystem>();
  public static bool TryGetCurrencySystem(int id,out CustomCurrencySystem system)=>Currencies.TryGetValue(id,out system);
 }
}
"@
Add-Type -TypeDefinition $fixture -Language CSharp
$n=[KingSlimeBagPriceFixture.Test]::Run()
Write-Output "OPERATOR_KING_SLIME_PRICE_PASS checks=$n one_native_entry; mocked condition and cloned-item callback; no game"
