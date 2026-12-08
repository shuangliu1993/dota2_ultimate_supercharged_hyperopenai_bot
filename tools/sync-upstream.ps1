# Sync local-improvements (or current branch) with upstream Supercharged OpenHyperAI.
# Keeps AI code current after online/Workshop releases without touching
# vscripts/game/customize (settings overlay).
#
# Usage (from repo root):
#   powershell -ExecutionPolicy Bypass -File tools/sync-upstream.ps1
#   powershell -ExecutionPolicy Bypass -File tools/sync-upstream.ps1 -Rebase

param(
	[switch]$Rebase
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $repoRoot

$branch = (git rev-parse --abbrev-ref HEAD).Trim()
if ($branch -eq "HEAD") {
	throw "Detached HEAD; check out local-improvements (or another branch) first."
}

Write-Host "Branch: $branch"
Write-Host "Fetching upstream..."
git fetch upstream
if ($LASTEXITCODE -ne 0) { throw "git fetch upstream failed" }

$ahead = (git rev-list --count "HEAD..upstream/main").Trim()
$behindLocal = (git rev-list --count "upstream/main..HEAD").Trim()
Write-Host "Commits on upstream/main not in HEAD: $ahead"
Write-Host "Local commits not on upstream/main: $behindLocal"

if ([int]$ahead -eq 0) {
	Write-Host "Already up to date with upstream/main."
} elseif ($Rebase) {
	Write-Host "Rebasing onto upstream/main..."
	git rebase upstream/main
	if ($LASTEXITCODE -ne 0) { throw "Rebase failed; resolve conflicts, then: git rebase --continue" }
} else {
	Write-Host "Merging upstream/main..."
	git merge upstream/main -m "merge: sync upstream/main into $branch"
	if ($LASTEXITCODE -ne 0) { throw "Merge failed; resolve conflicts in heroes/, lib/, mode_*, then commit" }
}

if (Get-Command node -ErrorAction SilentlyContinue) {
	Write-Host "Refreshing bots/customize/build_info.lua..."
	node tools/build-info.js
}

$botsLink = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta\game\dota\scripts\vscripts\bots"
$customize = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta\game\dota\scripts\vscripts\game\customize"
Write-Host ""
Write-Host "Post-sync checklist:"
Write-Host "  - AI edits live in this clone; Dota Local Dev Script uses: $botsLink"
Write-Host "  - Settings overlay (survives Workshop + git sync): $customize"
Write-Host "  - Do not edit workshop\content\570\3843444501 for lasting changes"
Write-Host "  - In lobby: Local Host + Local Dev Script; bots should be *.SHy; chat !about"
git status -sb
