# Original Emagled Fragmentation conversion; exact extracted registration, no game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornAgain.cs')
$matches=[regex]::Matches($source,'(?s)Recipe\.Create\(ItemID\.Fragment(?:Stardust|Nebula|Vortex|Solar)\b[^;]+;')
if($matches.Count-ne 4){throw 'Expected four independent pillar recipes'}
$recipes=($matches|ForEach-Object Value) -join "`n"
$fixture=@"
using System;
using System.Collections.Generic;
namespace EmagledRecipeFixture {
 namespace Items.Materials {public class EmagledFragmentation {}}
 public static class ItemID {public const int FragmentStardust=1,FragmentNebula=2,FragmentVortex=3,FragmentSolar=4;}
 public static class TileID {public const int LunarCraftingStation=5;}
 public sealed class Recipe {
  public static readonly List<Recipe> Registered=new List<Recipe>(); public int Result,Amount,Stack,Tile,IngredientCount,TileCount; public Type Ingredient;
  public static Recipe Create(int result,int amount){return new Recipe{Result=result,Amount=amount};}
  public Recipe AddIngredient<T>(int stack){IngredientCount++;Ingredient=typeof(T);Stack=stack;return this;}
  public Recipe AddTile(int tile){TileCount++;Tile=tile;return this;}
  public void Register(){Registered.Add(this);}
 }
 public static class Actual {public static void Register(){$recipes}}
 public static class Test {
  public static int Run(){Actual.Register();if(Recipe.Registered.Count!=4)throw new Exception("Wrong recipe count");
   int checks=0;var seen=new HashSet<int>();foreach(var recipe in Recipe.Registered){
    if(recipe.Result<1||recipe.Result>4||!seen.Add(recipe.Result)||recipe.Amount!=2||recipe.IngredientCount!=1||recipe.Ingredient!=typeof(Items.Materials.EmagledFragmentation)||recipe.Stack!=10||recipe.TileCount!=1||recipe.Tile!=TileID.LunarCraftingStation)throw new Exception("Wrong legacy recipe tuple");checks++;
   }return checks;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[EmagledRecipeFixture.Test]::Run()
Write-Output "Emagled Fragmentation: $count unique exact registration tuples passed (synthetic only)"
