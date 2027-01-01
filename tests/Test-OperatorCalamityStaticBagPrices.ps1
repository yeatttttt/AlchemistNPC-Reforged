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
if([regex]::Matches($shop,'AddLegacyCalamityBag\(shop, Calamity,').Count -ne 25){throw 'Expected exactly 25 definitive shared legacy rows'}
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace LegacyCalamityBagFixture {
 public class NPC {public static bool downedBoss3;}
 public static class Main {public static bool expertMode;}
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
   if(api!="Downed"||ThrowBoss.Contains(boss))throw new InvalidOperationException("API fault");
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
   var expected=new (string name,int tier,int coins,int cash,string boss,string alt,int? post)[]{
    ("DesertScourgeBag",1,5,350000,"desert scourge",null,null),
    ("CrabulonBag",1,10,650000,"crabulon",null,null),
    ("HiveMindBag",1,15,1000000,"hive mind","perforators",null),
    ("PerforatorBag",1,15,1000000,"hive mind","perforators",null),
    ("SlimeGodBag",2,5,1750000,"slime god",null,null),
    ("CryogenBag",2,15,2000000,"cryogen",null,null),
    ("AquaticScourgeBag",3,10,2000000,"aquatic scourge",null,null),
    ("BrimstoneElementalBag",3,10,2000000,"brimstone elemental",null,5000000),
    ("CalamitasCloneBag",3,25,3000000,"calamitas doppelganger",null,5000000),
    ("LeviathanBag",3,25,3500000,"leviathan",null,null),
    ("AstrumAureusBag",3,20,3000000,"astrum aureus",null,5000000),
    ("PlaguebringerGoliathBag",4,10,4000000,"plaguebringer goliath",null,null),
    ("RavagerBag",4,15,4000000,"ravager",null,null),
    ("AstrumDeusBag",4,15,3500000,"astrum deus",null,null),
    ("DragonfollyBag",5,10,3000000,"dragonfolly",null,null),
    ("ProvidenceBag",5,20,6000000,"providence",null,null),
    ("StormWeaverBag",5,25,6500000,"stormweaver",null,null),
    ("CeaselessVoidBag",5,25,7000000,"ceaselessvoid",null,null),
    ("SignusBag",5,25,7000000,"signus",null,null),
    ("PolterghastBag",6,5,7500000,"polterghast",null,null),
    ("OldDukeBag",6,7,8500000,"old duke",null,null),
    ("DevourerofGodsBag",6,10,15000000,"dog",null,null),
    ("YharonBag",6,20,20000000,"yharon",null,null),
    ("DraedonTreasureBag",6,25,45000000,"exomechs",null,null),
    ("SCalBag",6,30,60000000,"supremecalamitas",null,null)
   };
   var calamity=new Mod{Name="CalamityMod"};var thorium=new Mod{Name="ThoriumMod"};
   int next=1000;foreach(var row in expected)calamity.Items[row.name]=new ModItem{Mod=calamity,Name=row.name,Type=next++};
   ModLoader.Loaded=calamity;
   var shop=Actual.Register(calamity,thorium);
   Assert(shop.Entries.Count==25&&shop.Entries.Select(e=>e.Item.type).Distinct().Count()==25,"one exact native entry per shared identity");
   Assert(calamity.CallCount==0,"no optional boss API during registration");
   var unchanged=new (string mod,string name,int price)[]{

    ("ThoriumMod","ThunderBirdBag",500000),("ThoriumMod","JellyFishBag",750000),("ThoriumMod","CountBag",850000),("ThoriumMod","GraniteBag",1000000),("ThoriumMod","HeroBag",1000000),("ThoriumMod","ScouterBag",1250000),("ThoriumMod","BoreanBag",1500000),("ThoriumMod","BeholderBag",2000000),("ThoriumMod","LichBag",3000000),("ThoriumMod","AbyssionBag",3500000),("ThoriumMod","RagBag",5000000)
   };
   Assert(shop.Unchanged.SequenceEqual(unchanged),"11 Thorium rows remain intact");
   foreach(var row in expected){
    int id=calamity.Items[row.name].Type;
    var entry=shop.Entries.Single(e=>e.Item.type==id);
    if(row.post.HasValue)calamity.Bosses["providence"]=false;
    foreach(bool? setting in new bool?[]{null,false,true})foreach(bool expert in new[]{false,true})foreach(bool skeletron in new[]{false,true})foreach(bool downed in new[]{false,true}){
     Config(setting);Main.expertMode=expert;NPC.downedBoss3=skeletron;
     calamity.Bosses[row.boss]=downed;if(row.alt!=null)calamity.Bosses[row.alt]=false;
     int before=calamity.CallCount;var item=entry.Open();
     if(!setting.HasValue||!expert||!skeletron){
      Assert(item==null&&calamity.CallCount==before,"no offer or optional API before common gate");
     }else if(!downed)Assert(item==null,"not downed");
     else Price(item,id,setting.Value?row.coins:row.cash,setting.Value?ids[row.tier]:-1,"exact legacy price "+row.name);
    }
    Main.expertMode=true;NPC.downedBoss3=true;calamity.Bosses[row.boss]=true;
    Config(true);var first=entry.Open();Price(first,id,row.coins,ids[row.tier],"coin offer");
    Config(false);Price(entry.Open(),id,row.cash,-1,"cash on reopen");Price(first,id,row.coins,ids[row.tier],"previous clone unchanged");
    Config(true);Price(entry.Open(),id,row.coins,ids[row.tier],"coin on reopen");Price(entry.Item,id,row.cash,-1,"template unchanged");
    currencies.Remove(ids[row.tier]);Assert(entry.Open()==null,"missing currency no cash fallback");
    currencies[ids[row.tier]]=systems[(row.tier%6)+1];Assert(entry.Open()==null,"wrong currency type blocked");
    Config(false);Price(entry.Open(),id,row.cash,-1,"cash independent of currency registry");
    currencies[ids[row.tier]]=systems[row.tier];Config(true);Assert(entry.Condition.Predicate(),"registered currency eligible");
    currencies.Remove(ids[row.tier]);var stale=entry.Item.Clone();entry.Callback(stale,new NPC());Assert(stale.type==0,"currency lost after condition");currencies[ids[row.tier]]=systems[row.tier];
    calamity.Bosses[row.boss]="true";Assert(entry.Open()==null,"nonbool API response");
    calamity.Bosses[row.boss]=null;Assert(entry.Open()==null,"null API response");
    calamity.ThrowBoss.Add(row.boss);Assert(entry.Open()==null,"API exception");calamity.ThrowBoss.Remove(row.boss);calamity.Bosses[row.boss]=true;
    var saved=calamity.Items[row.name];calamity.Items.Remove(row.name);Assert(entry.Open()==null,"removed item not offered");calamity.Items[row.name]=saved;
    saved.Type=id+3000;Assert(entry.Open()==null,"changed type not offered");saved.Type=id;
    if(row.post.HasValue){
      Config(false);calamity.Bosses["providence"]=true;Price(entry.Open(),id,row.post.Value,-1,"post-Providence cash");
      calamity.Bosses["providence"]=false;Price(entry.Open(),id,row.cash,-1,"pre-Providence cash restored on reopen");
      Assert(entry.Condition.Predicate(),"cash before invalid Providence response");
      calamity.Bosses["providence"]="true";var staleCash=entry.Item.Clone();entry.Callback(staleCash,new NPC());Assert(staleCash.type==0,"invalid Providence after condition suppresses clone");
      Assert(entry.Open()==null,"non-Boolean Providence cash response");
      calamity.Bosses["providence"]=null;Assert(entry.Open()==null,"null Providence cash response");
      calamity.ThrowBoss.Add("providence");Assert(entry.Open()==null,"Providence API exception cash blocked");
      Config(true);Price(entry.Open(),id,row.coins,ids[row.tier],"coin price ignores Providence failure");
      calamity.ThrowBoss.Remove("providence");calamity.Bosses["providence"]=true;Price(entry.Open(),id,row.coins,ids[row.tier],"coin price unchanged after Providence");
      calamity.Bosses["providence"]=false;
    }
    if(row.alt!=null){
      calamity.Bosses[row.boss]=false;calamity.Bosses[row.alt]=true;Price(entry.Open(),id,row.coins,ids[row.tier],"other evil boss unlocks both");
      calamity.Bosses[row.alt]=null;Assert(entry.Open()==null,"invalid alternative result");
      calamity.Bosses[row.boss]=true;calamity.ThrowBoss.Add(row.alt);Price(entry.Open(),id,row.coins,ids[row.tier],"legacy OR short circuit");calamity.ThrowBoss.Remove(row.alt);
    }
   }
   var e=shop.Entries[0];Config(true);Main.expertMode=true;NPC.downedBoss3=true;calamity.Bosses[expected[0].boss]=true;
   ModLoader.Loaded=null;Assert(e.Open()==null&&Actual.Register(calamity,thorium).Entries.Count==0,"missing loaded provider");
   ModLoader.Loaded=new Mod{Name="CalamityMod"};Assert(e.Open()==null,"replacement provider blocked");
   ModLoader.Loaded=calamity;ModLoader.ThrowLookup=true;Assert(e.Open()==null,"lookup exception blocked");ModLoader.ThrowLookup=false;
   calamity.ThrowFind=true;Assert(e.Open()==null&&Actual.Register(calamity,thorium).Entries.Count==0,"find exception blocked");calamity.ThrowFind=false;
   var representative=calamity.Items[expected[0].name];representative.Mod=thorium;Assert(e.Open()==null&&Actual.Register(calamity,thorium).Entries.Count==24,"wrong item owner blocked");representative.Mod=calamity;
   representative.Name="other";Assert(e.Open()==null,"wrong item name blocked");representative.Name=expected[0].name;
   representative.Type=0;Assert(e.Open()==null,"invalid item ID blocked");
   Assert(Actual.Register(null,thorium).Entries.Count==0,"absent optional mod");
   return "OPERATOR_LEGACY_CALAMITY_STATIC_BAGS_PASS rows=25 checks="+checks+" exact dual currencies/gates and optional identity, no actual mod API";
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
[LegacyCalamityBagFixture.Test]::Run()
