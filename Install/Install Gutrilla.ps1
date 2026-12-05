<#
  Installs or upgrades Gutrilla on a Meta Quest 2, 3S or 3 over USB.
  Easiest way: double-click "Install Gutrilla.bat" next to this file.

  What it does:
    1. Finds adb (the Android tool that talks to the headset)
    2. Waits for your headset (asks which one if several are plugged in) and shows which Quest it is
    3. Shows the version on the headset and the version you're installing
    4. Installs Gutrilla.apk as an upgrade: your saves (settings, name, teeth, cosmetics, friends) stay
       (no Gutrilla.apk in this folder? it downloads the newest release from GitHub and checks its SHA-256 first)
    5. If the headset has a Gutrilla signed with a different key, it backs up your saves, reinstalls and puts them back

  Options (for the curious):  -Apk <path>  -Device <serial>  -NoPrompt  -Adb <path to adb.exe>  -RestoreFrom <backup folder>
#>
param(
  [string]$Apk = (Join-Path $PSScriptRoot "Gutrilla.apk"),
  [string]$Device,
  [switch]$NoPrompt,
  [string]$Adb,
  [string]$RestoreFrom
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "adb-helpers.ps1")

function Fail($msg) {
  Say ""; Say "PROBLEM: $msg" Red; Say "See TROUBLESHOOTING.md in this folder."
  if (-not $NoPrompt) { Read-Host "Press Enter to close" | Out-Null }
  exit 1
}
function Ask($q) { if ($NoPrompt) { return $true }; return (Read-Host "$q (y/n)") -match "^[yY]" }

Say "=== Gutrilla installer ===" Magenta

# 1. adb
$script:AdbExe = Find-Adb $Adb
if (-not $script:AdbExe) { Fail "adb wasn't found. Download Google's 'SDK Platform-Tools for Windows', unzip it, and put the 'platform-tools' folder inside this Install folder." }
Say "Using adb: $script:AdbExe" DarkGray

if (-not (Test-Path $Apk)) {
  # no APK next to the script (e.g. only the install scripts were downloaded): get the newest release from GitHub
  if ($PSBoundParameters.ContainsKey("Apk")) { Fail "There's no APK at $Apk." }
  . (Join-Path $PSScriptRoot "github-release.ps1")
  Say "Gutrilla.apk isn't next to this script, so getting the newest release from GitHub..."
  $rel = Get-LatestRelease
  if (-not $rel) { Fail "Gutrilla.apk isn't next to this script and the newest release couldn't be fetched. Download Gutrilla.apk from the Releases page and put it in this folder." }
  $Apk = Save-ReleaseApk $rel
  if (-not $Apk) { Fail "Couldn't download a checked copy of Gutrilla $($rel.Name). Try again, or download Gutrilla.apk from the Releases page." }
}
$apkVer = Get-ApkVersion $Apk
if ($apkVer) { Say ("Installing: Gutrilla {0} (build {1}{2})" -f $apkVer.Name, $apkVer.Code, $(if ($apkVer.Signing) { ", $($apkVer.Signing) key" } else { "" })) Cyan }
else { Say "Installing: $(Split-Path $Apk -Leaf) (version unknown)" Cyan }

# 2. headset
Say "Plug in your Quest with a USB-C data cable and put the headset on."
Say "If it asks 'Allow USB debugging?', tick 'Always allow from this computer' and press Allow."
if (-not (Wait-Headset -minutes 2 -serial $Device -NoPrompt:$NoPrompt)) { Fail "No headset found. Check the cable, Developer Mode, and the Allow prompt in the headset." }
Say "Found: $(Get-HeadsetName)" Green
if (-not (Test-IsSupportedHeadset)) { Say "Note: this doesn't look like a Quest 2, 3S or 3. Gutrilla is made for those." Yellow }

