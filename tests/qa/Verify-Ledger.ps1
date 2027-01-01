# Verify the frozen source-ledger inventory only; this does NOT test any gameplay.
[CmdletBinding()]
param([string]$RepoRoot=(Join-Path $PSScriptRoot '../..'))
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $RepoRoot).Path
$commit='31f0c6e0ed202a22a6250e26936ef64aafc7e30e'
$gitArgs=@('-c',"safe.directory=$($root.Replace('\','/'))",'-C',$root)
$tree=@(& git @gitArgs ls-tree -r --name-only $commit)
if($LASTEXITCODE -ne 0){throw "Required pinned source object $commit is unavailable"}
$expected=@($tree|Where-Object {$_ -match '[.]cs$' -and $_ -notmatch '^tests/'}|Sort-Object -CaseSensitive)
$content=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'content-inventory.tsv'))
$current=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'current-hooks.tsv'))
$shop=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'shop-routes.tsv'))
$casket=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'casket-routes.tsv'))
$optional=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'optional-loot-routes.tsv'))
$bags=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'operator-bag-offers.tsv'))
$paths=@($content|Where-Object current_path|ForEach-Object current_path|Sort-Object -CaseSensitive)
$olds=@($content|Where-Object legacy_path|ForEach-Object legacy_path)
if($expected.Count -ne 729 -or $content.Count -ne 749 -or $paths.Count -ne 729 -or $olds.Count -ne 733 -or @($olds|Sort-Object -Unique -CaseSensitive).Count -ne 733 -or (Compare-Object $expected $paths -CaseSensitive)){throw 'Content coverage mismatch'}
if($current.Count -ne 729 -or (Compare-Object $expected @($current.current_source_path|Sort-Object -CaseSensitive) -CaseSensitive)){throw 'Current hook coverage mismatch'}
$expectedStatuses=@{'same-path-source-present'=708;'renamed-identity-candidate'=5;'legacy-path-missing-review'=10;'audio-policy-excluded-legacy'=10;'port-only-source-review'=16}
foreach($key in $expectedStatuses.Keys){if(@($content|Where-Object mapping_status -eq $key).Count -ne $expectedStatuses[$key]){throw 'Content status count mismatch'}}
if($shop.Count -ne 35 -or @($shop|Where-Object current_native_functional_status -eq 'native-fill-4-states-empty-unsupported').Count -ne 2 -or @($shop|Where-Object current_native_functional_status -eq 'native-fill-4-states-terminal-duplicate-open').Count -ne 2 -or @($shop|Where-Object current_native_functional_status -eq 'native-fill-4-states-no-overflow-purchase-unverified').Count -ne 30 -or @($shop|Where-Object current_native_functional_status -eq 'native-fill-4-states-five-representative-purchases-other-offers-unverified').Count -ne 1 -or $casket.Count -ne 50 -or @($casket.legacy_handler|Sort-Object -Unique -CaseSensitive).Count -ne 50 -or @($casket|Where-Object current_status -ne 'disabled-release').Count){throw 'Shop/Casket route coverage mismatch'}
if(@($optional|Where-Object family -eq PaperTube).Count -ne 28 -or @($optional|Where-Object family -eq Reversivity).Count -ne 44){throw 'Optional route coverage mismatch'}
if(@($bags|Where-Object compatibility_target -eq Vanilla).Count -ne 15 -or @($bags|Where-Object compatibility_target -eq CalamityMod).Count -ne 25 -or @($bags|Where-Object compatibility_target -eq ThoriumMod).Count -ne 11){throw 'Operator offer coverage mismatch'}
$build=& git @gitArgs show "$commit`:build.txt"
if($LASTEXITCODE -ne 0 -or ($build -join "`n") -notmatch '(?m)^buildIgnore\s*=.*\btests/\*'){throw 'QA files must stay excluded from packages'}
$recipes=@(Import-Csv -Delimiter "`t" -LiteralPath (Join-Path $PSScriptRoot 'recipe-registrations.tsv'))
$recipePaths=@($recipes.current_path|Sort-Object -Unique -CaseSensitive)
$recipeKeys=@($recipes|ForEach-Object {"$($_.current_path):$($_.ordinal)"}|Sort-Object -Unique -CaseSensitive)
$lexical=@(& git @gitArgs grep -l AddRecipes $commit -- '*.cs' | ForEach-Object {$_.Substring($commit.Length+1)})
if($LASTEXITCODE -ne 0 -or $lexical.Count -ne 177 -or $recipes.Count -ne 199 -or $recipeKeys.Count -ne 199 -or $recipePaths.Count -ne 176 -or (Compare-Object @($lexical|Where-Object {$_ -ne 'Items/ThoriumCombination.cs'}|Sort-Object -CaseSensitive) $recipePaths -CaseSensitive)){throw 'Recipe registration worklist mismatch'}
if(@($recipes|Where-Object {$_.output -eq '' -or $_.output_stack -notmatch '^[1-9][0-9]*$' -or $_.register_line -notmatch '^[1-9][0-9]*$'}).Count -ne 0 -or @($recipes|Where-Object mapping_status -like 'original recipe tuple matched*').Count -ne 20 -or @($recipes|Where-Object mapping_status -like 'confirmed original mismatch*').Count -ne 3){throw 'Recipe metadata/evidence mismatch'}
Write-Output 'LEDGER_INVENTORY_PASS legacy=733 current=729 mapped_rows=749 shops=35 casket_disabled=50 optional_loot=72 legacy_bag_offers=51 recipe_sites=199; metadata consistency only, not functional QA'
