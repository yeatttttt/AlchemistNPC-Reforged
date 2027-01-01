# Offline copy-only migration preview. Default is dry-run: no output files or directories.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$ScratchRoot,
 [Parameter(Mandatory)][string]$SidecarCopy,
 [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSidecarSha256,
 [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedPlayerSha256,
 [Parameter(Mandatory)][string]$TargetContentMap,
 [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedTargetMapSha256,
 [Parameter(Mandatory)][ValidateSet('2026.10.3.1')][string]$DeclaredSourceFormat,
 [ValidatePattern('^[A-Za-z0-9_-]{1,60}$')][string]$OutputName='migrated-player',
 [switch]$WriteCopy,
 [switch]$SyntheticFixture
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Check([bool]$ok,[string]$message){if(!$ok){throw $message}}
function LocalPath([string]$path,[bool]$directory){
 $f=[IO.Path]::GetFullPath($path);$volume=[IO.Path]::GetPathRoot($f)
 Check (-not $f.StartsWith('\\') -and ([IO.DriveInfo]::new($volume)).DriveType -eq [IO.DriveType]::Fixed) 'Only fixed local volume paths'
 $current=$volume
 $parts=@([IO.Path]::GetRelativePath($volume,$f).Split([IO.Path]::DirectorySeparatorChar)|Where-Object {$_ -ne '.'})
 Check ($parts.Count -gt 0) 'Volume root not allowed'
 foreach($piece in $parts){$current=Join-Path $current $piece;$item=Get-Item -LiteralPath $current -Force;Check (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) 'Reparse path refused'}
 Check ([bool]$item.PSIsContainer -eq $directory) 'Unexpected path type'
 return $f
}
function Contained([string]$p,[bool]$dir){$full=[IO.Path]::GetFullPath($p);Check ($full.StartsWith($root+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) 'Input outside explicit scratch';LocalPath $full $dir}
function Hash([byte[]]$bytes){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))}
function ReadBoundedBytes([string]$p,[long]$limit){
 $file=[IO.FileStream]::new((LocalPath $p $false),[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 try{
 $length=$file.Length;Check ($length -ge 0 -and $length -le $limit) 'File size bound'
 $bytes=[byte[]]::new([int]$length);$pos=0
 while($pos -lt $bytes.Length){$n=$file.Read($bytes,$pos,$bytes.Length-$pos);Check ($n -gt 0) 'Input shortened during bounded read';$pos+=$n}
 Check ($file.ReadByte() -eq -1 -and $file.Length -eq $length) 'Input grew during bounded read'
 return ,$bytes
 }finally{$file.Dispose()}
}
function ReadBounded([string]$p,[long]$limit,[string]$expected){$bytes=ReadBoundedBytes $p $limit;Check ((Hash $bytes) -ieq $expected) 'Input hash changed';return ,$bytes}
function NewFile([string]$p,[byte[]]$bytes){$file=[IO.FileStream]::new($p,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None);try{$file.Write($bytes,0,$bytes.Length);$file.Flush($true)}finally{$file.Dispose()}}
$root=LocalPath $ScratchRoot $true
# Accept detached copies only under a dedicated input subdirectory, never a profile.
$input=Contained (Join-Path $root 'input') $true
$sideFull=[IO.Path]::GetFullPath($SidecarCopy)
Check ([IO.Path]::GetExtension($sideFull) -ceq '.tplr') '.twld/world and other file formats are unsupported; use a new world'
Check ([IO.Path]::GetDirectoryName($sideFull) -ceq $input) 'Use an explicit detached input copy'
$side=Contained $sideFull $false
$player=Contained ([IO.Path]::ChangeExtension($side,'.plr')) $false
$base=[IO.Path]::GetFileNameWithoutExtension($side)
Check ($base -match '^[A-Za-z0-9_-]{1,80}$' -and $base -notmatch '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') 'Unsupported player copy filename'
$targetMap=Contained $TargetContentMap $false
$oldMap=LocalPath (Join-Path $PSScriptRoot 'PlayerCopyMigration/old-content-map.tsv') $false
$oldHash='736AEF4445D4CF859FFEFEC056C7AB8B8E19BE8A3012FEB6FC6C7D9BBC3DA9AA'
$oldRaw=ReadBoundedBytes $oldMap 1MB
$oldEncoding=[Text.UTF8Encoding]::new($false,$true)
$oldBytes=$oldEncoding.GetBytes($oldEncoding.GetString($oldRaw).Replace("`r`n","`n"))
Check ((Hash $oldBytes) -ieq $oldHash) 'Old content map changed'
$targetBytes=ReadBounded $targetMap 1MB $ExpectedTargetMapSha256
$sideBytes=ReadBounded $side 32MB $ExpectedSidecarSha256
$playerBytes=ReadBounded $player 32MB $ExpectedPlayerSha256
Check ($playerBytes.Length -gt 0) 'Empty companion player file'
$encoding=[Text.UTF8Encoding]::new($false,$true)
$oldNames=$encoding.GetString($oldBytes).TrimEnd("`r","`n").Split("`n")|ForEach-Object {$_.TrimEnd("`r")}
$targetNames=$encoding.GetString($targetBytes).TrimEnd("`r","`n").Split("`n")|ForEach-Object {$_.TrimEnd("`r")}
if(-not ('ReforgedMigration.PlayerSidecar' -as [type])){
 Add-Type -TypeDefinition (Get-Content -Raw -LiteralPath (LocalPath (Join-Path $PSScriptRoot 'PlayerCopyMigration/Migration.cs.txt') $false))
}
$result=[ReforgedMigration.PlayerSidecar]::ConvertCopy($sideBytes,[string[]]$oldNames,[string[]]$targetNames,$DeclaredSourceFormat)
$receipt=[ordered]@{
 status=if($result.AlreadyNew){'AlreadyNew'}else{'PreviewOnly'};
 dryRun=(-not $WriteCopy);
 declaredSourceFormat=$DeclaredSourceFormat;
 oldIdentity=[ReforgedMigration.PlayerSidecar]::OldId;
 targetIdentity=[ReforgedMigration.PlayerSidecar]::NewId;
 sourceSidecarSha256=(Hash $sideBytes);
 sourcePlayerSha256=(Hash $playerBytes);
 migratedSidecarSha256=(Hash $result.Bytes);
 targetMapSha256=(Hash $targetBytes);
 changedFields=@($result.Changes);
 originalUnchangedAtRecheck=$false;
}
# Recheck both original detached copies before any successful receipt.
$null=ReadBounded $side 32MB $ExpectedSidecarSha256
$null=ReadBounded $player 32MB $ExpectedPlayerSha256
$receipt.originalUnchangedAtRecheck=$true
# Dry-run and idempotent target inputs never create output.
if(-not $WriteCopy -or $result.AlreadyNew){[pscustomobject]$receipt;return}
Check ($SyntheticFixture -and $playerBytes.Length -eq 6 -and (Hash $playerBytes) -eq (Hash ([byte[]](17,31,97,5,0,8)))) 'Preview write is restricted to the fictional fixture companion; real copy output awaits target/native validation'
$final=Join-Path $root $OutputName
Check (-not (Test-Path -LiteralPath $final)) 'Output already exists; no overwrite'
Check ($OutputName -notin @('input','runtime','profile','tmp','Players','Worlds','Steam','backup') -and $OutputName -notmatch '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') 'Reserved output name'
$staging=Join-Path $root ('.migration-'+[Guid]::NewGuid().ToString('N'))
Check (-not (Test-Path -LiteralPath $staging)) 'Temporary output exists'
$null=New-Item -ItemType Directory -Path $staging
$null=Contained $staging $true
$null=New-Item -ItemType Directory -Path (Join-Path $staging 'player')
$null=New-Item -ItemType Directory -Path (Join-Path $staging 'backup')
NewFile (Join-Path $staging "player/$base.plr") $playerBytes
NewFile (Join-Path $staging "player/$base.tplr") $result.Bytes
NewFile (Join-Path $staging "backup/$base.plr") $playerBytes
NewFile (Join-Path $staging "backup/$base.tplr") $sideBytes
$null=ReadBounded $side 32MB $ExpectedSidecarSha256
$null=ReadBounded $player 32MB $ExpectedPlayerSha256
$receipt.status='CopyCreated'
NewFile (Join-Path $staging 'migration-receipt.json') ($encoding.GetBytes(($receipt|ConvertTo-Json -Depth 5)))
# Same-volume atomic directory rename; destination must not exist. No deletion on failure.
[IO.Directory]::Move($staging,$final)
[pscustomobject]$receipt