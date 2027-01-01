# Narrow source contract for the two fixed-count platinum rewards.
$ErrorActionPreference = 'Stop'
$cases = @{ 'BillCipherBag.cs'=10; 'KnucklesBag.cs'=25 }
foreach($case in $cases.GetEnumerator()) {
    $text = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot ("../Items/Misc/" + $case.Key))
    $rules = [regex]::Matches($text, 'ItemDropRule\.Common\(ItemID\.PlatinumCoin,\s*([^)]*)\)')
    if($rules.Count -ne 1){ throw "Expected exactly one platinum rule: $($case.Key)" }
    $expected = "chanceDenominator: 1, minimumDropped: $($case.Value), maximumDropped: $($case.Value)"
    if($rules[0].Groups[1].Value -ne $expected){ throw "Unexpected coin rule: $($case.Key)" }
}
Write-Output 'PASS exact guaranteed coin source contracts (10 Bill, 25 Knuckles)'