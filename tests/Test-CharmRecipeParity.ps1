# Classic Charm progression recipe contract; reads production source, no game or network.
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..'
$checks = 0
function Check-Sequence($actual, $expected, $label) {
    if (($actual -join '|') -cne ($expected -join '|')) { throw "$label differs from the original recipe contract" }
    $script:checks++
}
$prefix = 'AlchemistNPCRebornAgain:'
$expected = @{
    2 = @('AddIngredient(null,"AlchemistCharmTier1")', 'AddRecipeGroup("AlchemistNPCRebornAgain:EvilBar",15)', 'AddRecipeGroup("AlchemistNPCRebornAgain:EvilComponent",20)', 'AddTile(TileID.Anvils)', 'Register()')
    3 = @('AddIngredient(null,"AlchemistCharmTier2")', 'AddRecipeGroup("AlchemistNPCRebornAgain:Tier3Bar",10)', 'AddRecipeGroup("AlchemistNPCRebornAgain:HardmodeComponent",20)', 'AddTile(TileID.MythrilAnvil)', 'Register()')
    4 = @('AddIngredient(null,"AlchemistCharmTier3")', 'AddIngredient(ItemID.LunarBar,10)', 'AddIngredient(ItemID.FragmentSolar,5)', 'AddIngredient(ItemID.FragmentNebula,5)', 'AddIngredient(ItemID.FragmentVortex,5)', 'AddIngredient(ItemID.FragmentStardust,5)', 'AddTile(TileID.LunarCraftingStation)', 'Register()')
}
foreach ($tier in 2..4) {
    $source = Get-Content -Raw -LiteralPath (Join-Path $root "Items/Misc/AlchemistCharmTier$tier.cs")
    $method = [regex]::Match($source, 'public override void AddRecipes\(\)\s*\{(?<body>[^{}]*)\}')
    if (!$method.Success) { throw "Tier $tier recipe method missing" }
    $body = $method.Groups['body'].Value -replace '\s',''
    Check-Sequence ([regex]::Matches($body, 'recipe\.(?<call>[^;]+);') | ForEach-Object {$_.Groups['call'].Value}) $expected[$tier] "Tier $tier ingredients, station and registration"
    Check-Sequence ([regex]::Matches($body, 'Recipe\.Create\(Item\.type\)') | ForEach-Object Value) @('Recipe.Create(Item.type)') "Tier $tier result"
    Check-Sequence $body ('Reciperecipe=Recipe.Create(Item.type);' + (($expected[$tier] | ForEach-Object {"recipe.$_;"}) -join '')) "Tier $tier full recipe body"
}
$groups = Get-Content -Raw -LiteralPath (Join-Path $root 'AlchemistNPCRebornAgain.cs')
foreach ($mapping in @(@('EvilBar','DemoniteBar,CrimtaneBar'),@('EvilComponent','ShadowScale,TissueSample'),@('Tier3Bar','AdamantiteBar,TitaniumBar'),@('HardmodeComponent','CursedFlame,Ichor'))) {
    $name = $mapping[0]; $members = $mapping[1] -split ','
    $m = [regex]::Match($groups, ('new int\[\]\s*\{(?<members>[^{}]*)\}\s*\);\s*RecipeGroup.RegisterGroup\("' + [regex]::Escape($prefix+$name) + '",\s*group\);'))
    if (!$m.Success) { throw "Missing recipe group $name" }
    Check-Sequence ([regex]::Matches($m.Groups['members'].Value,'ItemID\.(\w+)') | ForEach-Object {$_.Groups[1].Value}) $members "Recipe group $name"
}
Write-Output "PASS $checks production-source Charm recipe parity checks"