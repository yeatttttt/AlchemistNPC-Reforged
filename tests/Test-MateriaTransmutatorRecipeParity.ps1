# Original vanilla recipe contract, VVV101 AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125:
# Items/Placeable/MateriaTransmutator.cs. Optional Thorium stations are a separate compatibility task.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$checks=0
function Check($condition,[string]$label){if(!$condition){throw $label};$script:checks++}
function Source([string]$path){Get-Content -Raw -LiteralPath (Join-Path $root $path)}
function RecipeBody([string]$source){
    $source=[regex]::Replace($source,'(?s)/\*.*?\*/|//[^\r\n]*','')
    $m=[regex]::Match($source,'public override void AddRecipes\(\)\s*\{(?<body>[^{}]*)\}')
    if(!$m.Success){throw 'Missing simple AddRecipes body'}
    return ($m.Groups['body'].Value -replace '\s','')
}
$b=RecipeBody (Source 'Items/Placeable/MateriaTransmutator.cs')
$expected=@(
 'AddIngredient(null,"PreHMPenny")','AddIngredient(null,"HMCraftPound")',
 'AddIngredient(null,"SpecCraftPoint")','AddIngredient<Items.Placeable.WingoftheWorld>()',
 'AddIngredient(ItemID.ManaCrystal)','AddIngredient(ItemID.DD2ElderCrystalStand)',
 'AddIngredient<Items.Materials.EmagledFragmentation>(150)','Register()'
)
$actual=@([regex]::Matches($b,'recipe\.(?<call>[^;]+);')|ForEach-Object {$_.Groups['call'].Value})
Check (($actual -join '|') -ceq ($expected -join '|')) 'Vanilla Materia input identities/order/quantity differ from original'
Check ($b -ceq ('Reciperecipe=Recipe.Create(Item.type);'+(($expected|ForEach-Object {"recipe.$_;"}) -join ''))) 'One output, no station or extra registration'
Check ($b -notmatch 'Fragment(Solar|Nebula|Vortex|Stardust)') 'No substituted lunar stacks'
$wing=RecipeBody (Source 'Items/Placeable/WingoftheWorld.cs')
Check ($wing -ceq 'Reciperecipe=CreateRecipe();recipe.AddIngredient(ItemID.Wood,25);recipe.AddIngredient(ItemID.Book,1);recipe.AddRecipeGroup("AlchemistNPCReforged:EvilComponent",15);recipe.AddTile(TileID.Anvils);recipe.Register();') 'Wing acquisition path'
$emagled=Source 'Items/Materials/EmagledFragmentation.cs'
Check ($emagled -match 'class\s+EmagledFragmentation\s*:\s*ModItem' -and $emagled -notmatch 'IsLoadingEnabled' -and $emagled -match 'Item.maxStack\s*=\s*999') 'Emagled type exists with adequate stack'
$vendor=Source 'NPCs/Alchemist.cs'
Check ($vendor -match 'AddModItemToShop<Items.Materials.EmagledFragmentation>\(100000,\s*CanBuyEmagledFragmentation\)') 'Emagled acquisition via existing gated vendor'
$loot=Source 'NPCs/ModGlobalNPC.cs'
Check ($loot -match 'Mod.FindItem\("EmagledFragmentation"\).Type,\s*Main.rand.Next\(20,\s*30\)' -and $loot -match 'Mod.FindItem\("EmagledFragmentation"\).Type,\s*Main.rand.Next\(40,\s*50\)') 'Existing source drop acquisition alternatives'
Write-Output "PASS $checks production-source vanilla Materia Transmutator recipe contract checks (not native craft)"
