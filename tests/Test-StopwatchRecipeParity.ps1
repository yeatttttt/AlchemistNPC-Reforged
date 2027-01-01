# Original Stopwatch and adjacent information-accessory registration tuples; no game/network.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$source=Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornAgain.cs')
$matches=[regex]::Matches($source,'(?s)Recipe\.Create\(ItemID\.(?:Stopwatch|DPSMeter|LifeformAnalyzer)\)[^;]+;')
if($matches.Count-ne 3){throw 'Expected three distinct accessory recipes'}
$recipes=($matches|ForEach-Object Value) -join "`n"
$fixture=@"
using System;
using System.Collections.Generic;
using System.Linq;
namespace InformationRecipeFixture {
 public static class ItemID {public const int Stopwatch=1,DPSMeter=2,LifeformAnalyzer=3,HermesBoots=4,Wire=5,Wood=6,Chain=7,TallyCounter=8,BlackLens=9,AntlionMandible=10,Feather=11,TatteredCloth=12,Bone=13;}
 public static class TileID {public const int TinkerersWorkbench=14;}
 public class Recipe {
  public static List<Recipe> Registered=new List<Recipe>();public int Result,Amount;public List<string> Steps=new List<string>();
  public static Recipe Create(int result,int amount=1)=>new Recipe{Result=result,Amount=amount};
  public Recipe AddIngredient(int id,int stack=1){Steps.Add("I"+id+":"+stack);return this;}
  public Recipe AddRecipeGroup(string id,int stack=1){Steps.Add("G"+id+":"+stack);return this;}
  public Recipe AddTile(int id){Steps.Add("T"+id);return this;}
  public void Register(){Registered.Add(this);}
 }
 public static class Actual{public static void Register(){$recipes}}
 public static class Test{
  public static int Run(){Actual.Register();if(Recipe.Registered.Count!=3)throw new Exception("Wrong recipe count");
   string prefix="GAlchemistNPCRebornAgain:";
   var expected=new[]{new[]{prefix+"AnyWatch:1","I4:1","I5:15","T14"},new[]{prefix+"EvilBar:10",prefix+"AnyWatch:1","I5:25","I7:1","T14"},new[]{"I8:1","I9:1","I10:1",prefix+"EvilDrop:1",prefix+"EvilComponent:1","I11:1","I12:1","I13:1","I5:25","T14"}};
   for(int i=0;i<3;i++){var r=Recipe.Registered[i];if(r.Result!=i+1||r.Amount!=1||!r.Steps.SequenceEqual(expected[i]))throw new Exception("Legacy information-accessory registration mismatch: "+r.Result);}
   return 3;
  }
 }
}
"@
Add-Type -TypeDefinition $fixture
$count=[InformationRecipeFixture.Test]::Run()
Write-Output "Information accessories: $count unique exact registration tuples passed (synthetic only)"
