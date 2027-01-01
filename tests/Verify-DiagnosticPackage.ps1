# Trusted-local diagnostic package verification only; never loads the mod/loader.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$ScratchRoot,
 [Parameter(Mandatory)][string]$Stage,
 [Parameter(Mandatory)][string]$SourceManifest,
 [Parameter(Mandatory)][string]$SourceManifestSha256,
 [Parameter(Mandatory)][string]$Package,
 [Parameter(Mandatory)][string]$ExpectedPackageSha256,
 [Parameter(Mandatory)][string]$ExpectedDllSha256,
 [Parameter(Mandatory)][ValidatePattern('^[A-Za-z][A-Za-z0-9_]{0,80}$')][string]$ModId,
 [Parameter(Mandatory)][string]$ModVersion,
 [Parameter(Mandatory)][string]$TmlVersion,
 [Parameter(Mandatory)][string]$ExpectedDisplayName,
 [Parameter(Mandatory)][string]$ExpectedAuthor,
 [Parameter(Mandatory)][ValidatePattern('^stage/[A-Za-z][A-Za-z0-9_]{0,80}$')][string]$ExpectedModSource,
 [string[]]$ExpectedWeakReferences=@(),
 [string[]]$ExpectedSortAfter=@(),
 [string]$ExpectedHomepage='',
 [int]$ExpectedSources=729,
 [int]$ExpectedSprites=839,
 [int]$ExpectedLocalization=2,
 [switch]$NegativeHeaderChecks
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Check([bool]$Ok,[string]$Reason){if(-not $Ok){throw $Reason}}
function Sha([byte[]]$Data){[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Data))}
function SafePath([string]$Path,[bool]$Container){
 $full=[IO.Path]::GetFullPath($Path)
 Check ($full.StartsWith($root+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)-or $full -ceq $root) 'Path outside scratch'
 $volume=[IO.Path]::GetPathRoot($full)
 Check (-not $full.StartsWith('\\') -and ([IO.DriveInfo]::new($volume)).DriveType -eq [IO.DriveType]::Fixed) 'Only fixed local volume paths'
 $current=$volume
 $parts=@([IO.Path]::GetRelativePath($volume,$full).Split([IO.Path]::DirectorySeparatorChar)|Where-Object {$_ -ne '.'})
 foreach($part in $parts){
 $current=Join-Path $current $part
 $item=Get-Item -LiteralPath $current -Force
 Check (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) 'Reparse path refused'
 }
 Check ([bool]$item.PSIsContainer -eq $Container) 'Unexpected path type'
 return $full
}
$root=[IO.Path]::GetFullPath($ScratchRoot).TrimEnd('\')
Check ($root -ne [IO.Path]::GetPathRoot($root).TrimEnd('\')) 'Scratch root cannot be volume root'
$null=SafePath $root $true
$Stage=SafePath $Stage $true
$SourceManifest=SafePath $SourceManifest $false
$Package=SafePath $Package $false
$limit=64MB
Check ((Get-Item -LiteralPath $Package).Length -le $limit) 'Package size bound'
Check ((Get-Item -LiteralPath $SourceManifest).Length -le 8MB) 'Manifest size bound'
Check ((Get-FileHash -LiteralPath $SourceManifest).Hash -ieq $SourceManifestSha256) 'Manifest hash'
Check ($ExpectedModSource -ceq "stage/$ModId" -and $Stage -ceq (Join-Path $root "runtime\stage\$ModId")) 'Expected detached stage/identity path mismatch'
$rows=@(Import-Csv -LiteralPath $SourceManifest -Delimiter "`t" -Header git,sha,bytes,path)
Check ($rows.Count -gt 0 -and $rows.Count -le 10000) 'Source manifest count bound'
$expected=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
$names=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$counts=@{cs=0;png=0;hjson=0;txt=0}
$productionRoots=@('Achievements','Buffs','Dusts','ExternalHelpers','Interface','Items','Localization','Mounts','NPCs','Prefixes','Projectiles','References','Tiles')
$rootFiles=@("$ModId.cs",'AlchemistNPCRebornPlayer.cs','AlchemistNPCRebornWorld.cs','ModConfig.cs','ReversivityCoinTier1Data.cs','ReversivityCoinTier2Data.cs','ReversivityCoinTier3Data.cs','ReversivityCoinTier4Data.cs','ReversivityCoinTier5Data.cs','ReversivityCoinTier6Data.cs','StarPrice.cs','TeleportSystem.cs','build.txt','description.txt','Changelog.txt','icon.png','icon_small.png')
function CheckManifestName([string]$name){
 Check ($name -match '^[A-Za-z0-9_ .()+/-]+$' -and $name -notmatch '(^/|//|[. ](/|$))') 'Unsafe manifest name'
 $parts=@($name.Split('/'))
 foreach($part in $parts){
 Check (-not $part.StartsWith('.') -and $part -notmatch '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)' -and $part -notin @('tests','Sounds','artifacts','bin','obj','packages','build','docs','qa','coverage','IDE','Properties')) 'Excluded or reserved path component'
 }
 if($parts.Count -eq 1){Check ($parts[0] -cin $rootFiles) 'Unapproved root file'}
 else {Check ($parts[0] -cin $productionRoots) 'Unapproved production namespace'}
}
if($NegativeHeaderChecks){
 foreach($badName in @('tests/foo.cs','Sounds/foo.png','artifacts/foo.hjson','.git/foo.cs','Items/tests/Test.cs','Items/.secret.cs','Items/AUX.cs','Items/CON/image.png','Private.cs','Other/Foo.cs','Items/../Foo.cs','Items/foo./x.png')){
 $failed=$false;try{CheckManifestName $badName}catch{$failed=$true};Check $failed 'Invalid synthetic manifest name accepted'
 }
 CheckManifestName 'Items/Vanilla/Foo.cs'
 CheckManifestName "$ModId.cs"
}
foreach($a in $rows){
 CheckManifestName $a.path
 Check ($names.Add($a.path)) 'Duplicate manifest name'
 Check ($a.sha -match '^[A-Fa-f0-9]{64}$' -and $a.git -match '^[A-Fa-f0-9]{40}$') 'Invalid source hash'
 $local=SafePath (Join-Path $Stage $a.path) $false
 $extension=[IO.Path]::GetExtension($a.path)
 if($a.path -ceq 'build.txt'){continue} # Diagnostic stage-only metadata modification; Info checked independently.
 Check ($extension -cin @('.cs','.png','.hjson','.txt')) 'Unapproved asset extension'
 if($extension -ceq '.txt'){Check ($a.path -cin @('description.txt','Changelog.txt')) 'Unapproved text file'}
 Check ([long]$a.bytes -ge 0 -and [long]$a.bytes -le 16MB -and (Get-Item -LiteralPath $local).Length -eq [long]$a.bytes -and (Get-FileHash -LiteralPath $local).Hash -ieq $a.sha) 'Stage source blob changed'
 $counts[$extension.TrimStart('.') ]++
 $name=$a.path
 if($extension -ceq '.png' -and $name -cnotin @('icon.png','icon_small.png')){$name=$name.Substring(0,$name.Length-4)+'.rawimg'}
 $expected.Add($name,$a)
}
Check ($counts.cs -eq $ExpectedSources -and $counts.png -eq $ExpectedSprites -and $counts.hjson -eq $ExpectedLocalization -and $counts.txt -eq 2) 'Expected stage category mismatch'
Check ($names.Contains('build.txt') -and $names.Add("$ModId.dll")) 'Expected build metadata or DLL missing'
$seenStage=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$pending=[Collections.Generic.Stack[string]]::new()
$pending.Push($Stage)
while($pending.Count -gt 0){
 $directory=SafePath ($pending.Pop()) $true
 foreach($item in Get-ChildItem -LiteralPath $directory -Force){
 Check (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) 'Stage reparse refused before descent'
 if($item.PSIsContainer){$pending.Push($item.FullName)}
 else{
 $name=[IO.Path]::GetRelativePath($Stage,$item.FullName).Replace('\','/')
 Check ($names.Contains($name) -and $seenStage.Add($name)) 'Unexpected or duplicate staged file'
 }
 }
}
Check ($seenStage.Count -eq $names.Count) 'Missing staged file'
Check ((Get-FileHash -LiteralPath (SafePath (Join-Path $Stage "$ModId.dll") $false)).Hash -ieq $ExpectedDllSha256) 'Staged DLL hash mismatch'
$expected.Add('Info',$null);$expected.Add("$ModId.dll",$null)
function ReadHeader([byte[]]$bytes){
 Check ($bytes.Length -ge 300) 'Header truncated'
 $ms=[IO.MemoryStream]::new($bytes);$br=[IO.BinaryReader]::new($ms)
 try{
 Check ([Text.Encoding]::ASCII.GetString($br.ReadBytes(4)) -ceq 'TMOD') 'Header magic'
 Check ($br.ReadString() -ceq $TmlVersion) 'Header version'
 $sha=$br.ReadBytes(20);$null=$br.ReadBytes(256);$len=$br.ReadInt32();$start=[int]$ms.Position
 Check ($len -ge 0 -and $len -eq $ms.Length-$start) 'Header byte count'
 $alg=[Security.Cryptography.SHA1]::Create()
 try{$actual=$alg.ComputeHash($bytes,$start,$len)}finally{$alg.Dispose()}
 Check ([Convert]::ToHexString($actual) -ceq [Convert]::ToHexString($sha)) 'Header data hash'
 Check ($br.ReadString() -ceq $ModId -and $br.ReadString() -ceq $ModVersion) 'Package ID/version'
 $n=$br.ReadInt32();Check ($n -eq $expected.Count -and $n -le 10000) 'Package entry count'
 $entries=@(for($i=0;$i -lt $n;$i++){[pscustomobject]@{name=$br.ReadString();length=$br.ReadInt32();stored=$br.ReadInt32()}})
 return @{entries=$entries;offset=[int]$ms.Position}
 }finally{$br.Dispose();$ms.Dispose()}
}
$packageBytes=[IO.File]::ReadAllBytes($Package)
Check ((Sha $packageBytes) -ieq $ExpectedPackageSha256) 'Unexpected package SHA256'
$head=ReadHeader $packageBytes
function CheckEntry($entry,$seenNames,[long]$remaining){
 Check ($seenNames.Add($entry.name) -and $expected.ContainsKey($entry.name)) 'Unexpected or duplicate entry'
 Check ($entry.length -ge 0 -and $entry.length -le 16MB -and $entry.stored -ge 0 -and $entry.stored -le $entry.length -and $entry.stored -le $remaining) 'Invalid entry bounds'
}
if($NegativeHeaderChecks){
 foreach($i in @(0,($packageBytes.Length-1))){ $wrong=[byte[]]$packageBytes.Clone();$wrong[$i]=$wrong[$i] -bxor 1;$failed=$false;try{$null=ReadHeader $wrong}catch{$failed=$true};Check $failed 'Corrupted header/data accepted'}
 $failed=$false;try{$null=ReadHeader ([byte[]]$packageBytes[0..100])}catch{$failed=$true};Check $failed 'Truncated header accepted'
}
if($NegativeHeaderChecks){
 foreach($bad in @(
 @{name='../Info';length=1;stored=1},
 @{name='Sounds/a.ogg';length=1;stored=1},
 @{name='Info';length=-1;stored=0},
 @{name='Info';length=1;stored=2},
 @{name='Info';length=17MB;stored=1},
 @{name='Info';length=2;stored=2}
 )){
 $testSeen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 $failed=$false;try{CheckEntry $bad $testSeen 1}catch{$failed=$true};Check $failed 'Invalid synthetic entry accepted'
 }
 $testSeen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 CheckEntry @{name='Info';length=1;stored=1} $testSeen 1
 $failed=$false;try{CheckEntry @{name='Info';length=1;stored=1} $testSeen 1}catch{$failed=$true};Check $failed 'Duplicate synthetic entry accepted'
}
Add-Type -AssemblyName System.Drawing.Common
$seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$manifest=[Collections.Generic.List[object]]::new()
$stream=[IO.MemoryStream]::new($packageBytes);$reader=[IO.BinaryReader]::new($stream);$stream.Position=$head.offset
$exact=0;$raw=0;$pixels=[long]0;$info=$null
try{
 foreach($entry in $head.entries){
 CheckEntry $entry $seen ($stream.Length-$stream.Position)

 $data=$reader.ReadBytes($entry.stored)
 if($entry.stored -lt $entry.length){
 $mem=[IO.MemoryStream]::new($data);$ds=[IO.Compression.DeflateStream]::new($mem,[IO.Compression.CompressionMode]::Decompress)
 try{$un=[byte[]]::new($entry.length);$read=0;while($read -lt $un.Length){$k=$ds.Read($un,$read,$un.Length-$read);Check ($k -gt 0) 'Truncated deflate';$read+=$k};Check ($ds.ReadByte() -eq -1) 'Extra decompressed data';$data=$un}finally{$ds.Dispose();$mem.Dispose()}
 }
 $hash=Sha $data;$manifest.Add([pscustomobject]@{name=$entry.name;bytes=$entry.length;sha256=$hash})
 if($entry.name -ceq 'Info'){$info=$data;continue}
 if($entry.name -ceq "$ModId.dll"){Check ($hash -ieq $ExpectedDllSha256) 'Compiled DLL hash mismatch';$exact++;continue}
 $a=$expected[$entry.name]
 if($entry.name.EndsWith('.rawimg',[StringComparison]::Ordinal)){
 $img=[Drawing.Bitmap]::new((SafePath (Join-Path $Stage $a.path) $false))
 try{$w=$img.Width;$h=$img.Height;$px=[long]$w*$h
 Check ($px -le 4MB -and $data.Length -eq 12+4*$px -and [BitConverter]::ToInt32($data,0) -eq 1 -and [BitConverter]::ToInt32($data,4) -eq $w -and [BitConverter]::ToInt32($data,8) -eq $h) 'Raw image dimensions'
 for($y=0;$y -lt $h;$y++){for($x=0;$x -lt $w;$x++){$c=$img.GetPixel($x,$y);$p=12+4*($y*$w+$x);if($data[$p+3] -ne $c.A -or ($c.A -eq 0 -and ($data[$p] -bor $data[$p+1] -bor $data[$p+2])) -or ($c.A -ne 0 -and ($data[$p] -ne $c.R -or $data[$p+1] -ne $c.G -or $data[$p+2] -ne $c.B))){throw 'Raw image pixel mismatch'}}}
 $pixels+=$px;$raw++}finally{$img.Dispose()}
 }else{Check ($hash -ieq $a.sha) 'Packaged exact blob mismatch';$exact++}
 }
 Check ($stream.Position -eq $stream.Length -and $seen.Count -eq $expected.Count -and $null -ne $info) 'Package incomplete or trailing data'
}finally{$reader.Dispose();$stream.Dispose()}
$ims=[IO.MemoryStream]::new($info);$ib=[IO.BinaryReader]::new($ims);$props=[ordered]@{}
try{
 while(($tag=$ib.ReadString()) -cne ''){
 Check (-not $props.Contains($tag)) 'Duplicate Info tag'
 switch -CaseSensitive ($tag){
 {$_ -cin @('weakReferences','sortAfter')}{$vals=@();while(($v=$ib.ReadString()) -cne ''){Check ($vals.Count -lt 100) 'Info list bound';$vals+=$v};$props[$tag]=$vals;break}
 {$_ -cin @('author','version','displayName','description','homepage','modSource','buildVersion')}{$props[$tag]=$ib.ReadString();break}
 {$_ -cin @('noCompile','!hideCode','!hideResources','includeSource')}{$props[$tag]=$true;break}
 default{throw 'Unexpected Info tag'}
 }
 }
 Check ($ims.Position -eq $ims.Length) 'Trailing Info data'
}finally{$ib.Dispose();$ims.Dispose()}
Check ($props['modSource'] -ceq $ExpectedModSource -and $props['version'] -ceq $ModVersion -and $props['buildVersion'] -ceq $TmlVersion -and $props['displayName'] -ceq $ExpectedDisplayName -and $props['author'] -ceq $ExpectedAuthor) 'Info identity mismatch'
foreach($flag in @('noCompile','!hideCode','!hideResources','includeSource')){Check ($props[$flag] -eq $true) 'Diagnostic Info flag missing'}
Check ((@($props['weakReferences']) -join "`0") -ceq ($ExpectedWeakReferences -join "`0") -and (@($props['sortAfter']) -join "`0") -ceq ($ExpectedSortAfter -join "`0")) 'Optional mod metadata mismatch'
Check ([string]$props['homepage'] -ceq $ExpectedHomepage) 'Homepage mismatch'
$desc=(Get-Content -LiteralPath (SafePath (Join-Path $Stage 'description.txt') $false) -Raw).Replace("`r`n","`n")
Check ([string]$props['description'] -ceq $desc) 'Description mismatch'
foreach($v in $props.Values){$str=("$v" -replace 'https?://[^\s]+','URL');Check ($str -notmatch '(?i)(?<![a-z])[a-z]:[\\/]|C:\\Users|AppData|/home/|/Users/|\.pdb(?:$|\s)|eacPath') 'Nonportable Info path'}
# No raw source, media bytes, description or external path in returned receipt.
[pscustomobject]@{status='PASS';packageSha256=(Sha $packageBytes);entries=$seen.Count;exact=$exact;rawImages=$raw;pixels=$pixels;modId=$ModId;version=$ModVersion;tmlVersion=$TmlVersion;modSource=$ExpectedModSource;negativeHeaderChecks=if($NegativeHeaderChecks){3}else{0};negativeEntryChecks=if($NegativeHeaderChecks){7}else{0};negativeNameChecks=if($NegativeHeaderChecks){12}else{0};manifest=$manifest.ToArray()}