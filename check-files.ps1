# verify-split.ps1 — confirms every file in Poisoning landed in exactly one of
# the two repos (same relative path, same size), and that both repos are pushed.
# Read-only: changes nothing anywhere.

$Source   = "$env:USERPROFILE\Desktop\Poisoning"
$CodeDir  = "$env:USERPROFILE\Desktop\goose-publish\goose"
$ModelDir = "$env:USERPROFILE\Desktop\goose-publish\goose-models"

[Console]::OutputEncoding = [Text.Encoding]::UTF8    # so git prints å/ä/ö correctly
$excluded  = '\\(\.git|__pycache__|\.ipynb_checkpoints)\\'
$generated = @('README.md', '.gitattributes')        # created by the publish script, not from source

# Source: relative path -> size
$src = @{}
Get-ChildItem $Source -Recurse -File -Force | Where-Object { $_.FullName -notmatch $excluded } | ForEach-Object {
    $src[$_.FullName.Substring($Source.Length + 1).Replace('\','/')] = $_.Length
}

# Repo: committed files (git ls-files) -> size on disk
function Get-RepoFiles($RepoDir, $Skip) {
    $map = @{}
    git -c core.quotepath=false -C $RepoDir ls-files | Where-Object { $Skip -notcontains $_ } | ForEach-Object {
        $map[$_] = (Get-Item -LiteralPath (Join-Path $RepoDir $_)).Length
    }
    $map
}
$code  = Get-RepoFiles $CodeDir  @()
$model = Get-RepoFiles $ModelDir $generated

# Compare source against the union of both repos
$missing = @(); $dupes = @(); $badSize = @()
foreach ($rel in $src.Keys) {
    $inC = $code.ContainsKey($rel); $inM = $model.ContainsKey($rel)
    if (-not $inC -and -not $inM) { $missing += $rel; continue }
    if ($inC -and $inM) { $dupes += $rel }
    $size = if ($inC) { $code[$rel] } else { $model[$rel] }
    if ($size -ne $src[$rel]) { $badSize += "$rel (source $($src[$rel]) B, repo $size B)" }
}
$extra = @(@($code.Keys) + @($model.Keys) | Where-Object { -not $src.ContainsKey($_) })

# Pushed state: local HEAD must equal remote main
function Test-Pushed($RepoDir, $Name) {
    if (git -C $RepoDir status --porcelain) { Write-Host "WARN  ${Name}: uncommitted local changes" }
    $local  = git -C $RepoDir rev-parse HEAD
    $remote = @(git -C $RepoDir ls-remote origin refs/heads/main)[0] -replace '\s.*$'
    if ($local -eq $remote) { Write-Host "OK    ${Name}: remote main matches local ($local)" }
    else { Write-Host "WARN  ${Name}: local $local vs remote $remote - push pending?" }
}

# Report
Write-Host "Source files: $($src.Count)   code repo: $($code.Count)   models repo: $($model.Count)"
if ($missing) { Write-Host "MISSING from both repos:";    $missing | Sort-Object | ForEach-Object { Write-Host "  $_" } }
if ($dupes)   { Write-Host "IN BOTH repos (unexpected):"; $dupes   | Sort-Object | ForEach-Object { Write-Host "  $_" } }
if ($badSize) { Write-Host "SIZE MISMATCH:";              $badSize | Sort-Object | ForEach-Object { Write-Host "  $_" } }
if ($extra)   { Write-Host "In a repo but not in source (informational):"; $extra | Sort-Object | ForEach-Object { Write-Host "  $_" } }
if (-not ($missing -or $dupes -or $badSize)) { Write-Host "OK    Every source file is in exactly one repo with a matching size." }
Test-Pushed $CodeDir  'goose (GitHub)'
Test-Pushed $ModelDir 'goose-models (GitLab)'