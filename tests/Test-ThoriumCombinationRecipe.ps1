# Actual Thorium Combination class, synthetic recipe registry. No game/optional mod execution.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'Items/ThoriumCombination.cs')
$start=$source.IndexOf('namespace AlchemistNPCReforged.Items')
if($start-lt 0){throw 'Missing Thorium combination class'}
$actual=$source.Substring($start)
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace AlchemistNPCReforged.Buffs { public class ThoriumComb {} }
namespace AlchemistNPCReforged.Items {
 public class Item {
  public int UseSound,useStyle,useAnimation,useTime,maxStack,width,height,value,rare,buffType,buffTime;
  public bool useTurn,consumable;
  public static int sellPrice(int p,int g,int s,int c){return 80000;}
 }
 public class ModItem {
  public Mod Mod;public int Type;public Item Item=new Item();
  public virtual bool IsLoadingEnabled(Mod mod){return true;} public virtual void SetStaticDefaults(){} public virtual void SetDefaults(){} public virtual void AddRecipes(){}
 }
 public class Mod {
  public string Name="ThoriumMod";public Dictionary<string,ModItem> Items=new Dictionary<string,ModItem>();
  public bool TryFind<T>(string name,out T item) where T:class {ModItem v;if(Items.TryGetValue(name,out v)){item=v as T;return true;}item=null;return false;}
 }
 public static class ModLoader { public static Mod Current; public static bool TryGetMod(string n,out Mod m){m=Current;return n=="ThoriumMod"&&m!=null;} }
 public static class ModContent { public static int BuffType<T>(){return 42;} }
 public static class ItemLoader { public static int ItemCount=1024; }
 public static class TileLoader { public static int TileCount=1024; }
 public static class TileID { public static int AlchemyTable=355; }
 public static class SoundID { public static int Item3=3; }
 public class CreativeItemSacrificesCatalog { public static CreativeItemSacrificesCatalog Instance=new CreativeItemSacrificesCatalog();public Dictionary<int,int> SacrificeCountNeededByItemId=new Dictionary<int,int>(); }
 public class Recipe {
  public static int Created,Registered;
  public static Recipe Last;
  public int Output;
  public List<int> Types=new List<int>(),Counts=new List<int>(),Tiles=new List<int>();
  public static Recipe Create(int output){Created++;Last=new Recipe{Output=output};return Last;}
  public Recipe AddIngredient(int id,int count){Types.Add(id);Counts.Add(count);return this;}
  public Recipe AddTile(int id){Tiles.Add(id);return this;}
  public Recipe Register(){Registered++;return this;}
 }
 public static class Test {
  static readonly string[] Names={"AssassinPotion","BloodPotion","FrenzyPotion","CreativityPotion","EarwormPotion","InspirationReachPotion","GlowingPotion","HolyPotion","HydrationPotion"};
  static Mod Fresh(){var m=new Mod();for(int i=0;i<Names.Length;i++)m.Items[Names[i]]=new ModItem{Mod=m,Type=100+i};ModLoader.Current=m;ItemLoader.ItemCount=1024;TileLoader.TileCount=1024;TileID.AlchemyTable=355;return m;}
  static void Assert(bool v,string label){if(!v)throw new Exception(label);}
  static void Check(bool success,int output=200){
   Recipe.Created=Recipe.Registered=0;Recipe.Last=null;new ThoriumCombination{Type=output}.AddRecipes();
   Assert(Recipe.Created==(success?1:0)&&Recipe.Registered==(success?1:0),"Unexpected missing or partial registration");
   if(success){var r=Recipe.Last;Assert(r.Output==output&&r.Types.SequenceEqual(Enumerable.Range(100,9))&&r.Counts.SequenceEqual(Enumerable.Repeat(1,9))&&r.Tiles.SequenceEqual(new[]{355}),"Original recipe tuple mismatch");}
  }
  public static string Run(){
   int cases=0;Fresh();Check(true);cases++;
   ModLoader.Current=null;Check(false);cases++;
   var wrong=Fresh();wrong.Name="Other";Check(false);cases++;
   for(int i=0;i<Names.Length;i++)for(int defect=0;defect<7;defect++){
    var m=Fresh();var item=m.Items[Names[i]];
    switch(defect){
      case 0:m.Items.Remove(Names[i]);break;
      case 1:m.Items[Names[i]]=null;break;
      case 2:item.Mod=new Mod();break;
      case 3:item.Type=0;break;
      case 4:item.Type=-1;break;
      case 5:item.Type=1024;break;
      case 6:item.Type=200;break;
    }
    Check(false);cases++;
   }
   for(int i=1;i<Names.Length;i++){var m=Fresh();m.Items[Names[i]].Type=100;Check(false);cases++;}
   Fresh().Items.Clear();Check(false);cases++;
   Fresh();Check(false,0);cases++;Fresh();Check(false,1024);cases++;
   Fresh();TileID.AlchemyTable=-1;Check(false);cases++;
   Fresh();TileLoader.TileCount=355;Check(false);cases++;
   Fresh();Check(true);cases++;
   return "cases="+cases;
  }
 }
}
$actual
"@
Add-Type -TypeDefinition $fixture
Write-Output ("THORIUM_COMBINATION_RECIPE_PASS "+[AlchemistNPCReforged.Items.Test]::Run()+"; extracted actual class, synthetic recipe registry; no native claim")
