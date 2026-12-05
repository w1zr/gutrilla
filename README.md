# Gutrilla

A small, original multiplayer VR horror game for **Meta Quest 2, 3S and 3**. You're a Gutrilla: a little legless
ape that gets around only by pushing off the floor and walls with your arms. Huge monsters stalk the maps. Grab the
loot, hide, climb, and get out together.

This repo holds **only the game's releases** (the APK) and the **Windows install/update scripts**. The game's
source code is not here.

> **Unofficial private project.** Made by one person for themselves and a few friends. Not affiliated with,
> endorsed by or connected to Meta or any game studio. No warranty: install at your own risk.

## Install (first time)
You need a Quest with **Developer Mode** on, a Windows PC, and a USB-C data cable.

1. Open **[Releases](../../releases/latest)** and download **`Gutrilla-Install-Scripts.zip`**. Unzip it.
2. Turn on Developer Mode once (phone: Meta Horizon app → Devices → your headset → Headset settings →
   Developer mode). Full steps: [Install/INSTALL GUIDE.md](Install/INSTALL%20GUIDE.md).
3. Plug in the Quest, put it on, and press **Allow** on "Allow USB debugging?" (tick *Always allow*).
4. Double-click **`Install Gutrilla.bat`**. It downloads the newest Gutrilla, checks its SHA-256 checksum and
   installs it. In the headset: App Library → filter → **Unknown Sources** → **Gutrilla**.

## Updating
When there's a new version, the hub shows a red **UPDATE AVAILABLE** strip above the HOW TO PLAY notice.
Plug the headset in and double-click **`Update Gutrilla.bat`**. It only downloads when the release is newer than
what's on your headset, checks the download, and **keeps your saves** (settings, name, colour, cosmetics, friends).

## Controls (basics)
| Action | How |
|---|---|
| Move | Push off the floor and walls with your hands; let go to glide |
| Climb | Grab and push off anything: crates, pipes, walls |
| Pick a map | Poke the hub vote board, or walk into a portal |
| Menu | **≡** button on the left controller; point the laser and pull the trigger |
| Emergency: all mods off | Hold **B + Y** for 1 second |

## Files in each release
| File | What |
|---|---|
| `Gutrilla.apk` | The game |
| `Gutrilla.apk.sha256` | Its SHA-256 checksum (the scripts refuse a download that doesn't match) |
| `Gutrilla.version.txt` | Version and build number |
| `Gutrilla-Install-Scripts.zip` | The scripts in [Install/](Install): install, update, uninstall |

Release tags look like `v0.3.4+7`: version 0.3.4, build 7. Every release is signed with the same key, so updates
install over the old version without losing saves.

## Privacy
Online play goes through Photon (the multiplayer service): while you're in a room, your player name, look,
position and voice reach the other players through it. Once per launch the game asks GitHub's public API for the
newest release here (nothing about you is sent). The scripts only talk to your headset over USB and to GitHub.

Problems? See [Install/TROUBLESHOOTING.md](Install/TROUBLESHOOTING.md). What changed: [CHANGELOG.md](CHANGELOG.md).
