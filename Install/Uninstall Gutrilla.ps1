<#
  Removes Gutrilla from a Quest over USB.
  Easiest way: double-click "Uninstall Gutrilla.bat".
  Your saves (settings, name, teeth, cosmetics, friends) are deleted with the game, so it offers to copy them to
  "Install\Save backups" first. Put them back later with:  "Install Gutrilla.ps1" -RestoreFrom "<that folder>"

  Options:  -Device <serial>  -NoPrompt (removes without asking, keeps a backup)  -NoBackup  -Adb <path to adb.exe>
#>
param([string]$Device, [switch]$NoPrompt, [switch]$NoBackup, [string]$Adb)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "adb-helpers.ps1")
function Done($code) { if (-not $NoPrompt) { Read-Host "Press Enter to close" | Out-Null }; exit $code }
function Ask($q) { if ($NoPrompt) { return $true }; return (Read-Host "$q (y/n)") -match "^[yY]" }

$script:AdbExe = Find-Adb $Adb
if (-not $script:AdbExe) { Say "adb wasn't found. See TROUBLESHOOTING.md." Red; Done 1 }
if (-not (Wait-Headset -minutes 1 -serial $Device -NoPrompt:$NoPrompt)) { Say "No headset found. Plug it in and press Allow in the headset, then try again." Red; Done 1 }
Say "Found: $(Get-HeadsetName)" Green

$installed = Get-InstalledVersion
if (-not $installed) { Say "Gutrilla isn't installed on this headset." Yellow; Done 0 }
Say ("On the headset: Gutrilla {0} (build {1})" -f $installed.Name, $installed.Code)

if (-not (Ask "Remove Gutrilla from the headset?")) { Done 0 }
if (-not $NoBackup -and (Ask "Keep a copy of your saves on this PC first?")) { Backup-Saves | Out-Null }
$out = Adb @("uninstall", $script:Package)
if ($out -match "Success") { Say "Gutrilla removed." Green; Done 0 }
Say "Uninstall failed:`n$out" Red
Done 1
