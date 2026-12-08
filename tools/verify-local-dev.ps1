# Verify Supercharged Local Dev wiring (junction + customize overlay + SHy markers).
# Does not launch Dota; after this passes, create a Local Host lobby, choose
# Local Dev Script, confirm bots are named *.SHy, and type !about in chat.

$ErrorActionPreference = "Stop"
$cloneBots = Resolve-Path (Join-Path $PSScriptRoot "..\bots")
$vscripts = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta\game\dota\scripts\vscripts"
$bots = Join-Path $vscripts "bots"
$customize = Join-Path $vscripts "game\customize\general.lua"
$failed = 0

function Check($name, $ok, $detail) {
	$status = if ($ok) { "OK  " } else { "FAIL"; $script:failed++ }
	Write-Host ("[{0}] {1}: {2}" -f $status, $name, $detail)
}

if (-not (Test-Path -LiteralPath $bots)) {
	Check "bots path" $false "missing $bots"
} else {
	$item = Get-Item -LiteralPath $bots -Force
	$isLink = [bool]($item.Attributes -band [IO.FileAttributes]::ReparsePoint)
	$target = ($item.Target -join "")
	Check "bots is link" $isLink "LinkType=$($item.LinkType)"
	Check "bots -> clone" ($target -eq $cloneBots.Path) $target
}

Check "bot_generic.lua" (Test-Path (Join-Path $bots "bot_generic.lua")) "entry script"
Check "heroes/" (Test-Path (Join-Path $bots "heroes")) "SOHAI layout"
Check "no FretBots" (-not (Test-Path (Join-Path $bots "FretBots"))) "not original OHA"
Check "about_rules.lua" (Test-Path (Join-Path $bots "lib\systems\about_rules.lua")) "!about"
Check "SHy postfix" ((Select-String -Path (Join-Path $bots "lib\data\team_names.lua") -Pattern 'defaultPostfix = "SHy"' -Quiet)) "team_names"
Check "game/customize" (Test-Path $customize) $customize
if (Test-Path $customize) {
	Check "customize is SOHAI" ((Select-String -Path $customize -Pattern "3843444501" -Quiet)) "workshop id"
}

Write-Host ""
if ($failed -eq 0) {
	Write-Host "VERIFY_FS_OK — next: Local Host lobby, Bot Settings = Local Dev Script, expect *.SHy and !about"
	exit 0
}
Write-Host "VERIFY_FS_FAILED ($failed checks)"
exit 1
