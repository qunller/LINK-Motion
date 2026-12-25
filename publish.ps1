$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$gh = if (Test-Path runtime/bin/gh.exe) { "$PWD/runtime/bin/gh.exe" } else { (Get-Command gh).Source }
$tag = 'v0.9.0'
function Assert-CommandSuccess($action) {
    if ($LASTEXITCODE -ne 0) { throw "$action failed ($LASTEXITCODE)" }
}
if (Get-ChildItem LINK/engine/runtime -File | Where-Object { $_.Extension -in '.jpg','.png','.mp4','.log' }) { throw 'Remove sample files before publishing.' }
if (!(Test-Path LINK/LINK.exe)) { throw 'Build LINK first.' }
git diff --quiet $tag HEAD
Assert-CommandSuccess 'Release tag check'
if (git status --porcelain --untracked-files=no) { throw 'Commit pending edits before publishing.' }
$usingManager = $false
if (!(Test-Path Env:GH_TOKEN) -and !(Test-Path Env:GITHUB_TOKEN)) {
    $accounts = @(git credential-manager github list)
    if ($accounts.Count -eq 1) {
        $env:GCM_INTERACTIVE = 'never'
        $cred = "protocol=https`nhost=github.com`n`n" | git credential fill
        Assert-CommandSuccess 'GitHub credentials'
        $env:GH_TOKEN = ($cred | Where-Object { $_ -like 'password=*' }) -replace '^password=', ''
        $cred=$null
        $usingManager = $true
    } elseif (!$accounts.Count) {
        & $gh auth status *> $null
        if ($LASTEXITCODE -ne 0) {
            & $gh auth login --web --hostname github.com --git-protocol https
            Assert-CommandSuccess 'GitHub login'
        }
    }
}
try {
    $owner = & $gh api user --jq '.login'
    Assert-CommandSuccess 'GitHub identity'
    $repo = "$owner/LINK-Motion"
    $origin = "https://github.com/$repo.git"
    if ((git remote) -notcontains 'origin') {
        & $gh repo create $repo --private --description 'LINK Motion | Godot motion-controlled rooms'
        Assert-CommandSuccess 'Private repository creation'
        git remote add origin $origin
        Assert-CommandSuccess 'Remote setup'
    }
    if ((git remote get-url --push origin) -ne $origin) { throw 'Unexpected remote' }
    $visibility = & $gh repo view $repo --json visibility --jq '.visibility'
    Assert-CommandSuccess 'Repository visibility check'
    if ($visibility -ne 'PRIVATE' -and !($repo -eq 'qunller/LINK-Motion' -and $visibility -eq 'PUBLIC')) { throw 'Unexpected repository visibility' }
    git push -u origin main refs/tags/v0.7.0 refs/tags/v0.8.0 refs/tags/v0.9.0
    Assert-CommandSuccess 'Git push'
    $archive = "$PWD/runtime/LINK-Motion-0.9-Windows-x64.zip"
    try {
        & .venv/Scripts/python.exe -m zipfile -c $archive LINK/LINK.exe LINK/README.md LINK/CREDITS.md LINK/WORKLOG.md LINK/engine
        Assert-CommandSuccess 'Package'
        & $gh release create $tag $archive --repo $repo --verify-tag --title 'LINK Motion 0.9' --notes 'Modular rooms, first-person phone, Music Game, factory runs and 3D board games. See WORKLOG.md and CREDITS.md.'
        Assert-CommandSuccess 'Release'
        & $gh release view $tag --repo $repo --json url,assets --jq '.url, .assets[].size'
        Assert-CommandSuccess 'Release verification'
    } finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
    }
} finally {
    if ($usingManager) { Remove-Item Env:GH_TOKEN,Env:GCM_INTERACTIVE }
}
