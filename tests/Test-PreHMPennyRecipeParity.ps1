# Source contract: original Simple Crafting Penny requires one Artificial Altar.
# Legacy VVV101 AlchemistNPC 96065b4863d06890ba0a6314688b7ae5de203125,
# Items/Placeable/PreHMPenny.cs and ArtificialAltar.cs AddRecipes methods.
# This checks exact source tuples; no actual crafting or game launch.
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..'
$checks = 0
function Check-Sequence($actual, $expected, $label) {
    if (($actual -join '|') -cne ($expected -join '|')) { throw "$label differs from original recipe contract" }
    $script:checks++
}
function Recipe-Body([string]$path) {
    $source = Get-Content -Raw -LiteralPath (Join-Path $root $path)
    $source = [regex]::Replace($source, '(?s)/\*.*?\*/|//[^
]*', '')
    $m = [regex]::Match($source, 'public override void AddRecipes\(\)\s*\{(?<body>[^{}]*)\}')
    if (!$m.Success) { throw "Recipe body missing: $path" }
    return ($m.Groups['body'].Value -replace '\s','')
}
$penny = Recipe-Body 'Items/Placeable/PreHMPenny.cs'
$ingredients = @(
    'AddIngredient(ItemID.WorkBench)', 'AddRecipeGroup("AlchemistNPCReforged:AnyPreHMAnvil")',
    'AddIngredient(ItemID.Hellforge)', 'AddIngredient(ItemID.Loom)', 'AddIngredient(ItemID.AlchemyTable)',
    'AddIngredient(ItemID.DyeVat)', 'AddIngredient(ItemID.WoodenTable)', 'AddIngredient(ItemID.WoodenChair)',
    'AddIngredient(ItemID.CookingPot)', 'AddIngredient(ItemID.TinkerersWorkshop)', 'AddIngredient(ItemID.HeavyWorkBench)',
    'AddIngredient(ItemID.Sawmill)', 'AddIngredient<Items.Placeable.ArtificialAltar>()', 'Register()'
)
Check-Sequence ([regex]::Matches($penny, 'recipe\.(?<call>[^;]+);') | ForEach-Object {$_.Groups['call'].Value}) $ingredients 'Penny ingredient order, count and registration'
Check-Sequence $penny ('Reciperecipe=Recipe.Create(Item.type);' + (($ingredients | ForEach-Object {"recipe.$_;"}) -join '')) 'Penny full recipe body (one result, no station)'
$altar = Recipe-Body 'Items/Placeable/ArtificialAltar.cs'
$shared = @('AddIngredient(ItemID.BattlePotion,5)','AddIngredient(ItemID.ThornsPotion,5)','AddIngredient(ItemID.Deathweed,10)','AddTile(TileID.DemonAltar)','Register()')
$corrupt = @('AddIngredient(ItemID.EbonstoneBlock,50)','AddIngredient(ItemID.RottenChunk,15)') + $shared
$crimson = @('AddIngredient(ItemID.CrimstoneBlock,50)','AddIngredient(ItemID.Vertebrae,15)') + $shared
Check-Sequence $altar ('Reciperecipe=CreateRecipe();'+(($corrupt|ForEach-Object {"recipe.$_;"}) -join '')+'recipe=CreateRecipe();'+(($crimson|ForEach-Object {"recipe.$_;"}) -join '')) 'ArtificialAltar both obtainable one-output alternatives'
$station = Get-Content -Raw -LiteralPath (Join-Path $root 'Tiles/PreHMPenny.cs')
if ($station -notmatch 'AdjTiles\s*=\s*new int\[\]\s*\{[^}]*TileID.DemonAltar') { throw 'Penny must retain altar adjacency' }
$checks++
$transmutator = Recipe-Body 'Items/Placeable/MateriaTransmutator.cs'
if ($transmutator -notmatch 'recipe\.AddIngredient\(null,"PreHMPenny"\)') {throw 'Downstream transmutator dependency missing'}
$checks++
Write-Output "PASS $checks production-source Penny/Altar recipe contract checks"
