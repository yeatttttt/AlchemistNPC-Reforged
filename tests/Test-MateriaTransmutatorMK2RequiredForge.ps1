# Original MK2 requires both MateriaTransmutator and CalamityMod:DraedonsForge.
# Execute the actual extracted production AddRecipes method against small synthetic
# API stubs; no real mod/recipe registry, optional package or game is loaded.
$ErrorActionPreference='Stop'
$source=Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../Items/Placeable/MateriaTransmutatorMK2.cs')
$start=$source.IndexOf('public override void AddRecipes()')
$end=$source.IndexOf('private Mod Calamity;', $start)
if($start -lt 0 -or $end -le $start){throw 'Unexpected recipe method boundaries'}
$method=$source.Substring($start,$end-$start).Replace('public override void AddRecipes()','public void AddRecipes()')
# Unique namespace also permits baseline vs fixed checks in a single test host.
$ns='MK2Contract_'+[guid]::NewGuid().ToString('N')
$program=@"
using System;
using System.Collections.Generic;
namespace $ns {
 public class ModItem { public int Type; }
 public class Mod {
  public string Name; public object Content; public bool ReturnTrueWithNull;
  public int Calls; public string Requested;
  public bool TryFind<T>(string name,out T result) where T:class {
   Calls++; Requested=name; result=(name==Name?Content:null) as T;
   return result!=null || ReturnTrueWithNull;
  }
 }
 public class ItemData { public int type=4321; }
 public class Recipe {
  public static int Created,Registered; public static Recipe Last;
  public readonly int Output; public List<int> Ingredients=new List<int>();
  public List<string> Names=new List<string>();
  private Recipe(int result){Output=result;}
  public static Recipe Create(int result){Created++; Last=new Recipe(result);return Last;}
  public void AddIngredient(Mod mod,string name){if(mod==null)throw new Exception("null owner");Names.Add(name);}
  public void AddIngredient(int type){Ingredients.Add(type);}
  public void Register(){Registered++;}
  public static void Reset(){Created=Registered=0;Last=null;}
 }
 public class Fixture {
  private Mod Calamity; public Mod Mod = new Mod(); public ItemData Item=new ItemData();
  $method
  static int checks;
  static void Check(bool ok,string label){if(!ok)throw new Exception(label);checks++;}
  static void Missing(Mod m,string caseName) {
   Recipe.Reset(); new Fixture{Calamity=m}.AddRecipes();
   Check(Recipe.Created==0 && Recipe.Registered==0 && Recipe.Last==null,caseName+": mandatory Forge absent must not create/register");
   if(m!=null)Check(m.Calls==1 && m.Requested=="DraedonsForge",caseName+": one exact typed lookup");
  }
  public static int Run() {
   Missing(null,"no mod"); Missing(new Mod{Name="Other",Content=new ModItem{Type=77}},"renamed/missing");
   Missing(new Mod{Name="DraedonsForge",Content=new object()},"wrong content kind");
   Missing(new Mod{Name="DraedonsForge",ReturnTrueWithNull=true},"malformed null result");
   foreach(int id in new[]{0,-1})Missing(new Mod{Name="DraedonsForge",Content=new ModItem{Type=id}},"invalid item ID");
   foreach(int id in new[]{1,77,4096}) {
    Recipe.Reset(); var m=new Mod{Name="DraedonsForge",Content=new ModItem{Type=id}}; new Fixture{Calamity=m}.AddRecipes();
    Check(m.Calls==1 && m.Requested=="DraedonsForge","exact one lookup");
    Check(Recipe.Created==1 && Recipe.Registered==1 && Recipe.Last.Output==4321,"one output and registration");
    Check(Recipe.Last.Names.Count==1 && Recipe.Last.Names[0]=="MateriaTransmutator","exact base station input");
    Check(Recipe.Last.Ingredients.Count==1 && Recipe.Last.Ingredients[0]==id,"mandatory exact resolved Forge input");
   }
   return checks;
  }
 }
}
"@
$types=Add-Type -TypeDefinition $program -Language CSharp -PassThru
$t=$types|Where-Object Name -eq Fixture
$checks=$t::Run()
Write-Output "PASS $checks extracted MK2 mandatory Forge contract checks (synthetic resolver/registry)"
