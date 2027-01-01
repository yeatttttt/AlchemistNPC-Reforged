# Local-only source compilation. No restore from network, no package, no mod assembly output.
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
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$gitArgs=@('-c',"safe.directory=$($root.Replace('\','/'))",'-C',$root)
function Require-File([string]$path){
    if(!(Test-Path -LiteralPath $path -PathType Leaf)){throw "Required local file not found: $path"}
    return (Resolve-Path -LiteralPath $path).Path
}
function Require-Directory([string]$path){
    if(!(Test-Path -LiteralPath $path -PathType Container)){throw "Required local directory not found: $path"}
    return (Resolve-Path -LiteralPath $path).Path
}
function Invoke-LocalDotnet([string[]]$arguments){
    & $DotnetHost @arguments
    if($LASTEXITCODE -ne 0){throw "Local .NET step failed (exit $LASTEXITCODE)."}
}
$commit=(& git @gitArgs rev-parse HEAD)
if($LASTEXITCODE -ne 0 -or $commit -cne $ExpectedCommit.ToLowerInvariant()){throw 'Checkout is not the expected exact commit.'}
$status=@(& git @gitArgs status --porcelain --untracked-files=normal)
if($LASTEXITCODE -ne 0 -or $status.Count -ne 0){throw 'Source gate requires a clean checkout.'}
# Enumerate the commit tree, not the disk, and exclude gate fixtures from production.
$tracked=@(& git @gitArgs -c core.quotepath=false ls-tree -r --name-only $commit)
if($LASTEXITCODE -ne 0){throw 'Unable to enumerate exact Git tree.'}
$sources=@($tracked | Where-Object {$_ -match '\.cs$' -and $_ -notmatch '^tests/'})
if($sources.Count -eq 0 -or (@($sources | Sort-Object -Unique)).Count -ne $sources.Count){throw 'Invalid production source manifest.'}
foreach($name in $sources){
    if($name -cnotmatch '^[A-Za-z0-9_./ -]+\.cs$' -or $name -match '(^|/)\.\.?(/|$)' -or $name.StartsWith('/')){throw 'Unsupported or non-relative source path.'}
    $file=Require-File (Join-Path $root $name)
    if((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Reparse source path refused: $name"}
}
$DotnetHost=Require-File $DotnetHost
$TmlRoot=Require-Directory $TmlRoot
$Net80ReferenceAssembly=Require-File $Net80ReferenceAssembly
$CalamityReference=Require-File $CalamityReference
$null=Require-File (Join-Path $TmlRoot 'tModLoader.dll')
$null=Require-Directory (Join-Path $TmlRoot 'Libraries')
$roslyn=Require-Directory (Join-Path (Split-Path -Parent $DotnetHost) "sdk/$SdkVersion/Roslyn/bincore")
$null=Require-File (Join-Path $roslyn 'Microsoft.CodeAnalysis.dll')
$null=Require-File (Join-Path $roslyn 'Microsoft.CodeAnalysis.CSharp.dll')
$parent=[IO.Path]::TrimEndingDirectorySeparator((Require-Directory ([IO.Path]::GetTempPath())))
$name='anr-source-compile-'+[Guid]::NewGuid().ToString('N')
$scratch=Join-Path $parent $name
if(Test-Path -LiteralPath $scratch){throw 'Scratch path already exists.'}
$envNames=@('DOTNET_CLI_HOME','DOTNET_NOLOGO','DOTNET_SKIP_FIRST_TIME_EXPERIENCE','DOTNET_CLI_TELEMETRY_OPTOUT','DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE','DOTNET_MULTILEVEL_LOOKUP','DOTNET_GENERATE_ASPNET_CERTIFICATE','NUGET_PACKAGES','NUGET_HTTP_CACHE_PATH','NUGET_PLUGINS_CACHE_PATH','NUGET_SCRATCH','MSBUILDDISABLENODEREUSE','TEMP','TMP','TMPDIR')
$saved=@{};foreach($n in $envNames){$saved[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
$entered=$false
$created=$false
try {
    New-Item -ItemType Directory -Path $scratch | Out-Null
    $created=$true
    $cache=Join-Path $scratch 'cache';New-Item -ItemType Directory -Path $cache | Out-Null
    $values=@{DOTNET_CLI_HOME=(Join-Path $cache 'dotnet');DOTNET_NOLOGO='1';DOTNET_SKIP_FIRST_TIME_EXPERIENCE='1';DOTNET_CLI_TELEMETRY_OPTOUT='1';DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE='true';DOTNET_MULTILEVEL_LOOKUP='0';DOTNET_GENERATE_ASPNET_CERTIFICATE='false';NUGET_PACKAGES=(Join-Path $cache 'packages');NUGET_HTTP_CACHE_PATH=(Join-Path $cache 'http');NUGET_PLUGINS_CACHE_PATH=(Join-Path $cache 'plugins');NUGET_SCRATCH=(Join-Path $cache 'nuget-temp');MSBUILDDISABLENODEREUSE='1';TEMP=$cache;TMP=$cache;TMPDIR=$cache}
    foreach($n in $envNames){[Environment]::SetEnvironmentVariable($n,$values[$n],'Process')}
    $probe=Join-Path $PSScriptRoot 'SourceCompileProbe'
    foreach($file in @('Probe.csproj','Program.cs')){Copy-Item -LiteralPath (Join-Path $probe $file) -Destination (Join-Path $scratch $file)}
    $utf8=[Text.UTF8Encoding]::new($false)
    $manifest=Join-Path $scratch 'sources.txt';[IO.File]::WriteAllLines($manifest,$sources,$utf8)
    [IO.File]::WriteAllText((Join-Path $scratch 'global.json'),(@{sdk=@{version=$SdkVersion;rollForward='disable'}}|ConvertTo-Json -Compress),$utf8)
    $nuget=Join-Path $scratch 'NuGet.Config'
    [IO.File]::WriteAllText($nuget,'<?xml version="1.0" encoding="utf-8"?><configuration><packageSources><clear /></packageSources><fallbackPackageFolders><clear /></fallbackPackageFolders><config><add key="globalPackagesFolder" value="packages" /></config></configuration>',$utf8)
    Push-Location -LiteralPath $scratch;$entered=$true
    $actualSdk=(& $DotnetHost --version)
    if($LASTEXITCODE -ne 0 -or $actualSdk -ne $SdkVersion){throw 'Requested local SDK is not selected.'}
    $props=@("-p:RoslynDir=$roslyn","-p:Net80ReferenceAssembly=$Net80ReferenceAssembly",'-p:NuGetAudit=false')
    Invoke-LocalDotnet (@('restore','Probe.csproj','--configfile',$nuget,'--no-cache','--disable-build-servers')+$props)
    Invoke-LocalDotnet (@('build','Probe.csproj','--no-restore','-c','Release','--disable-build-servers')+$props)
    $dll=Require-File (Join-Path $scratch 'bin/Release/net10.0/Probe.dll')
    Write-Output "SOURCE_COMPILE commit=$commit sdk=$SdkVersion tracked=$($sources.Count)"
    Invoke-LocalDotnet @($dll,$root,$TmlRoot,$manifest,$CalamityReference)
    $after=(& git @gitArgs rev-parse HEAD)
    $afterStatus=@(& git @gitArgs status --porcelain --untracked-files=normal)
    if($LASTEXITCODE -ne 0 -or $after -cne $commit -or $afterStatus.Count -ne 0){throw 'Checkout changed during source compilation.'}

}
finally {
    if($entered){Pop-Location}
    foreach($n in $envNames){[Environment]::SetEnvironmentVariable($n,$saved[$n],'Process')}
    if($created -and (Test-Path -LiteralPath $scratch)){
        $resolved=(Resolve-Path -LiteralPath $scratch).Path
        if($resolved -ne $scratch -or (Split-Path -Parent $resolved) -ne $parent -or (Split-Path -Leaf $resolved) -ne $name -or ((Get-Item -LiteralPath $resolved).Attributes -band [IO.FileAttributes]::ReparsePoint)){
            throw 'Scratch cleanup refused because target identity changed.'
        }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
Write-Output 'SOURCE_COMPILE_PASS (in-memory output only, not a package or game run)'