# 3. what's there now
$downgrade = $false
$installed = Get-InstalledVersion
if ($installed) {
  Say ("On the headset: Gutrilla {0} (build {1})" -f $installed.Name, $installed.Code)
  if ($apkVer -and $apkVer.Code -lt $installed.Code) {
    Say "That's NEWER than the one you're installing." Yellow
    if (-not (Ask "Go back to the older version anyway? Your saves stay")) { Say "Nothing changed."; exit 0 }
    $downgrade = $true
  } elseif ($apkVer -and $apkVer.Code -eq $installed.Code) {
    Say "Same build as the headset already has; reinstalling it." DarkGray
  }
} else {
  Say "Gutrilla isn't on this headset yet: fresh install."
}

# 4. install (-r = keep app data, -d = allow an older build)
Say "Installing (this can take a minute)..."
$flags = @("install", "-r")
if ($downgrade) { $flags += "-d" }
if (Test-LinkRunning) { Say "Tip: Meta's Link service is running. If the install stops halfway, pause it (PowerShell as administrator: Stop-Service OVRService) and run this again." DarkYellow }
Say "Keep the headset on (or the sensor covered) until it's done, so it doesn't fall asleep."
$out = Adb ($flags + @($Apk))
for ($try = 1; $out -notmatch "Success" -and $out -notmatch "INSTALL_FAILED|signatures do not match" -and $try -le 2; $try++) {
  # no reason given = the USB connection dropped mid-copy (headset slept, Link app, loose cable): wait and retry
  Say "The connection dropped during the copy. Waiting for the headset and trying again ($try of 2)..." Yellow
  if (-not (Wait-Headset -minutes 2 -serial $script:Serial -NoPrompt)) { break }
  $out = Adb ($flags + @($Apk))
}
if ($out -notmatch "Success") {
  if ($out -match "INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match") {
    Say ""
    Say "The Gutrilla on the headset was signed with a different key (for example a build from another PC)." Yellow
    Say "Android only lets a game update itself with the same key, so it has to be removed and installed fresh." Yellow
    if (-not (Ask "Back up your saves, reinstall, and put the saves back?")) { Fail "Not installed. Nothing changed on the headset." }
    $backup = Backup-Saves
    Adb @("uninstall", $script:Package) | Out-Null
    $out = Adb @("install", $Apk)
    if ($out -notmatch "Success") { Fail "Install failed after removing the old one:`n$out`nYour saves backup: $backup" }
    if ($backup) { Restore-Saves $backup | Out-Null }
  }
  elseif ($out -match "INSTALL_FAILED_VERSION_DOWNGRADE") { Fail "The headset has a newer Gutrilla. Run again and say yes to going back." }
  elseif ($out -match "INSTALL_FAILED_INSUFFICIENT_STORAGE") { Fail "The headset is out of space. Delete something and try again." }
  elseif ($out -match "INSTALL_FAILED_NO_MATCHING_ABIS|INSTALL_FAILED_OLDER_SDK") { Fail "This APK doesn't fit this headset (needs a Quest 2 or newer with an up-to-date system)." }
  elseif ($out -notmatch "INSTALL_FAILED") { Fail "The USB connection kept dropping during the copy.`nPut the headset on so it stays awake, pause Meta's Link service (PowerShell as administrator: Stop-Service OVRService), try another USB port on the PC itself (not a hub), and run this again.`n$out" }
  else { Fail "Install failed:`n$out" }
}
if ($RestoreFrom) { Restore-Saves $RestoreFrom | Out-Null }

$now = Get-InstalledVersion
Say ""
if ($now) { Say ("Gutrilla {0} (build {1}) is installed!" -f $now.Name, $now.Code) Green } else { Say "Gutrilla is installed!" Green }
Say "In the headset: App Library -> filter at the top right -> 'Unknown Sources' -> Gutrilla."
Say "The version is on the HOW TO PLAY notice in the hub."
if (-not $NoPrompt -and (Ask "Start it now?")) {
  Adb @("shell", "monkey", "-p", $script:Package, "-c", "android.intent.category.LAUNCHER", "1") | Out-Null
  Say "Started. Put the headset on."
}
if (-not $NoPrompt) { Read-Host "Press Enter to close" | Out-Null }
exit 0
