# Static resource policy only: does not build, copy or open any inherited audio or image.
# Mirrors tModLoader 1.4.4 BuildProperties.FitsMask semantics: anchored, case-insensitive,
# '*' matches any character sequence including separators, '?' one character, others literal.
# Reference: https://github.com/tModLoader/tModLoader/blob/1.4.4/patches/tModLoader/Terraria/ModLoader/Core/BuildProperties.cs
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$build=Get-Content -Raw -LiteralPath (Join-Path $root 'build.txt')
$entries=[regex]::Matches($build,'(?im)^buildIgnore\s*=\s*(.+)$')
if($entries.Count -ne 1){throw 'Expected one buildIgnore rule'}
$masks=@($entries[0].Groups[1].Value.Split(',') | ForEach-Object {$_.Trim()})
$expected=@('*.mp3','*.ogg','*.user','*desktop.ini','*.ps1','*.csproj','*.sln','*launchSettings.json','tests/*')
if(($masks -join '|') -cne ($expected -join '|')){throw 'Unexpected buildIgnore masks'}
function Test-Ignored([string]$path){
    $separator=if($path.Contains('\')){'\'}else{'/'}
    foreach($rawMask in $masks){
        # ReadBuildFile normalizes both mask slash variants to the native separator.
        $mask=$rawMask.Replace('\',$separator).Replace('/',$separator)
        $parts=foreach($c in $mask.ToCharArray()){
            switch($c){ '*' {'.*'} '?' {'.'} default {[regex]::Escape([string]$c)} }
        }
        if($path -match ('^'+($parts -join '')+'$')){return $true}
    }
    return $false
}
$tracked=@(& git -c "safe.directory=$($root.Replace('\','/'))" -C $root ls-files)
if($LASTEXITCODE -ne 0){throw 'Could not enumerate tracked paths'}
$audio=@($tracked | Where-Object {$_ -match '\.(mp3|ogg)$'})
if($audio.Count -ne 7){throw 'Inherited audio inventory changed: review policy before packaging'}
$count=0
foreach($path in $tracked){
    foreach($sep in @('/','\')){
        $native=$path.Replace('/',$sep)
        if($path -match '\.(mp3|ogg|user|ps1|csproj|sln)$|(^|/)desktop\.ini$|(^|/)launchSettings\.json$|^tests/'){
            if(!(Test-Ignored $native)){throw "Unsafe resource not excluded: $path"};$count++
        }
        if($path -match '\.(cs|png|hjson)$' -and $path -notmatch '^tests/'){
            if(Test-Ignored $native){throw "Required source/resource unintentionally excluded: $path"};$count++
        }
    }
}
# Future case variants and newly added test subpaths must also be excluded.
foreach($path in @('Sounds/Music/Extra.MP3','Sounds\Item\Old.OGG','tests/nested/future.txt','tests\nested\future.txt','nested/private.user','nested/DESKTOP.INI')){
    if(!(Test-Ignored $path)){throw 'Case/path variant not excluded'};$count++
}
$references=@(& git -c "safe.directory=$($root.Replace('\','/'))" -C $root grep -n -E 'Sounds[/\\](Item|Music)[/\\]|AntiBuffChanged|PortalTurretDeploy|ThereYouAre|Deltarune OST' -- '*.cs')
if($LASTEXITCODE -eq 0 -or $references.Count -ne 0){throw 'Inherited audio runtime reference remains'}
if($LASTEXITCODE -ne 1){throw 'Source reference scan failed'}
Write-Output "PASS $count static resource-mask checks; all 7 inherited audio paths excluded; no inherited audio source references (no package built)"