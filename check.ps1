param([ValidateSet('all','home','music','factory','board')][string]$Module='all')
$ErrorActionPreference='Stop'
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { 'D:\steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe' }
$project=Join-Path $PSScriptRoot 'app'
$runtime=Join-Path $PSScriptRoot 'runtime'
if (!(Test-Path "$runtime/hero.vrm")) {throw 'Run prepare.py in the project venv first.'}
function Invoke-LinkCheck([string[]]$Options,[string]$Marker='') {
    $log=Join-Path $runtime "check-$Module.log"
    $output=& $godot --headless --path $project --log-file $log @Options 2>&1 | Out-String -Stream
    $exit=$LASTEXITCODE
    $lines = $output | ForEach-Object { "$_" }
    if ($exit -ne 0 -or ($lines -match 'SCRIPT ERROR:|^ERROR:') -or ($Marker -and !($lines -match $Marker))) {
        $lines | Select-Object -Last 30
        throw "Godot check failed. See $log"
    }
    if ($Marker) { $lines | Where-Object { $_ -match ' OK$' } }
}
foreach ($audio in Get-ChildItem -LiteralPath "$project/mods/music" -Filter '*.ogg') {
    $cached = Get-ChildItem -Path "$project/.godot/imported/$($audio.Name)-*.oggvorbisstr" -ErrorAction SilentlyContinue
    if (!$cached -or $audio.LastWriteTimeUtc -gt $cached[0].LastWriteTimeUtc) {
        Invoke-LinkCheck @('--import')
        break
    }
}
if ($Module -ne 'all') {
    foreach ($script in Get-ChildItem -LiteralPath "$project/mods/$Module" -Filter '*.gd') {
        Invoke-LinkCheck @('--check-only','--script',"res://mods/$Module/$($script.Name)")
    }
}
Invoke-LinkCheck @('--quit-after','300','--','--test') 'Four lanes and three charts OK'
