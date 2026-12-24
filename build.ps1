$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$godot = 'D:\steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe'
if ($env:GODOT_EXE) { $godot=$env:GODOT_EXE }
$env:GODOT_DIR=Split-Path $godot
$fx = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
& "$fx\csc.exe" /nologo /codepage:65001 /target:winexe /out:runtime/LocalSpeech.exe "/reference:$fx\WPF\System.Speech.dll" Speech.cs
if ($LASTEXITCODE -ne 0) { throw 'Voice build failed' }
$sdk = "runtime/lib/net462"
if (!(Test-Path "$sdk/Microsoft.Web.WebView2.Core.dll")) {
    Invoke-WebRequest 'https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/1.0.2903.40/microsoft.web.webview2.1.0.2903.40.nupkg' -OutFile runtime/web.zip
    tar -xf runtime/web.zip -C runtime lib/net462 runtimes/win-x64/native/WebView2Loader.dll LICENSE.txt
}
Copy-Item "$sdk/Microsoft.Web.WebView2.Core.dll","$sdk/Microsoft.Web.WebView2.WinForms.dll","runtime/runtimes/win-x64/native/WebView2Loader.dll" runtime -Force
& "$fx\csc.exe" /nologo /codepage:65001 /target:winexe /platform:x64 /out:runtime/Phone.exe /reference:runtime/Microsoft.Web.WebView2.Core.dll /reference:runtime/Microsoft.Web.WebView2.WinForms.dll "$PSScriptRoot\app\mods\home\Phone.cs"
if ($LASTEXITCODE -ne 0) { throw 'Phone build failed' }
& .venv\Scripts\python.exe pack_runtime.py
if ($LASTEXITCODE -ne 0) { throw 'Tracker packaging failed' }
$out = Join-Path $PSScriptRoot 'runtime\Release.exe'
& $godot --headless --path app --export-release Windows $out | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Godot export failed' }
Copy-Item CREDITS.md,README.md,WORKLOG.md LINK -Force
Copy-Item -LiteralPath $out -Destination 'LINK\LINK.exe' -Force
if ((Get-FileHash -LiteralPath $out).Hash -ne (Get-FileHash -LiteralPath 'LINK\LINK.exe').Hash) { throw 'Release mismatch' }
Remove-Item -LiteralPath $out
Get-Item -LiteralPath 'LINK\LINK.exe'
