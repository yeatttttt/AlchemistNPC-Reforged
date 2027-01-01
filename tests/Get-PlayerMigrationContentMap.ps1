# Read PE metadata only; no Assembly.Load, no mod/loader execution.
[CmdletBinding()]
param(
 [Parameter(Mandatory)][string]$ScratchRoot,
 [Parameter(Mandatory)][string]$AssemblyCopy,
 [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$ExpectedSha256,
 [Parameter(Mandatory)][ValidateSet('AlchemistNPCRebornAgain','AlchemistNPCReforged')][string]$ExpectedModId
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
function Check([bool]$ok,[string]$why){if(!$ok){throw $why}}
function LocalPath([string]$path,[bool]$directory){
 $f=[IO.Path]::GetFullPath($path);$volume=[IO.Path]::GetPathRoot($f)
 Check (-not $f.StartsWith('\\') -and ([IO.DriveInfo]::new($volume)).DriveType -eq [IO.DriveType]::Fixed) 'Only fixed local volume paths'
 $parts=@([IO.Path]::GetRelativePath($volume,$f).Split([IO.Path]::DirectorySeparatorChar)|Where-Object {$_ -ne '.'})
 Check ($parts.Count -gt 0) 'Volume root not allowed'
 $current=$volume;foreach($part in $parts){$current=Join-Path $current $part;$item=Get-Item -LiteralPath $current -Force;Check (-not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) 'Reparse path refused'}
 Check ([bool]$item.PSIsContainer -eq $directory) 'Unexpected path type'
 $f
}
$root=LocalPath $ScratchRoot $true
$full=[IO.Path]::GetFullPath($AssemblyCopy)
Check ($full.StartsWith($root+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) 'Assembly outside explicit scratch'
$p=LocalPath $full $false
Check ([IO.Path]::GetFileName($p) -ceq "$ExpectedModId.dll") 'Unexpected assembly file'
$file=[IO.FileStream]::new($p,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
try{
 $length=$file.Length;Check ($length -gt 0 -and $length -le 16MB) 'Assembly size bound'
 $bytes=[byte[]]::new([int]$length);$pos=0
 while($pos -lt $bytes.Length){$n=$file.Read($bytes,$pos,$bytes.Length-$pos);Check ($n -gt 0) 'Assembly shortened during bounded read';$pos+=$n}
 Check ($file.ReadByte() -eq -1 -and $file.Length -eq $length) 'Assembly grew during bounded read'
}finally{$file.Dispose()}
Check ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)) -ieq $ExpectedSha256) 'Assembly SHA mismatch'
Add-Type -AssemblyName System.Reflection.Metadata
$stream=[IO.MemoryStream]::new($bytes,$false)
$reader=[System.Reflection.PortableExecutable.PEReader]::new($stream)
try{
 $meta=[System.Reflection.Metadata.PEReaderExtensions]::GetMetadataReader($reader)
 Check ($meta.IsAssembly -and $meta.GetString($meta.GetAssemblyDefinition().Name) -ceq $ExpectedModId) 'Unexpected assembly identity'
 $defs=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
 foreach($h in $meta.TypeDefinitions){
 $d=$meta.GetTypeDefinition($h);$name=$meta.GetString($d.Name);$ns=$meta.GetString($d.Namespace)
 # Ignore compiler-generated nested definitions; named content is a top-level class.
 if(-not $d.GetDeclaringType().IsNil){continue}
 $key="$ns.$name";Check (-not $defs.ContainsKey($key)) 'Duplicate type definition';$defs.Add($key,$d)
 }
 function Parent($d){
 $b=$d.BaseType;if($b.IsNil){return ''}
 if($b.Kind -eq 'TypeReference'){$v=$meta.GetTypeReference([System.Reflection.Metadata.TypeReferenceHandle]$b)}
 elseif($b.Kind -eq 'TypeDefinition'){$v=$meta.GetTypeDefinition([System.Reflection.Metadata.TypeDefinitionHandle]$b)}
 else{return ''}
 $meta.GetString($v.Namespace)+'.'+$meta.GetString($v.Name)
 }
 $rows=[Collections.Generic.List[string]]::new()
 foreach($key in $defs.Keys){
 $d=$defs[$key];if($d.Attributes -band [Reflection.TypeAttributes]::Abstract){continue}
 $base=Parent $d;$seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
 while($defs.ContainsKey($base)){Check ($seen.Add($base)) 'Cyclic inheritance';$base=Parent $defs[$base]}
 if($base -match '^Terraria\.ModLoader\.(ModItem|ModBuff|ModPrefix)$'){
 $kind=$Matches[1];$name=$meta.GetString($d.Name)
 if($name -cin @('CalamityCombination','HeartAttackPotion','MateriaTransmutatorMK2','ThoriumCombination','CalamityComb','ThoriumComb','InvalidPrefix')){continue}
 Check ($kind -ne 'ModPrefix' -and $name -match '^[A-Za-z_][A-Za-z0-9_]*$') 'Unsupported typed name'
 $rows.Add("$kind`t$name")
 }elseif($base -ceq 'Terraria.ModLoader.ModPlayer' -and $meta.GetString($d.Name) -ceq 'AlchemistNPCRebornPlayer'){$rows.Add("ModPlayer`tAlchemistNPCRebornPlayer")}
 }
 $sorted=@($rows|Sort-Object -CaseSensitive -Unique)
 Check ($sorted.Count -eq $rows.Count -and $sorted -ccontains "ModPlayer`tAlchemistNPCRebornPlayer") 'Duplicate or missing typed player map'
 $sorted
}finally{$reader.Dispose();$stream.Dispose()}