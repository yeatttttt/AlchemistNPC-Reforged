# Local-only exact Git source compilation. No network restore, package or mod assembly output.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$ExpectedCommit,
    [Parameter(Mandatory)][string]$DotnetHost,
    [Parameter(Mandatory)][ValidatePattern('^10\.\d+\.\d+$')][string]$SdkVersion,
    [Parameter(Mandatory)][string]$TmlRoot,
    [Parameter(Mandatory)][string]$Net80ReferenceAssembly,
    [Parameter(Mandatory)][string]$CalamityReference
)
$ErrorActionPreference='Stop'
$utf8=[Text.UTF8Encoding]::new($false)
function Require-LocalPath([string]$path,[bool]$directory){
    $full=[IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($path))
    if($full.StartsWith('\\') -or ([IO.DriveInfo]::new([IO.Path]::GetPathRoot($full))).DriveType -ne [IO.DriveType]::Fixed){throw 'Only local fixed-volume inputs are accepted.'}
    # Walk from the volume root, rejecting links/junctions before touching child components.
    $volume=[IO.Path]::GetPathRoot($full);$current=$volume
    $parts=@([IO.Path]::GetRelativePath($volume,$full).Split([IO.Path]::DirectorySeparatorChar) | Where-Object {$_ -ne '.'})
    foreach($part in $parts){
        $current=Join-Path $current $part
        if(!(Test-Path -LiteralPath $current)){throw "Required local file or directory not found: $current"}
        $item=Get-Item -LiteralPath $current -Force -ErrorAction Stop
        if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Reparse path refused: $current"}
    }
    if(!(Test-Path -LiteralPath $full -PathType $(if($directory){'Container'}else{'Leaf'}))){throw "Required local input has wrong type: $full"}
    return $full
}
function Require-NoReparseTree([string]$path){
    $safe=Require-LocalPath $path $true
    $pending=[System.Collections.Generic.Stack[string]]::new();$pending.Push($safe)
    while($pending.Count -gt 0){
        $current=$pending.Pop()
        foreach($item in Get-ChildItem -LiteralPath $current -Force -ErrorAction Stop){
            if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Reparse descendant refused: $($item.FullName)"}
            if($item.PSIsContainer){$pending.Push($item.FullName)}
        }
    }
}
$root=Require-LocalPath (Join-Path $PSScriptRoot '..') $true
$git=(Get-Command git -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$git=Require-LocalPath $git $false
$gitArgs=@('-c',"safe.directory=$($root.Replace('\','/'))",'-c','core.fsmonitor=false','-C',$root)
function Invoke-LocalDotnet([string[]]$arguments){
    & $DotnetHost @arguments
    if($LASTEXITCODE -ne 0){throw "Local .NET step failed (exit $LASTEXITCODE)."}
}
$commit=(& $git @gitArgs rev-parse HEAD)
if($LASTEXITCODE -ne 0 -or $commit -cne $ExpectedCommit.ToLowerInvariant()){throw 'Checkout is not the expected exact commit.'}
$status=@(& $git @gitArgs status --porcelain --untracked-files=normal)
if($LASTEXITCODE -ne 0 -or $status.Count -ne 0){throw 'Source gate requires a clean checkout.'}
$tree=@(& $git @gitArgs -c core.quotepath=false ls-tree -r --full-tree $commit)
if($LASTEXITCODE -ne 0){throw 'Unable to enumerate exact Git tree.'}
$entries=@{}
foreach($line in $tree){
    if($line -cnotmatch '^([0-9]{6}) (blob|commit) ([0-9a-f]{40})\t(.*)$'){throw 'Unexpected Git tree record.'}
    $mode=$Matches[1];$type=$Matches[2];$sha=$Matches[3];$name=$Matches[4]
    if($name -match '\.cs$' -and $name -notmatch '^tests/' -or $name -in @('tests/Compile-Source.ps1','tests/SourceCompileProbe/Probe.csproj','tests/SourceCompileProbe/Program.cs.txt')){
        if($type -ne 'blob' -or $mode -notin @('100644','100755') -or $name -cnotmatch '^[A-Za-z0-9_./ -]+$' -or $name -match '(^|/)\.\.?(/|$)' -or $name.StartsWith('/') -or $entries.ContainsKey($name)){throw 'Unsafe or duplicated committed source path.'}
        $entries[$name]=$sha
    }
}
$sources=@($entries.Keys | Where-Object {$_ -match '\.cs$' -and $_ -notmatch '^tests/'} | Sort-Object -CaseSensitive)
if($sources.Count -eq 0){throw 'No tracked production source.'}
foreach($name in @('tests/Compile-Source.ps1','tests/SourceCompileProbe/Probe.csproj','tests/SourceCompileProbe/Program.cs.txt')){if(!$entries.ContainsKey($name)){throw 'Committed gate inputs missing.'}}
$DotnetHost=Require-LocalPath $DotnetHost $false
$TmlRoot=Require-LocalPath $TmlRoot $true
$Net80ReferenceAssembly=Require-LocalPath $Net80ReferenceAssembly $false
$CalamityReference=Require-LocalPath $CalamityReference $false
$tmlDll=Require-LocalPath (Join-Path $TmlRoot 'tModLoader.dll') $false
$libraries=Require-LocalPath (Join-Path $TmlRoot 'Libraries') $true
$net80Relative=[IO.Path]::GetRelativePath($libraries,$Net80ReferenceAssembly)
if([IO.Path]::IsPathRooted($net80Relative) -or $net80Relative -eq '..' -or $net80Relative.StartsWith('..'+[IO.Path]::DirectorySeparatorChar) -or [IO.Path]::GetFileName($Net80ReferenceAssembly) -ne 'Basic.Reference.Assemblies.Net80.dll'){throw 'Net80 helper must be the local tML Libraries reference helper.'}
Require-NoReparseTree $libraries
$roslyn=Require-LocalPath (Join-Path (Split-Path -Parent $DotnetHost) "sdk/$SdkVersion/Roslyn/bincore") $true
$null=Require-LocalPath (Join-Path $roslyn 'Microsoft.CodeAnalysis.dll') $false
$null=Require-LocalPath (Join-Path $roslyn 'Microsoft.CodeAnalysis.CSharp.dll') $false
$parent=Require-LocalPath ([IO.Path]::GetTempPath()) $true
$name='anr-source-compile-'+[Guid]::NewGuid().ToString('N');$scratch=Join-Path $parent $name
if(Test-Path -LiteralPath $scratch){throw 'Scratch path already exists.'}
$envNames=@('DOTNET_CLI_HOME','DOTNET_NOLOGO','DOTNET_SKIP_FIRST_TIME_EXPERIENCE','DOTNET_CLI_TELEMETRY_OPTOUT','DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE','DOTNET_MULTILEVEL_LOOKUP','DOTNET_GENERATE_ASPNET_CERTIFICATE','NUGET_PACKAGES','NUGET_HTTP_CACHE_PATH','NUGET_PLUGINS_CACHE_PATH','NUGET_SCRATCH','MSBUILDDISABLENODEREUSE','TEMP','TMP','TMPDIR')
$saved=@{};foreach($n in $envNames){$saved[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
$entered=$false;$created=$false
function Read-BlobHeader($stream){
    $bytes=[System.Collections.Generic.List[byte]]::new()
    while($bytes.Count -lt 128){$value=$stream.ReadByte();if($value -lt 0){throw 'Unexpected Git blob stream EOF.'};if($value -eq 10){return [Text.Encoding]::ASCII.GetString($bytes.ToArray())};$bytes.Add([byte]$value)}
    throw 'Invalid Git blob header.'
}
function Copy-ExactBlobs($mapping){
    $start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$git;$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.RedirectStandardInput=$true;$start.RedirectStandardOutput=$true
    foreach($arg in ($gitArgs+@('cat-file','--batch'))){$start.ArgumentList.Add($arg)}
    $process=[Diagnostics.Process]::Start($start)
    try {
        $inputStream=$process.StandardInput;$inputStream.NewLine="`n";$outputStream=$process.StandardOutput.BaseStream;$buffer=[byte[]]::new(65536)
        foreach($original in $mapping.Keys){
            $sha=$entries[$original];$dest=$mapping[$original]
            $inputStream.WriteLine($sha);$inputStream.Flush();$header=Read-BlobHeader $outputStream
            if($header -cnotmatch '^([0-9a-f]{40}) blob ([0-9]+)$' -or $Matches[1] -cne $sha){throw 'Unexpected Git blob identity.'}
            $size=[long]$Matches[2];if($size -lt 0 -or $size -gt 16777216){throw 'Unexpected committed source blob size.'}
            $hash=[Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA1)
            $hash.AppendData([Text.Encoding]::ASCII.GetBytes("blob $size`0"))
            $destinationDirectory=Split-Path -Parent $dest
            if(!(Test-Path -LiteralPath $destinationDirectory)){New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null}
            $null=Require-LocalPath $destinationDirectory $true
            $file=[IO.File]::Open($dest,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
            try {
                $left=$size
                while($left -gt 0){$got=$outputStream.Read($buffer,0,[int][Math]::Min($left,$buffer.Length));if($got -le 0){throw 'Truncated committed blob.'};$file.Write($buffer,0,$got);$hash.AppendData($buffer,0,$got);$left-=$got}
                if([Convert]::ToHexString($hash.GetHashAndReset()).ToLowerInvariant() -cne $sha -or $outputStream.ReadByte() -ne 10){throw 'Committed blob verification failed.'}
            } finally {$file.Dispose();$hash.Dispose()}
        }
        $inputStream.Close();if(!$process.WaitForExit(10000) -or $process.ExitCode -ne 0){throw 'Git blob process failed.'}
    } finally {if(!$process.HasExited){$process.Kill();$process.WaitForExit()};$process.Dispose()}
}
try {
    New-Item -ItemType Directory -Path $scratch | Out-Null;$created=$true
    $cache=Join-Path $scratch 'cache';New-Item -ItemType Directory -Path $cache | Out-Null
    $values=@{DOTNET_CLI_HOME=(Join-Path $cache 'dotnet');DOTNET_NOLOGO='1';DOTNET_SKIP_FIRST_TIME_EXPERIENCE='1';DOTNET_CLI_TELEMETRY_OPTOUT='1';DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE='true';DOTNET_MULTILEVEL_LOOKUP='0';DOTNET_GENERATE_ASPNET_CERTIFICATE='false';NUGET_PACKAGES=(Join-Path $cache 'packages');NUGET_HTTP_CACHE_PATH=(Join-Path $cache 'http');NUGET_PLUGINS_CACHE_PATH=(Join-Path $cache 'plugins');NUGET_SCRATCH=(Join-Path $cache 'nuget-temp');MSBUILDDISABLENODEREUSE='1';TEMP=$cache;TMP=$cache;TMPDIR=$cache}
    foreach($n in $envNames){[Environment]::SetEnvironmentVariable($n,$values[$n],'Process')}
    $stage=Join-Path $scratch 'source';New-Item -ItemType Directory -Path $stage | Out-Null
    $mapping=@{};foreach($source in $sources){$mapping[$source]=Join-Path $stage $source}
    $mapping['tests/SourceCompileProbe/Probe.csproj']=Join-Path $scratch 'Probe.csproj'
    $mapping['tests/SourceCompileProbe/Program.cs.txt']=Join-Path $scratch 'Program.cs'
    $mapping['tests/Compile-Source.ps1']=Join-Path $scratch 'committed-gate.ps1'
    Copy-ExactBlobs $mapping
    # Refuse a modified gate file even when Git status is masked by index flags. Tolerate only CRLF checkout normalization.
    $scriptFile=Require-LocalPath $PSCommandPath $false
    $committed=[IO.File]::ReadAllText((Join-Path $scratch 'committed-gate.ps1')).Replace("`r`n","`n")
    $invoked=[IO.File]::ReadAllText($scriptFile).Replace("`r`n","`n")
    if($invoked -cne $committed){throw 'Invoked gate differs from committed gate.'}
    $manifest=Join-Path $scratch 'sources.txt';[IO.File]::WriteAllLines($manifest,$sources,$utf8)
    [IO.File]::WriteAllText((Join-Path $scratch 'global.json'),(@{sdk=@{version=$SdkVersion;rollForward='disable'}}|ConvertTo-Json -Compress),$utf8)
    $nuget=Join-Path $scratch 'NuGet.Config'
    [IO.File]::WriteAllText($nuget,'<?xml version="1.0" encoding="utf-8"?><configuration><packageSources><clear /></packageSources><fallbackPackageFolders><clear /></fallbackPackageFolders></configuration>',$utf8)
    foreach($file in @('Directory.Build.props','Directory.Build.targets','Directory.Packages.props')){[IO.File]::WriteAllText((Join-Path $scratch $file),'<Project />',$utf8)}
    Push-Location -LiteralPath $scratch;$entered=$true
    $actualSdk=(& $DotnetHost --version)
    if($LASTEXITCODE -ne 0 -or $actualSdk -ne $SdkVersion){throw 'Requested local SDK is not selected.'}
    $props=@("-p:RoslynDir=$roslyn","-p:Net80ReferenceAssembly=$Net80ReferenceAssembly",'-p:NuGetAudit=false','-p:ImportDirectoryBuildProps=false','-p:ImportDirectoryBuildTargets=false','-p:ImportDirectoryPackagesProps=false','-p:ManagePackageVersionsCentrally=false',"-p:MSBuildUserExtensionsPath=$cache/userextensions")
    Invoke-LocalDotnet (@('restore','Probe.csproj','--configfile',$nuget,'--no-cache','--disable-build-servers')+$props)
    Invoke-LocalDotnet (@('build','Probe.csproj','--no-restore','-c','Release','--disable-build-servers')+$props)
    $dll=Require-LocalPath (Join-Path $scratch 'bin/Release/net10.0/Probe.dll') $false
    Write-Output "SOURCE_COMPILE commit=$commit sdk=$SdkVersion verified_git_blobs=$($sources.Count)"
    Write-Output "tML_SHA256=$((Get-FileHash -LiteralPath $tmlDll -Algorithm SHA256).Hash) Calamity_SHA256=$((Get-FileHash -LiteralPath $CalamityReference -Algorithm SHA256).Hash) Net80_SHA256=$((Get-FileHash -LiteralPath $Net80ReferenceAssembly -Algorithm SHA256).Hash)"
    Invoke-LocalDotnet @($dll,$stage,$TmlRoot,$manifest,$CalamityReference)
    $after=(& $git @gitArgs rev-parse HEAD);$afterStatus=@(& $git @gitArgs status --porcelain --untracked-files=normal)
    if($LASTEXITCODE -ne 0 -or $after -cne $commit -or $afterStatus.Count -ne 0){throw 'Checkout changed during source compilation.'}
}
finally {
    if($entered){Pop-Location}
    foreach($n in $envNames){[Environment]::SetEnvironmentVariable($n,$saved[$n],'Process')}
    if($created -and (Test-Path -LiteralPath $scratch)){
        $resolved=Require-LocalPath $scratch $true
        if($resolved -ne $scratch -or (Split-Path -Parent $resolved) -ne $parent -or (Split-Path -Leaf $resolved) -ne $name){throw 'Scratch cleanup refused because target identity changed.'}
        Require-NoReparseTree $resolved
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
Write-Output 'SOURCE_COMPILE_PASS (in-memory output only, not a package or game run)'
