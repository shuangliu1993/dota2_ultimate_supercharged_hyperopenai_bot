# Verify Supercharged Local Dev wiring (junction + customize overlay + SOHAI markers).
# Does not launch Dota; after this passes, create a Local Host lobby, choose
# Local Dev Script, confirm bots use DL S30 tags (e.g. Liquid.m1CKe), and type !about in chat.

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
Check "FretBots/" (Test-Path (Join-Path $bots "FretBots")) "vendored plugin"
Check "FretBotsBootstrap.lua" (Test-Path (Join-Path $bots "FretBotsBootstrap.lua")) "early server inject"
Check "about_rules.lua" (Test-Path (Join-Path $bots "lib\systems\about_rules.lua")) "!about"
Check "DL S30 names" ((Select-String -Path (Join-Path $bots "lib\data\team_names.lua") -Pattern 'DreamLeague Season 30' -Quiet)) "team_names"
Check "no SHy postfix" ((Select-String -Path (Join-Path $bots "lib\data\team_names.lua") -Pattern 'defaultPostfix = ""' -Quiet)) "team_names"
Check "game/customize" (Test-Path $customize) $customize
if (Test-Path $customize) {
	Check "customize is SOHAI" ((Select-String -Path $customize -Pattern "3843444501" -Quiet)) "workshop id"
}

$cfgDir = "C:\Program Files (x86)\Steam\steamapps\common\dota 2 beta\game\dota\cfg"
Check "sohai_fretbots_bootstrap.cfg" (Test-Path (Join-Path $cfgDir "sohai_fretbots_bootstrap.cfg")) "auto-inject"
Check "listenserver.cfg" (
	(Test-Path (Join-Path $cfgDir "listenserver.cfg")) -and
	(Select-String -Path (Join-Path $cfgDir "listenserver.cfg") -Pattern "sohai_fretbots_bootstrap" -Quiet)
) "exec bootstrap"
Check "lan_server.cfg bootstrap" (
	(Test-Path (Join-Path $cfgDir "lan_server.cfg")) -and
	(Select-String -Path (Join-Path $cfgDir "lan_server.cfg") -Pattern "sohai_fretbots_bootstrap" -Quiet)
) "Local Host inject"

Write-Host ""
if ($failed -eq 0) {
	Write-Host "VERIFY_FS_OK — next: Local Host + Enable Cheats + Local Dev Script (no F7); expect [SHy-FRETTBOTS] bootstrap/enabled and difficulty vote"
	exit 0
}
Write-Host "VERIFY_FS_FAILED ($failed checks)"
exit 1
