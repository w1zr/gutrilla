<#
  Shared helpers for the Gutrilla install / uninstall scripts (dot-sourced, not run on its own).
  Everything goes through adb, Google's tool for talking to Android devices (a Quest is one).
#>

$script:Package = "com.gutrilla.game"
# Where Gutrilla keeps your saves on the headset (Unity's persistentDataPath): settings, profile, teeth, friends
$script:SaveDir = "/sdcard/Android/data/com.gutrilla.game/files"

function Say($msg, $color = "White") { Write-Host $msg -ForegroundColor $color }

function Find-Adb([string]$override) {
  if ($override) { if (Test-Path $override) { return $override } else { return $null } }
  $candidates = @(
    (Join-Path $PSScriptRoot "platform-tools\adb.exe"),
    (Get-Command adb -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source),
    (Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"),
    (Get-ChildItem "C:\Program Files\Unity\Hub\Editor\*\Editor\Data\PlaybackEngines\AndroidPlayer\SDK\platform-tools\adb.exe" -ErrorAction SilentlyContinue | Select-Object -Last 1 -ExpandProperty FullName),
    (Get-ChildItem "$env:LOCALAPPDATA\Programs\SideQuest\resources\app.asar.unpacked\build\platform-tools\adb.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName)
  )
  return $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
}

# True while the Meta Horizon Link PC app's service runs (it shares the USB connection with adb).
function Test-LinkRunning { return [bool](Get-Process -Name OVRServer_x64 -ErrorAction SilentlyContinue) }

# Runs a native tool and returns its output lines (stderr included) as plain text. Windows PowerShell 5.1 turns
# anything a tool writes to stderr into an error, and with $ErrorActionPreference = "Stop" that kills the script
# (adb prints "daemon not running; starting now" to stderr on its first run), so errors are allowed here.
function Invoke-Native([string]$exe, [string[]]$a) {
  $old = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try { return @(& $exe @a 2>&1 | ForEach-Object { "$_" }) }
  finally { $ErrorActionPreference = $old }
}

# Runs adb against one device (or the only one) and returns its output as one string.
function Adb([string[]]$a) {
  $args2 = @()
  if ($script:Serial) { $args2 += @("-s", $script:Serial) }
  $args2 += $a
  return (Invoke-Native $script:AdbExe $args2 | Out-String)
}

# Lines of "adb devices" as objects: serial + state (device / unauthorized / offline)
function Get-Devices {
  $out = (Invoke-Native $script:AdbExe @("devices") | Out-String) -split "`r?`n"
  $list = @()
  foreach ($l in $out) {
    if ($l -match "^(\S+)\s+(device|unauthorized|offline|no permissions)") { $list += [pscustomobject]@{ Serial = $Matches[1]; State = $Matches[2] } }
  }
  return ,$list
}

# Waits up to $minutes for one usable headset; asks which one when several are plugged in.
function Wait-Headset([int]$minutes = 2, [string]$serial, [switch]$NoPrompt) {
  Invoke-Native $script:AdbExe @("start-server") | Out-Null
  $deadline = (Get-Date).AddMinutes($minutes)
  $warned = $false; $warnedOffline = $false; $restarted = $false; $offlineSince = $null
  while ($true) {
    $devs = Get-Devices
    $ready = @($devs | Where-Object { $_.State -eq "device" })
    if ($serial) { $ready = @($ready | Where-Object { $_.Serial -eq $serial }) }
    if ($ready.Count -eq 1) { $script:Serial = $ready[0].Serial; return $true }
    if ($ready.Count -gt 1) {
      Say "More than one device is plugged in:" Yellow
      for ($i = 0; $i -lt $ready.Count; $i++) { $script:Serial = $ready[$i].Serial; Say ("  {0}. {1}  ({2})" -f ($i + 1), (Get-HeadsetName), $ready[$i].Serial) }
      if ($NoPrompt) { $script:Serial = $ready[0].Serial; return $true }
      $pick = Read-Host "Which one? (1-$($ready.Count))"
      $n = 0
      if ([int]::TryParse($pick, [ref]$n) -and $n -ge 1 -and $n -le $ready.Count) { $script:Serial = $ready[$n - 1].Serial; return $true }
      $script:Serial = $null
      continue
    }
    if (($devs | Where-Object { $_.State -eq "unauthorized" }) -and -not $warned) {
      Say "Put the headset on and press Allow (tick 'Always allow from this computer')..." Yellow
      $warned = $true
    }
    if ($devs | Where-Object { $_.State -eq "offline" }) {
      $offlineSince = if ($offlineSince) { $offlineSince } else { Get-Date }
      if (-not $warnedOffline) {
        Say "The headset is plugged in but asleep or busy. Put it on so it wakes up." Yellow
        if (Test-LinkRunning) { Say "Meta's Link service (Oculus VR Runtime Service) is running and can hold the USB connection. To pause it: open PowerShell as administrator and run  Stop-Service OVRService  (it starts again when you restart the PC, or with  Start-Service OVRService)." Yellow }
        $warnedOffline = $true
      }
      if (-not $restarted -and ((Get-Date) - $offlineSince).TotalSeconds -gt 15) {
        Invoke-Native $script:AdbExe @("kill-server") | Out-Null      # an "offline" link often comes back after a restart
        Invoke-Native $script:AdbExe @("start-server") | Out-Null
        $restarted = $true
      }
    }
    if ((Get-Date) -gt $deadline) { return $false }
    Start-Sleep -Seconds 2
  }
}

# "Quest 3 (eureka)" etc.
function Get-HeadsetName {
  $model = (Adb @("shell", "getprop", "ro.product.model")).Trim()
  $code = (Adb @("shell", "getprop", "ro.product.device")).Trim()
  $known = @{ hollywood = "Quest 2"; eureka = "Quest 3"; panther = "Quest 3S"; seacliff = "Quest Pro"; monterey = "Quest (1st gen)" }
  if ($known.ContainsKey($code)) { return "$($known[$code]) ($code)" }
  if ($model) { return "$model ($code)" }
  return "unknown device"
}

function Test-IsSupportedHeadset {
  $code = (Adb @("shell", "getprop", "ro.product.device")).Trim()
  return @("hollywood", "eureka", "panther", "seacliff") -contains $code
}

# Installed Gutrilla: @{ Name = "0.3.0"; Code = 3 } or $null
function Get-InstalledVersion {
  $out = Adb @("shell", "dumpsys", "package", $script:Package)
  $name = [regex]::Match($out, "versionName=(\S+)")
  $code = [regex]::Match($out, "versionCode=(\d+)")
  if (-not $code.Success) { return $null }
  return @{ Name = $(if ($name.Success) { $name.Groups[1].Value } else { "?" }); Code = [int]$code.Groups[1].Value }
}

# Version of an APK: from "<name>.version.txt" next to it (written by the build), else aapt if one is around.
function Get-ApkVersion([string]$apk) {
  $txt = [IO.Path]::ChangeExtension($apk, ".version.txt")
  if (Test-Path $txt) {
    $t = Get-Content $txt -Raw
    $n = [regex]::Match($t, "version=(\S+)"); $c = [regex]::Match($t, "versionCode=(\d+)"); $s = [regex]::Match($t, "signing=(\S+)")
    if ($c.Success) { return @{ Name = $n.Groups[1].Value; Code = [int]$c.Groups[1].Value; Signing = $s.Groups[1].Value } }
  }
  $aapt = Get-ChildItem "C:\Program Files\Unity\Hub\Editor\*\Editor\Data\PlaybackEngines\AndroidPlayer\SDK\build-tools\*\aapt.exe" -ErrorAction SilentlyContinue | Select-Object -Last 1 -ExpandProperty FullName
  if ($aapt) {
    $b = Invoke-Native $aapt @("dump", "badging", $apk) | Select-Object -First 1
    $n = [regex]::Match("$b", "versionName='([^']*)'"); $c = [regex]::Match("$b", "versionCode='(\d+)'")
    if ($c.Success) { return @{ Name = $n.Groups[1].Value; Code = [int]$c.Groups[1].Value; Signing = "" } }
  }
  return $null
}

# Copies the headset's Gutrilla saves into Install\Save backups\<date time>. Returns the folder, or $null.
function Backup-Saves {
  $ls = Adb @("shell", "ls", $script:SaveDir)
  if ($ls -match "No such file|Permission denied" -or -not $ls.Trim()) { Say "No Gutrilla saves found on the headset (nothing to back up)." DarkGray; return $null }
  $dest = Join-Path $PSScriptRoot ("Save backups\" + (Get-Date -Format "yyyy-MM-dd HHmmss"))
  New-Item -ItemType Directory -Force $dest | Out-Null
  $out = Adb @("pull", "$script:SaveDir/.", $dest)
  $files = @(Get-ChildItem $dest -File -Recurse -ErrorAction SilentlyContinue)
  if ($files.Count -eq 0) { Say "Couldn't copy the saves off the headset:`n$out" Yellow; return $null }
  Say "Saved $($files.Count) file(s) to: $dest" Green
  return $dest
}

function Restore-Saves([string]$from) {
  if (-not $from -or -not (Test-Path $from)) { return $false }
  # the folder exists once the app has run; make it now so the copy has somewhere to go
  Adb @("shell", "mkdir", "-p", $script:SaveDir) | Out-Null
  $ok = $true
  foreach ($f in Get-ChildItem $from -File) {
    $out = Adb @("push", $f.FullName, "$script:SaveDir/$($f.Name)")
    if ($out -notmatch "pushed|1 file") { $ok = $false; Say "Couldn't put back $($f.Name): $out" Yellow }
  }
  if ($ok) { Say "Your saves are back on the headset." Green }
  return $ok
}
