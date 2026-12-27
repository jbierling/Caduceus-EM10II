# Installation

For the **Olympus OM-D E-M10 Mark II with firmware 1.4** only. Setup > Firmware must show 1.4 before the first installation. Never use these files on another model.

This is unofficial firmware. Flashing can damage the camera. You do it at your own risk.

## 1. Prepare

1. Charge the battery fully.
2. Check the files on the computer. In the release folder:
   ```bash
   shasum -a 256 -c SHA256SUMS.txt
   ```
   Every line must end with `OK`.
3. Make a **restore card** first: copy `restore/DCOLYMP/E1209999.BIN` to the folder `DCOLYMP` of a separate card. Label it and keep it.

## 2. Flash

1. Copy the folders `DCOLYMP` and `EM10MOD` to the top level of an SD card, next to `DCIM`.
2. Switch the camera off and put the card in.
3. Hold **OK** and switch the camera on. Keep holding OK until the orange card light stays on, then let go.
4. Wait about two minutes. **Do not switch the camera off, open the battery door or take the card out** while it writes.
5. When it has finished, switch the camera off and on again.
6. Setup > Firmware should show `CadOS 0.5.4`.
7. Delete `DCOLYMP/E1209999.BIN` from the card, so that it is not flashed again by accident.

Keep `EM10MOD/LOOKS.BIN` on every card you shoot with. Formatting a card in the camera removes it. Without it the camera uses its own ART filters.

**From an earlier Caduceus build:** the same steps. Copy the new `LOOKS.BIN` too. The lens list and the settings for looks should stay.

## 3. Go back to the original firmware

If you use Shutter in Video, set it to **Stock** first (Custom Menu B > Button Function, last row). The camera keeps this setting, and other versions have no menu row for it. If a button is set to Live Info, or to Pre-capture (0.5.0 to 0.5.3), give it another function first.

Put the restore card in and flash it with the same OK + power steps. The lens list stays in an unused part of the camera's memory, where the original firmware ignores it.

## If something goes wrong

| Problem | What to do |
| --- | --- |
| ART modes show the camera's own filters | `EM10MOD/LOOKS.BIN` is missing on this card or damaged. Copy it again, then switch the camera off and on. |
| Title says NOT SAVED | The camera did not accept the setting. Switch it off and on and try again. |
| Screenshot button does nothing | See Screenshots in [USER_GUIDE.md](USER_GUIDE.md). Most often a USB cable was connected before. |
| The camera freezes | Take the battery out, wait a few seconds, start again. If it happens again, flash the restore card. |
| `EM10MOD/CRASH.BIN` appears on the card | The firmware recorded an internal error. Keep the file: it helps find the cause. |
