$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$godot = 'D:\steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe'
$fx = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
& "$fx\csc.exe" /nologo /codepage:65001 /target:winexe /out:runtime/LocalSpeech.exe "/reference:$fx\WPF\System.Speech.dll" Speech.cs
if ($LASTEXITCODE -ne 0) { throw 'Voice build failed' }
& python pack_runtime.py
if ($LASTEXITCODE -ne 0) { throw 'Tracker packaging failed' }
$out = Join-Path $PSScriptRoot 'runtime\Release.exe'
& $godot --headless --path app --export-release Windows $out | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Godot export failed' }
Copy-Item -LiteralPath $out -Destination 'LINK\LINK-0.7.exe' -Force
if ((Get-FileHash -LiteralPath $out).Hash -ne (Get-FileHash -LiteralPath 'LINK\LINK-0.7.exe').Hash) { throw 'Release mismatch' }
Get-Item -LiteralPath 'LINK\LINK-0.7.exe'
