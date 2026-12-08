# publish-goose.ps1 — split the GOOSE folder into two repositories:
#   files  > 10 MB -> https://gitlab.liu.se/valco79/goose-models.git (Git LFS)
#   files <= 10 MB -> https://github.com/valencycol/goose.git
# The source folder is read-only to this script: files are copied, never moved.

$ErrorActionPreference = 'Stop'

# ── Settings ─────────────────────────────────────────────────────
$Source    = "$env:USERPROFILE\Desktop\Poisoning"      # local working folder
$WorkDir   = "$env:USERPROFILE\Desktop\goose-publish"  # staging area, created fresh
$CodeRepo  = 'https://github.com/valencycol/goose.git'
$ModelRepo = 'https://gitlab.liu.se/valco79/goose-models.git'
$Limit     = 10MB                                      # 10485760 bytes

$CodeDir  = Join-Path $WorkDir 'goose'
$ModelDir = Join-Path $WorkDir 'goose-models'

function Assert-Exit($Step) {
    if ($LASTEXITCODE -ne 0) { throw "Failed: $Step (exit code $LASTEXITCODE)" }
}
function Copy-Tree($To, $SizeFilter) {
    robocopy $Source $To /S $SizeFilter /XD .git __pycache__ .ipynb_checkpoints | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy to $To failed (exit code $LASTEXITCODE)" }
}

# ── Checks ───────────────────────────────────────────────────────
if (-not (Test-Path $Source)) { throw "Source folder not found: $Source" }
if (Test-Path $WorkDir) { throw "Staging folder already exists, remove it first: $WorkDir" }
git lfs version | Out-Null
Assert-Exit 'checking Git LFS — install it from https://git-lfs.com'

# ── Split the tree by size; /MAX and /MIN are complementary, so every
#    file lands in exactly one repo ───────────────────────────────
Copy-Tree $CodeDir  "/MAX:$Limit"          # <= 10 MB
Copy-Tree $ModelDir "/MIN:$($Limit + 1)"   # >  10 MB

# ── goose-models -> GitLab, every file tracked with LFS ──────────
Set-Location $ModelDir
$bigFiles = Get-ChildItem -Recurse -File
git init | Out-Null
git lfs install --local | Out-Null
git config user.email 'valency.colaco@liu.se'   # must be a verified email on gitlab.liu.se
foreach ($f in $bigFiles) {
    $rel = $f.FullName.Substring($ModelDir.Length + 1).Replace('\', '/')
    git lfs track $rel | Out-Null
}
"# goose-models`n`nArtifacts larger than 10 MB for [GOOSE](https://github.com/valencycol/goose), stored with Git LFS." |
    Set-Content README.md -Encoding UTF8
git add -A
git commit -m "Add artifacts larger than 10 MB via Git LFS" | Out-Null
Assert-Exit 'commit in goose-models'
git branch -M main
git remote add origin $ModelRepo
git push -u origin main
Assert-Exit 'push to GitLab'

# ── goose (code) -> GitHub ───────────────────────────────────────
Set-Location $CodeDir
git init | Out-Null
git add -A
git commit -m "GOOSE: code, notebooks and experiment scripts" | Out-Null
Assert-Exit 'commit in goose'
git branch -M main
git remote add origin $CodeRepo
# --force: one-time overwrite of the auto-generated initial commit on GitHub.
# Only safe because you verified the repo holds nothing but the placeholder README.
git push -u origin main --force
Assert-Exit 'push to GitHub'

Write-Host ""
Write-Host "Done."
Write-Host "  > 10 MB  ($($bigFiles.Count) files) -> $ModelRepo"
Write-Host "  <= 10 MB                            -> $CodeRepo"
Write-Host "Source folder untouched: $Source"