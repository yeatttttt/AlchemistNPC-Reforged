# Production-extracted ModBags1 registration/price contract. Optional mod APIs are mocks only.
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../NPCs/Operator.cs')
$a=$s.IndexOf('private static bool TryGetLegacyBossBagPrice')
$b=$s.IndexOf('public override void AddShops()',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing exact shared entry and optional identity helpers'}
$helpers=$s.Substring($a,$b-$a)
$a=$s.IndexOf('shop = new NPCShop(Type, Bags1Shop)')
$b=$s.IndexOf('shop.Register();',$a)
if($a -lt 0 -or $b -le $a){throw 'Missing native ModBags1 registration'}
$shop=$s.Substring($a,$b-$a)
if([regex]::Matches($shop,'AddLegacyThoriumBag\(shop, ThoriumMod,').Count -ne 11){throw 'Expected exactly 11 shared legacy rows'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace LegacyThoriumBagFixture {
 public class NPC {public static bool downedBoss3,downedMoonlord;}
 public static class Main {public static bool expertMode,hardMode;}
 public class Item {
  public int type,shopSpecialCurrency=-1; public int? shopCustomPrice;
  public Item(int t){type=t;} public Item Clone()=>new Item(type){shopSpecialCurrency=shopSpecialCurrency,shopCustomPrice=shopCustomPrice};
  public void TurnToAir(){type=0;shopCustomPrice=null;shopSpecialCurrency=-1;}
 }
 public class Condition {public Func<bool> Predicate;public Condition(string _,Func<bool> p){Predicate=p;}}
 public class ModItem {public Mod Mod;public string Name;public int Type;}
 public class Mod {
  public string Name;
  public Dictionary<string,ModItem> Items=new Dictionary<string,ModItem>();
  public Dictionary<string,object> Bosses=new Dictionary<string,object>();
  public HashSet<string> ThrowBoss=new HashSet<string>();
  public bool ThrowFind;
  public int CallCount;
  public bool TryFind<T>(string name,out T item)where T:class {
   if(ThrowFind)throw new InvalidOperationException("find fault");
   item=Items.TryGetValue(name,out var found)?found as T:null;return item!=null;
  }
  public object Call(string api,string boss){
   CallCount++;
   if(api!="GetDownedBoss"||ThrowBoss.Contains(boss))throw new InvalidOperationException("API fault");
   return Bosses.TryGetValue(boss,out var value)?value:null;
  }
 }
 public static class ModLoader {
  public static Mod Loaded;public static bool ThrowLookup;
  public static bool TryGetMod(string name,out Mod mod){
   if(ThrowLookup)throw new InvalidOperationException("lookup fault");
   mod=Loaded;return mod!=null&&mod.Name==name;
  }
 }
 public class NPCShop {
  public readonly List<Entry> Entries=new List<Entry>();
  public readonly List<(string mod,string name,int price)> Unchanged=new List<(string,string,int)>();
  public NPCShop(int type,string name){}
  public NPCShop Add(Entry entry){Entries.Add(entry);return this;}
  public NPCShop AddModItemToShop(Mod mod,string name,int price,Func<bool> gate){Unchanged.Add((mod?.Name,name,price));return this;}
  public class Entry {
   public Item Item;public Condition Condition;public Action<Item,NPC> Callback;
   public Entry(Item i,Condition g){Item=i;Condition=g;}
   public Entry AddShopOpenedCallback(Action<Item,NPC> cb){Callback=cb;return this;}
   public Item Open(){if(!Condition.Predicate())return null;var clone=Item.Clone();Callback(clone,new NPC());return clone;}
  }
 }
 public class ModConfiguration {public bool CoinsDrop;}
 public static class AlchemistNPCRebornAgain {
  public static ModConfiguration modConfiguration;
  public static int ReversivityCoinTier1ID=17,ReversivityCoinTier2ID=23,ReversivityCoinTier3ID=41,ReversivityCoinTier4ID=52,ReversivityCoinTier5ID=65,ReversivityCoinTier6ID=79;
 }
 public class ReversivityCoinTier1Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier2Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier3Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier4Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier5Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public class ReversivityCoinTier6Data:Terraria.GameContent.UI.CustomCurrencySystem{}
 public static class Actual {
  public static int Type=100;public static string Bags1Shop="ModBags1";
  $helpers
  public static NPCShop Register(Mod Calamity,Mod ThoriumMod){NPCShop shop;$shop return shop;}
 }
 public static class Test {
  static int checks;
  static void Assert(bool ok,string label){if(!ok)throw new Exception(label);checks++;}
  static void Config(bool? setting)=>AlchemistNPCRebornAgain.modConfiguration=setting.HasValue?new ModConfiguration{CoinsDrop=setting.Value}:null;
  static void Price(Item item,int id,int expectedPrice,int expectedCurrency,string label){
   Assert(item!=null&&item.type==id&&item.shopCustomPrice==expectedPrice&&item.shopSpecialCurrency==expectedCurrency,label);
  }
  public static string Run(){
   var currencies=Terraria.GameContent.UI.CustomCurrencyManager.Currencies;
   var ids=new[]{0,17,23,41,52,65,79};
   var systems=new Terraria.GameContent.UI.CustomCurrencySystem[]{null,new ReversivityCoinTier1Data(),new ReversivityCoinTier2Data(),new ReversivityCoinTier3Data(),new ReversivityCoinTier4Data(),new ReversivityCoinTier5Data(),new ReversivityCoinTier6Data()};
   for(int tier=1;tier<=6;tier++)currencies[ids[tier]]=systems[tier];
   var expected=new (string name,int tier,int coins,int cash,string boss,bool hard,bool moon)[]{
    ("TheGrandThunderBirdTreasureBag",1,5,500000,"TheGrandThunderBird",false,false),
    ("QueenJellyfishTreasureBag",1,15,750000,"QueenJellyfish",false,false),
    ("ViscountTreasureBag",1,20,850000,"Viscount",false,false),
    ("GraniteEnergyStormTreasureBag",1,30,1000000,"GraniteEnergyStorm",false,false),
    ("BuriedChampionTreasureBag",1,30,1000000,"BuriedChampion",false,false),
    ("StarScouterTreasureBag",1,40,1250000,"StarScouter",false,false),
    ("BoreanStriderTreasureBag",2,5,1500000,"BoreanStrider",true,false),
    ("FallenBeholderTreasureBag",2,10,2000000,"FallenBeholder",true,false),
    ("LichTreasureBag",3,10,3000000,"Lich",true,false),
    ("ForgottenOneTreasureBag",4,10,3500000,"ForgottenOne",true,false),
    ("ThePrimordialsTreasureBag",4,50,5000000,"ThePrimordials",false,true)
   };
   var thorium=new Mod{Name="ThoriumMod"};
   int next=1000;foreach(var row in expected)thorium.Items[row.name]=new ModItem{Mod=thorium,Name=row.name,Type=next++};
   // Pinned Thorium 1.7.3.0 PE metadata proves these LegacyName aliases; the actual ModItem.Name is canonical.
   // DLL SHA256 D7DDCF482AAD49635B7D49B81C2B3CE92726260516087FC3A80E0C625C3DBCED.
   var aliases=new (string legacy,string canonical)[]{
    ("ThunderBirdBag","TheGrandThunderBirdTreasureBag"),("JellyFishBag","QueenJellyfishTreasureBag"),
    ("CountBag","ViscountTreasureBag"),("GraniteBag","GraniteEnergyStormTreasureBag"),
    ("HeroBag","BuriedChampionTreasureBag"),("ScouterBag","StarScouterTreasureBag"),
    ("BoreanBag","BoreanStriderTreasureBag"),("BeholderBag","FallenBeholderTreasureBag"),
    ("LichBag","LichTreasureBag"),("AbyssionBag","ForgottenOneTreasureBag"),
    ("RagBag","ThePrimordialsTreasureBag")
   };
   foreach(var alias in aliases)thorium.Items[alias.legacy]=thorium.Items[alias.canonical];
   ModLoader.Loaded=thorium;
   var shop=Actual.Register(null,thorium);
   Assert(shop.Entries.Count==11&&shop.Entries.Select(e=>e.Item.type).Distinct().Count()==11,"one exact native entry per shared identity");
   Assert(thorium.CallCount==0,"no optional boss API during registration");
   Assert(shop.Unchanged.Count(x=>x.mod=="ThoriumMod")==0,"no legacy duplicate");
   foreach(var row in expected){
    int id=thorium.Items[row.name].Type;
    var entry=shop.Entries.Single(e=>e.Item.type==id);
    foreach(bool? setting in new bool?[]{null,false,true})foreach(bool expert in new[]{false,true})foreach(bool skeletron in new[]{false,true})foreach(bool hard in new[]{false,true})foreach(bool moon in new[]{false,true})foreach(bool downed in new[]{false,true}){
     Config(setting);Main.expertMode=expert;Main.hardMode=hard;NPC.downedBoss3=skeletron;NPC.downedMoonlord=moon;thorium.Bosses[row.boss]=downed;
     int before=thorium.CallCount;var item=entry.Open();
     if(!setting.HasValue||!skeletron||(row.hard&&!hard)||(row.moon&&!moon)){
      Assert(item==null&&thorium.CallCount==before,"no offer or optional API before common gate");
     }else if(!downed)Assert(item==null,"not downed");
     else Price(item,id,setting.Value?row.coins:row.cash,setting.Value?ids[row.tier]:-1,"legacy exact price "+row.name+" independent of expert");
    }
    Main.expertMode=false;Main.hardMode=true;NPC.downedBoss3=true;NPC.downedMoonlord=true;thorium.Bosses[row.boss]=true;
    Config(true);var first=entry.Open();Price(first,id,row.coins,ids[row.tier],"coin offer");
    Config(false);Price(entry.Open(),id,row.cash,-1,"cash on reopen");Price(first,id,row.coins,ids[row.tier],"previous clone unchanged");
    Config(true);Price(entry.Item,id,row.cash,-1,"template unchanged");
    currencies.Remove(ids[row.tier]);Assert(entry.Open()==null,"missing currency no cash fallback");
    currencies[ids[row.tier]]=systems[(row.tier%6)+1];Assert(entry.Open()==null,"wrong currency type blocked");
    Config(false);Price(entry.Open(),id,row.cash,-1,"cash independent of currency registry");
    currencies[ids[row.tier]]=systems[row.tier];Config(true);Assert(entry.Condition.Predicate(),"registered currency eligible");
    currencies.Remove(ids[row.tier]);var stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"currency lost after condition");currencies[ids[row.tier]]=systems[row.tier];
    thorium.Bosses[row.boss]="true";Assert(entry.Open()==null,"nonbool API response");
    thorium.Bosses[row.boss]=null;Assert(entry.Open()==null,"null API response");
    thorium.ThrowBoss.Add(row.boss);Assert(entry.Open()==null,"API exception");thorium.ThrowBoss.Remove(row.boss);thorium.Bosses[row.boss]=true;
    var saved=thorium.Items[row.name];thorium.Items.Remove(row.name);Assert(entry.Open()==null,"removed item not offered");thorium.Items[row.name]=saved;
    saved.Type=id+3000;Assert(entry.Open()==null,"changed type not offered");saved.Type=id;
   }
   foreach(var alias in aliases){var canonical=thorium.Items[alias.canonical];thorium.Items.Remove(alias.canonical);Assert(Actual.Register(null,thorium).Entries.Count==10,"canonical missing must not silently use legacy alias");thorium.Items[alias.canonical]=canonical;}
   var e=shop.Entries[0];Config(true);Main.hardMode=true;NPC.downedBoss3=true;NPC.downedMoonlord=true;thorium.Bosses[expected[0].boss]=true;
   ModLoader.Loaded=null;Assert(e.Open()==null&&Actual.Register(null,thorium).Entries.Count==0,"missing loaded provider");
   ModLoader.Loaded=new Mod{Name="ThoriumMod"};Assert(e.Open()==null,"replacement provider blocked");
   ModLoader.Loaded=thorium;ModLoader.ThrowLookup=true;Assert(e.Open()==null,"lookup exception blocked");ModLoader.ThrowLookup=false;
   thorium.ThrowFind=true;Assert(e.Open()==null&&Actual.Register(null,thorium).Entries.Count==0,"find exception blocked");thorium.ThrowFind=false;
   var representative=thorium.Items[expected[0].name];representative.Mod=new Mod{Name="Other"};Assert(e.Open()==null&&Actual.Register(null,thorium).Entries.Count==10,"wrong item owner blocked");representative.Mod=thorium;
   representative.Name="other";Assert(e.Open()==null,"wrong item name blocked");representative.Name=expected[0].name;
   representative.Type=0;Assert(e.Open()==null,"invalid item ID blocked");
   Assert(Actual.Register(null,null).Entries.Count==0,"absent optional mod");
   return "OPERATOR_LEGACY_THORIUM_BAGS_PASS rows=11 checks="+checks+" exact dual currencies/gates and optional identity, no actual mod API";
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
[LegacyThoriumBagFixture.Test]::Run()
