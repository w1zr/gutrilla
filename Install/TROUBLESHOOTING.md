# Troubleshooting

## "No headset found"
- Use a **data** USB-C cable. Try the cable that came with the Quest, or another port on the PC itself (not a hub).
- Check **Developer Mode** is on (Install guide, Step 1), then restart the headset.
- Put the headset on: the **Allow USB debugging?** box only shows inside it. If you pressed Deny, unplug and plug back in.

## "adb wasn't found"
The scripts look for adb next to themselves, then on the PC. Download Google's **SDK Platform-Tools for Windows**,
unzip it, and put the `platform-tools` folder inside the install folder.

## "Couldn't reach GitHub" / the download fails
- Check the PC's internet connection and try again.
- GitHub allows about 60 update checks per hour from one internet connection; wait a while if you ran it many times.
- Or download `Gutrilla.apk` and `Gutrilla.version.txt` from the Releases page by hand, put them next to
  `Install Gutrilla.bat` and run it.

## "doesn't match its checksum"
The download was broken (or changed on the way). Nothing was installed. Run the updater again. If it keeps
happening, report it: don't install that APK by hand.

## "Waiting for you to press Allow" forever
Look inside the headset for the Allow box. If it never shows: unplug, restart the PC (or run `adb kill-server`),
plug back in.

## The install stops halfway / "the connection dropped"
Keep the headset on (or the sensor covered) so it doesn't sleep. If the Meta Horizon Link PC app is running, pause
its service (PowerShell as administrator: `Stop-Service OVRService`, it starts again after a restart) and run the
script again.

## INSTALL_FAILED_UPDATE_INCOMPATIBLE / "signed with a different key"
The Gutrilla on the headset came from somewhere else (for example an early test build). The installer offers to
back up your saves, reinstall and put them back; say yes. If that fails, run **Uninstall Gutrilla.bat** (keep the
backup it offers), install again, then restore with `Install Gutrilla.ps1 -RestoreFrom "Save backups\<date>"`.

## "That's NEWER than the one you're installing"
The headset has a later build. Say yes to go back to the older one (your saves stay), or get the newer APK.

## INSTALL_FAILED_INSUFFICIENT_STORAGE
The headset is full. Remove a game or video and try again.

## I can't find Gutrilla in the headset
App Library → filter at the top right → **Unknown Sources**. Apps you install yourself are only listed there.

## The game opens to a black screen or flat window
- Wait 10 seconds; the first start is slower.
- Close it (Meta button → Quit) and open it again.
- If it keeps happening, collect a log (below) and send it.

## Low frame rate or stutter
Mod menu → Settings → **Performance HUD: On** shows FPS and frame time. Try **Refresh: 72 Hz**.

## A mod seems stuck on
Hold **B and Y** together for 1 second: every mod turns off and your size resets.

## Menu is in a bad spot
Close and reopen it: it always opens in front of you. Settings → Menu distance / height / size to adjust, then **Save config**.

## Collecting a log for bug reports
With the headset plugged in, run this in PowerShell from the install folder while you play:
```
adb logcat -s Unity | Select-String Gutrilla
```
Every Gutrilla log line starts with `[Gutrilla:`.
