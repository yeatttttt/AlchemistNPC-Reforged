# Source-extracted Calamity combination crafting contract (no optional mod load).
$ErrorActionPreference='Stop'
$s=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/CalamityCombination.cs')
$a=$s.IndexOf('public override bool IsLoadingEnabled(')
$b=$s.IndexOf('public override void SetStaticDefaults()',$a)
$c=$s.IndexOf('public override void AddRecipes()')
$d=$s.LastIndexOf('    }')
if($a -lt 0 -or $b -le $a -or $c -le $b -or $d -le $c){throw 'Exact production methods missing'}
$load=$s.Substring($a,$b-$a).Replace('public override bool','public bool')
$recipes=$s.Substring($c,$d-$c).Replace('public override void','public void')
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace CalamityRecipeFixture {
 public class Mod {public string Name="CalamityMod";}
 public static class ModLoader {
  public static Mod Loaded;
  public static bool TryGetMod(string n,out Mod mod){mod=Loaded;return mod!=null&&mod.Name==n;}
 }
 public class ModItem {public string Name;}
 public static class ModContent {
  public static Dictionary<string,ModItem> Items=new Dictionary<string,ModItem>(StringComparer.Ordinal);
  public static string ModName="CalamityMod";
  public static bool TryFind<T>(string mod,string n,out T item)where T:class {
   item=ModLoader.Loaded!=null&&mod==ModName&&Items.TryGetValue(n,out var found)?found as T:null;
   // Synthetic inconsistent provider exercises a success receipt with null.
   return (item!=null)||(ModLoader.Loaded!=null&&mod==ModName&&Items.ContainsKey(n)&&Items[n]==null);
  }
 }
 public class Item {public int type=913;}
 public static class TileID {public const int AlchemyTable=355;}
 public class Recipe {
  public static List<Recipe> Registered=new List<Recipe>();
  public List<string> Ingredients=new List<string>();
  public List<int> Counts=new List<int>();
  public int Result,Tile;public int TileCalls;
  public static Recipe Create(int result)=>new Recipe{Result=result};
  public Recipe AddTile(int tile){Tile=tile;TileCalls++;return this;}
  public Recipe AddIngredient(ModItem item,int count){if(item==null)throw new Exception("null ingredient");Ingredients.Add(item.Name);Counts.Add(count);return this;}
  public void Register(){Registered.Add(this);}
 }
 public class Production {
  public Item Item=new Item();
  $load
  $recipes
 }
 public static class Test {
  static int checks;
  static readonly string[] Required={"YharimsStimulants","FabsolsVodka","CadancePotion","TitanScalePotion","SoaringPotion","BoundingPotion"};
  static void Check(bool ok,string why){checks++;if(!ok)throw new Exception(why);}
  static void Set(string omitted=null,bool nullReceipt=false,bool enabled=true){
   Recipe.Registered.Clear();ModContent.Items.Clear();ModLoader.Loaded=enabled?new Mod():null;
   foreach(string s in Required)if(s!=omitted)ModContent.Items.Add(s,new ModItem{Name=s});else if(nullReceipt)ModContent.Items.Add(s,null);
  }
  public static int Run(){
   var p=new Production();
   Set();Check(p.IsLoadingEnabled(new Mod()),"present dependency");
   p.AddRecipes();Check(Recipe.Registered.Count==1,"one complete recipe");
   var r=Recipe.Registered.Single();
   Check(r.Result==913&&r.Tile==355&&r.TileCalls==1,"exact product/station");
   Check(r.Ingredients.SequenceEqual(Required)&&r.Counts.All(x=>x==1),"six required ingredients exactly once and in original current order");
   foreach(string n in Required){
    Set(n);p.AddRecipes();Check(Recipe.Registered.Count==0,"missing ingredient suppresses entire recipe: "+n);
    Set(n,true);p.AddRecipes();Check(Recipe.Registered.Count==0,"null resolution suppresses recipe: "+n);
   }
   Set();ModContent.Items.Clear();p.AddRecipes();Check(Recipe.Registered.Count==0,"all missing: no free recipe");
   Set(enabled:false);Check(!p.IsLoadingEnabled(new Mod()),"absent dependency disables content");
   p.AddRecipes();Check(Recipe.Registered.Count==0,"absent dependency: no free recipe even if AddRecipes reached");
   return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$n=[CalamityRecipeFixture.Test]::Run()
Write-Output "Calamity required combination ingredients PASS ($n checks; production-extracted mock)"