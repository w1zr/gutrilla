<#
  Shared helpers: fetch the newest Gutrilla release from GitHub (dot-sourced by "Update Gutrilla.ps1" and
  "Install Gutrilla.ps1", not run on its own). Only reads the PUBLIC releases page; no login, no tokens.

  Each release carries three files:
    Gutrilla.apk              the game
    Gutrilla.apk.sha256       its SHA-256 checksum ("<64 hex>  Gutrilla.apk")
    Gutrilla.version.txt      version=0.3.4 / versionCode=7 / signing=release (shown by the installer)
  and is tagged v<version>+<versionCode>, e.g. v0.3.4+7.
#>

# The ONE place the PC scripts name the releases repo (the game has the same in Scripts/Core/ReleaseInfo.cs).
$script:ReleaseRepo = "w1zr/gutrilla"
$script:ReleaseApi = "https://api.github.com/repos/$script:ReleaseRepo/releases/latest"

# "v0.3.4+7" -> @{ Name = "0.3.4"; Code = 7 }   ("v0.3.4" -> Code -1; not a version -> $null)
function ConvertFrom-ReleaseTag([string]$tag) {
  $m = [regex]::Match("$tag", '^\s*[vV]?(\d+(?:\.\d+){0,2})(?:\+(\d+))?')
  if (-not $m.Success) { return $null }
  $code = -1
  if ($m.Groups[2].Success) { $code = [int]$m.Groups[2].Value }
  return @{ Name = $m.Groups[1].Value; Code = $code }
}

# First 64-hex word of a .sha256 file ("<hash>  Gutrilla.apk" or just "<hash>"), lower-case; $null if none.
function Read-Sha256File([string]$path) {
  if (-not (Test-Path $path)) { return $null }
  $m = [regex]::Match((Get-Content $path -Raw), '(?i)\b[0-9a-f]{64}\b')
  if ($m.Success) { return $m.Value.ToLowerInvariant() }
  return $null
}

function Get-FileSha256([string]$path) { return (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLowerInvariant() }

# The newest published release: @{ Tag; Name; Code; Apk; Sha; VersionTxt (download URLs); Page } or $null (offline etc.).
function Get-LatestRelease {
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod -Uri $script:ReleaseApi -Headers @{ "User-Agent" = "Gutrilla-updater"; "Accept" = "application/vnd.github+json" } -TimeoutSec 20 -UseBasicParsing
  } catch {
    if ("$($_.Exception.Message)" -match "404") { Say "No Gutrilla release has been published yet ($script:ReleaseRepo)." Yellow }
    else { Say "Couldn't reach GitHub ($($_.Exception.Message)). Check the internet connection and try again." Yellow }
    return $null
  }
  $v = ConvertFrom-ReleaseTag $r.tag_name
  if (-not $v) { Say "The newest release ($($r.tag_name)) has no version in its tag." Yellow; return $null }
  if ($v.Code -lt 0 -and "$($r.body)" -match 'versionCode\s*[=:]\s*(\d+)') { $v.Code = [int]$Matches[1] }
  $asset = { param($n) ($r.assets | Where-Object { $_.name -eq $n } | Select-Object -First 1).browser_download_url }
  return @{
    Tag = $r.tag_name; Name = $v.Name; Code = $v.Code; Page = $r.html_url
    Apk = (& $asset "Gutrilla.apk"); Sha = (& $asset "Gutrilla.apk.sha256"); VersionTxt = (& $asset "Gutrilla.version.txt")
  }
}

# Downloads a release's APK into %TEMP%\Gutrilla update\<tag>\ and checks its SHA-256. Returns the APK path or $null.
function Save-ReleaseApk($rel) {
  if (-not $rel.Apk) { Say "The release $($rel.Tag) has no Gutrilla.apk attached." Red; return $null }
  if (-not $rel.Sha) { Say "The release $($rel.Tag) has no Gutrilla.apk.sha256, so the download can't be checked. Not installing it." Red; return $null }
  $dir = Join-Path $env:TEMP ("Gutrilla update\" + ($rel.Tag -replace '[^\w\.\+-]', '_'))
  New-Item -ItemType Directory -Force $dir | Out-Null
  $apk = Join-Path $dir "Gutrilla.apk"
  $sha = Join-Path $dir "Gutrilla.apk.sha256"
  $old = $ProgressPreference
  try {
    $ProgressPreference = "SilentlyContinue"   # the progress bar makes Invoke-WebRequest many times slower in PS 5.1
    Say "Downloading Gutrilla $($rel.Name) (build $($rel.Code))..."
    Invoke-WebRequest -Uri $rel.Sha -OutFile $sha -UseBasicParsing -TimeoutSec 60
    if ($rel.VersionTxt) { Invoke-WebRequest -Uri $rel.VersionTxt -OutFile (Join-Path $dir "Gutrilla.version.txt") -UseBasicParsing -TimeoutSec 60 }
    Invoke-WebRequest -Uri $rel.Apk -OutFile $apk -UseBasicParsing -TimeoutSec 900
  } catch {
    Say "The download failed: $($_.Exception.Message)" Red
    return $null
  } finally { $ProgressPreference = $old }
  $want = Read-Sha256File $sha
  $got = Get-FileSha256 $apk
  if (-not $want -or $want -ne $got) {
    Say "The downloaded APK doesn't match its checksum (expected $want, got $got). Deleted it; nothing was installed." Red
    Remove-Item -LiteralPath $apk -Force -ErrorAction SilentlyContinue
    return $null
  }
  Say "Download checked (SHA-256 matches)." Green
  return $apk
}
