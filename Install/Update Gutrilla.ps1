<#
  Updates Gutrilla on a Meta Quest to the newest release on GitHub, over USB. Your saves stay.
  Easiest way: double-click "Update Gutrilla.bat" next to this file.

  What it does:
    1. Asks GitHub for the newest Gutrilla release (public page, no login)
    2. Finds the headset and reads which Gutrilla build is on it
    3. Already up to date? Says so and stops
    4. Downloads the new APK to a temp folder and checks its SHA-256 checksum (a broken or tampered download is refused)
    5. Installs it with "Install Gutrilla.ps1" (upgrade that keeps your saves; same safety steps as a normal install)

  Options:  -Device <serial>  -NoPrompt  -Adb <path to adb.exe>  -Force (reinstall even if up to date)  -CheckOnly
#>
param(
  [string]$Device,
  [switch]$NoPrompt,
  [string]$Adb,
  [switch]$Force,
  [switch]$CheckOnly
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "adb-helpers.ps1")
. (Join-Path $PSScriptRoot "github-release.ps1")

function Done($code) { if (-not $NoPrompt) { Read-Host "Press Enter to close" | Out-Null }; exit $code }

Say "=== Gutrilla updater ===" Magenta

# 1. newest release
$rel = Get-LatestRelease
if (-not $rel) { Done 1 }
Say ("Newest release: Gutrilla {0} (build {1})" -f $rel.Name, $rel.Code) Cyan

# 2. headset
$script:AdbExe = Find-Adb $Adb
if (-not $script:AdbExe) { Say "adb wasn't found. See TROUBLESHOOTING.md." Red; Done 1 }
Say "Plug in your Quest with a USB-C data cable and put the headset on (press Allow if it asks)."
if (-not (Wait-Headset -minutes 2 -serial $Device -NoPrompt:$NoPrompt)) { Say "No headset found. Check the cable, Developer Mode, and the Allow prompt in the headset." Red; Done 1 }
Say "Found: $(Get-HeadsetName)" Green

# 3. compare
$installed = Get-InstalledVersion
if ($installed) {
  Say ("On the headset: Gutrilla {0} (build {1})" -f $installed.Name, $installed.Code)
  if ($rel.Code -gt 0 -and $installed.Code -ge $rel.Code -and -not $Force) { Say "Already up to date. Nothing to do." Green; Done 0 }
} else {
  Say "Gutrilla isn't on this headset yet: this will be a fresh install."
}
if ($CheckOnly) { Say "An update is available (run without -CheckOnly to install it)." Yellow; Done 0 }

# 4. download + checksum
$apk = Save-ReleaseApk $rel
if (-not $apk) { Done 1 }

# 5. install with the normal installer (keeps saves, handles key changes and dropped USB connections)
$installArgs = @{ Apk = $apk; Device = $script:Serial }
if ($NoPrompt) { $installArgs.NoPrompt = $true }
if ($Adb) { $installArgs.Adb = $Adb }
& (Join-Path $PSScriptRoot "Install Gutrilla.ps1") @installArgs
exit $LASTEXITCODE
