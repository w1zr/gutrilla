# Installing Gutrilla on a Quest (USB, from a Windows PC)

Gutrilla runs on **Meta Quest 2, Quest 3S and Quest 3**. It isn't on the Meta store, so it goes onto the headset
over a USB cable from a Windows PC. You do this once; after that, updating is one double-click.

## What you need
- The Quest, charged, and a **USB-C cable that carries data** (the one in the box works; some cheap cables only charge)
- A Windows 10/11 PC with internet
- The **Meta Horizon** app on your phone
- `Gutrilla-Install-Scripts.zip` from the newest release on the **Releases** page of this repo, unzipped anywhere
  (for example on the Desktop). You don't have to download the APK yourself: the scripts fetch it.

## Step 1: Developer Mode (one time per headset)
Meta only lets you install games from outside the store after this.
1. Go to **developers.meta.com/horizon**, sign in with the Meta account the headset uses, and **create or join a
   developer organization** (any name). Meta requires the account to be **verified** and 18+.
2. On the phone: **Meta Horizon** app → **Devices** → your headset → **Headset settings** → **Developer mode** → **on**.
3. Restart the headset.

## Step 2: adb (one time per PC)
The scripts use **adb**, Google's free tool for talking to Android devices (a Quest is one). If you already have
SideQuest, Meta Quest Developer Hub or Android Studio, the scripts find their adb by themselves. Otherwise:
download Google's **SDK Platform-Tools for Windows**, unzip it, and put the `platform-tools` folder inside the
unzipped `Gutrilla Install` folder.

## Step 3: Install
1. Plug the Quest into the PC and put the headset on.
2. In the headset: **"Allow USB debugging?"** → tick **Always allow from this computer** → **Allow**.
3. On the PC, double-click **Install Gutrilla.bat**. It:
   - downloads the newest Gutrilla from this repo's Releases and **checks its SHA-256 checksum** (a broken or
     tampered download is refused),
   - finds the headset (asks which one if two are plugged in) and says which Quest it is,
   - installs it as an **upgrade, keeping your saves** (settings, name, colour, teeth, cosmetics, friends),
   - asks before going back to an older version.
4. Wait for **"Gutrilla 0.x.y (build N) is installed!"**.

Windows may warn about running a downloaded script ("Windows protected your PC"): press **More info** → **Run anyway**.
The scripts are plain text; open them in Notepad if you want to see what they do.

## Step 4: Play
In the headset: **App Library** → filter at the top right → **Unknown Sources** → **Gutrilla**.
The version is written at the bottom of the **HOW TO PLAY** notice in the hub.

## Updating
When a new version is out, the hub shows a red **UPDATE AVAILABLE** strip above the HOW TO PLAY notice.
Plug the headset in and double-click **Update Gutrilla.bat**. It checks the newest release, compares it with the
build on your headset, and only downloads and installs when there's something newer. Your saves stay.

Already have an APK file? Put `Gutrilla.apk` (and its `Gutrilla.version.txt`) next to `Install Gutrilla.bat` and run
it: it then installs that file instead of downloading.

## Removing
**Uninstall Gutrilla.bat** shows the installed version, offers to **copy your saves to `Save backups`** first, then
removes the game. To put saves back after reinstalling:
`powershell -ExecutionPolicy Bypass -File "Install Gutrilla.ps1" -RestoreFrom "Save backups\<date>"`.

## Other ways to install over USB
With Developer Mode on, you can also download `Gutrilla.apk` from the Releases page and drag it onto **SideQuest**
or **Meta Quest Developer Hub**. Updating that way works the same: install the newer APK over the old one.

## Controls
| Action | How |
|---|---|
| Move | Push off the floor and walls with your hands. Let go to keep your momentum |
| Pick a map | Hub vote board (left of the spawn): poke a map, front row = mode. Or walk into a portal |
| Open / close the mod menu | **≡** button on the left controller (changeable in Settings) |
| Press menu buttons | Point the laser and pull the **trigger** |
| Performance HUD, refresh rate | Mod menu → Settings |
| **Emergency: turn every mod off** | Hold **B and Y** together for 1 second |

Something not working? See **TROUBLESHOOTING.md**.
