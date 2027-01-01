# Dormant Casket range proof contract. Native verification requires an isolated SP client.
$ErrorActionPreference='Stop'
$root=Join-Path $PSScriptRoot '..'
$p='Interface/DimensionalCasketRangeProof.cs'
$s=Get-Content -Raw -LiteralPath (Join-Path $root $p)
function Require([bool]$ok,[string]$message){if(-not $ok){throw $message}}
# No production caller is allowed to arm this proof until the complete feature is reviewed.
$actual=Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.cs' | Where-Object {
    $_.FullName -notmatch '[\\/]\.git[\\/]' -and $_.FullName -ne (Resolve-Path -LiteralPath (Join-Path $root $p)).Path
} | Select-String -Pattern '\bDimensionalCasketRangeProof\b'
Require ($null -eq $actual) 'Range proof unexpectedly referenced by production code'
Require ($s -match 'SHA256\.HashData\(original\)\) != PinnedUpdateIL' -and
    $s -match '857BA43773B53D977131EE105B7B08AA6764A775D048BD9DBF0E7E97E969864E') 'Exact native IL pin removed'
Require ($s -match 'return intersects \|\| \(ReferenceEquals\(current, player\) && IsOwned\);') 'Original true must remain true; false may change only for owned player'
Require ($s -match 'ReferenceEquals\(active, this\) && session\.IsValid\(\)' -and $s -match '!revoked' -and
    $s -match 'CurrentChest\(\) == chest') 'Scoped ownership proof missing'
Require ($s -notmatch 'tileRange[XY]\s*=' -and $s -notmatch '\.SetTalkNPC\(' -and
    $s -notmatch 'Main\.SetNPCShopIndex\(') 'Proof must not mutate native range/chat directly or reassert it'
Require ($s -match 'ReferenceEquals\(close, Destination\(il\[i \+ 5\]\)\)' -and
    $s -match 'ReferenceEquals\(close, Destination\(il\[i \+ 11\]\)\)' -and
    $s -match 'PlayerInteractionAnchor.*get_InUse' -and $s -match 'SetTalkNPC", 2') 'Native chest/NPC/tile-anchor closure pattern missing'
Require ($s -match '(?s)if \(candidate >= 0\)\s*return;.*if \(candidate < 0\)\s*return;.*EmitDelegate<Func<bool, Player, bool>>\(PermitRange\)') 'Absent/ambiguous range patch no longer fail closed'
foreach($event in @('IL_Player.Update','On_Player.SetTalkNPC','On_Main.SetNPCShopIndex','On_Chest.SetupShop_string_NPC','On_Chest.SetupShop_int')){
    $literal=[regex]::Escape($event)
    Require (([regex]::Matches($s,$literal+'\s*\+=').Count -eq 1) -and ([regex]::Matches($s,$literal+'\s*-=').Count -eq 1)) "Hook subscribe/unsubscribe mismatch: $event"
}
Require ($s -match '(?s)armed = false;\s*revoked = true;.*IL_Player\.Update -= Inject' -and
    $s -match '(?s)bool owns = IsOwned;\s*disposed = true;\s*DetachOnly\(\);.*session\.Cancel\(\);\s*else\s*session\.Abandon\(\);') 'Disarm before release, abandon unowned context'
Require ($s -match '(?s)void ObserveTalk.*?revoked = true;.*?orig\(self, index, fromNet\);' -and
    $s -match '(?s)void ObserveShopIndex.*?revoked = true;.*?orig\(index\);' -and
    $s -match '(?s)void ObserveNamedShop.*?revoked = true;.*?orig\(self, shopName, vendor\);' -and
    $s -match '(?s)void ObserveNumericShop.*?revoked = true;.*?orig\(self, index\);') 'Native lifecycle observers must forward original calls'
Write-Output 'CASKET_RANGE_CONTRACT_PASS dormant; exact pin, scoped predicate, native observers, paired unhook; native proof separate'
