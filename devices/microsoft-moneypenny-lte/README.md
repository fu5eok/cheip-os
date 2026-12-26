# Lumia 635 (`microsoft-moneypenny-lte`)

**Status: port, UNTESTED on a Lumia 635.** This folder is the Lumia 636
(RM-1027) port by `ozero` (PR #183), relabelled for the Lumia 635 (RM-974 /
RM-975). Both are the same "moneypenny" LTE board with the MSM8926
(Snapdragon 400, four Cortex-A7), 1 GB-era Adreno 305 GPU, 480×854 panel; the
636 has 1 GB of RAM, most 635 units have **512 MB**. Nothing here has run on
a 635 yet: treat every item below as "works on the 636, expected on the 635".

## What is shared and what changes

The 635 uses the Lumia 735's kernel, BootShim, lk1st and system image
unchanged (`qcom-msm8226` postmarketOS device, `linux-postmarketos-qcom-msm8226`).
Only the device tree is its own: `dtb.py` starts from the kernel's Lumia 630
DTB (`qcom-msm8226-microsoft-moneypenny.dtb`), applies the moneypenny-LTE
edits, then runs `scripts/dtb-lumia.py` (SMP parking protocol, GPU, Wi-Fi,
audio). `build.sh` puts the result in the boot partition of the shared
image under the name `extlinux.conf`, `cheip-bootfix` and `cheip-helper`
expect (`qcom-msm8926-microsoft-superman-lte.dtb`).

The model string is only a label: this folder writes `Nokia Lumia 635`.
Everything else in `dtb.py` is identical to the 636 port, including the edits
that were read from a **636's** Windows Phone ACPI tables:

- Model and compatible `microsoft,moneypenny`, `qcom,msm8926`, `qcom,msm8226`.
- Modem PIL as `qcom,msm8926-mss-pil`, no `ext-bhs-reg`.
- Touchscreen: Synaptics on I2C5 at 0x4B, interrupt GPIO 17, supplies S4/L6/L15;
  a gpio-hog releases reset on GPIO 16 (the ACPI table drives it high, nothing
  does under Linux, and without it the controller never answers).
- Display: 480×854 video-mode panel left running by UEFI (simpledrm + the
  MDP pipe), boot framebuffer taken out of the MDSS power domain so suspend
  does not kill the display pipe.
- Backlight: PMIC WLED at 0xd800 with the UEFI's values.
- Vibrator: motor on PMIC LDO28 (regulator-haptic), PMIC vibrator node off.
- Accelerometer: Kionix KX022 at I2C0 0x1E, interrupt GPIO 63, mount matrix
  turned 180° from the 735's.
- BLSP1 QUP4 (the 735's light/proximity bus) removed: empty on the 636 and
  reading it hangs the bus.
- SMP parking mailboxes `0x301000 + n * 0x1000` (from the 636 ACPI MADT,
  same as the 735).

**To confirm from a 635 dump:** the variant name, the MADT parking
mailboxes, the touchscreen GPIO/interrupt, the accelerometer bus, the
vibrator and WLED settings, and the absence of anything on QUP4. A full
WPInternals backup plus `iasl -d` of the `PLAT` partition gives all of it.

## The 512 MB question

Cheip OS's own porting guide asks for **1 GB of RAM or more**, and the shared
Lumia image's `extlinux.conf` boots with `cma=256m` and no per-device memory
tuning. Lumia 635 units are documented with 512 MB; a 1 GB variant is listed
by some databases but is rare. On a 512 MB 635 the kernel may well start, but
the home shell, GPU buffers and browser will have very little headroom, and
`cma=256m` alone reserves half the RAM. If the phone boots, the first things
to try are a smaller CMA in `extlinux.conf` (e.g. `cma=64m`/`cma=128m`) and
no Android apps. This has not been tried.

## Works on the Lumia 636 (reference port, not checked on a 635)

| Works on 636 | Checked on 636 (2026) |
|---|---|
| Display, 480×854, GPU | 0.6.34, 0.6.35, 0.6.46 stack |
| Touch (Synaptics, I2C5), four cores | 0.6.34, 0.6.35, 0.6.46 stack |
| USB network, SSH | 0.6.34, 0.6.46 stack |
| Auto-rotate (KX022) | 0.6.34, 0.6.35, 0.6.46 stack |
| Charging; battery level from voltage | 0.6.34, 0.6.46 stack |
| Speaker, microphone, headphone switching | 0.6.46 stack |
| Vibration (LDO28), power and volume keys | 0.6.35, 0.6.46 stack |
| Wi-Fi (WPA2), Bluetooth A2DP | 0.6.35, 0.6.46 stack |
| Backlight brightness, screen off | 0.6.46 stack |
| Automatic sleep (`s2idle`) | 0.6.35, 0.6.46 stack |
| Rear camera (5 MP SMIA + AF, optional VFE ISP) | 0.6.46 stack |
| Mobile data, SMS receive, GPS with XTRA | 0.6.46 stack |
| VoLTE calls (userspace IMS, Rakuten Mobile only) | 0.6.46 stack |

Items marked "stack" were tested on the 636 maintainer's full kernel/system
stack; their shared parts are not all in main yet. In current main the
display, touch, GPU, rotation, Wi-Fi, Bluetooth media audio, charging, keys,
vibration, backlight and the package's automatic sleep are available.

**Limits (inherited from the 636 port):** no proximity sensor or ambient
light sensor, no front camera, no flash LED; emergency calls are blocked and
unsupported; VoLTE was only tried on one Japanese carrier; Bluetooth call
audio (HFP/SCO), call hold and a second call are missing; the headset
microphone is not switched.

## Install (Lumia 635, RM-974 / RM-975)

Cheip OS runs from a microSD card; Windows Phone stays on the internal
memory and is one boot menu change away. **Back up the phone first.** This
procedure is copied from the 636 port and has not been run on a 635.

1. **Unlock the bootloader** with
   [WPInternals](https://github.com/ReneLergner/WPinternals) (Windows),
   with the FFU of your RM-974/RM-975 and a donor FFU, as for the Lumia 735
   on the [install page](https://cheipstudio-cmyk.github.io/cheip-os/install.html).
2. **Add Cheip OS to the boot menu.** WPInternals > Switch to Mass Storage
   mode, then step 3 of the install page with **Lumia 735** selected: it
   copies the same BootShim and lk1st and adds the same boot menu entry. The
   original menu is kept as `EFIESP\efi\Microsoft\Boot\BCD.cheipbak`.
3. **Build the 635 image** on Linux (dtc 1.7.2 or later, debugfs, sfdisk,
   python3; no root):

   ```sh
   gh release download -R cheipstudio-cmyk/cheip-os -p dist-qcom-msm8226.img.xz
   xz -d dist-qcom-msm8226.img.xz
   sh devices/microsoft-moneypenny-lte/build.sh dist-qcom-msm8226.img
   ```

4. **Write it to the microSD** (8 GB or more, erased), with a card reader:
   `dd if=dist-qcom-msm8226.img of=/dev/sdX bs=4M conv=fsync`.
5. Restart (Power + Volume down). The first start grows the system to fill
   the card. If it stays in lk1st's fastboot window, `fastboot continue`
   boots Cheip OS.

**Back to Windows Phone:** in Mass Storage mode copy `BCD.cheipbak` over
`BCD` in `EFIESP\efi\Microsoft\Boot`.

**Automatic sleep** needs the device package: `doas apk add
cheip-device-microsoft-moneypenny-lte` once this folder is in the image's
package set.

## What's here

- [`device.json`](device.json): status (nothing verified yet), notes.
- [`dtb.py`](dtb.py): the 635 device tree from the kernel's Lumia 630 DTB.
- [`build.sh`](build.sh): puts that tree in the boot partition of the shared
  image.
- [`install.json`](install.json): install steps shown by the installer.
- [`pkg/`](pkg/): the package `cheip-device-microsoft-moneypenny-lte`:
  `cheip-sleep` (suspend-to-idle, called by the shell after 30 s with the
  screen off; log `/var/log/cheip-sleep.txt`; `touch
  /var/lib/cheip/no-sleep` switches it off) and `cheip-modem-setup` (copies
  the saved APN to the modem and makes it data-centric before its radio goes
  on; does nothing until the shared `cheip-firmware` hook calls it, which is
  not in main yet).

## Known issues (from the 636 port)

- On official main the shared stack pieces for VoLTE calls, GPS XTRA,
  headphone switching, modem data setup and the later sleep helpers are not
  active yet.
- The sound card registers late (about 80 s to 2 min after boot); sounds
  before that are silent.
- A kernel or boot-deploy update puts the stock 735 tree back;
  `cheip-bootfix` patches that tree, so the phone still boots but the
  moneypenny edits (touch reset, accelerometer matrix, WLED...) are lost
  until the 635 tree is written again. Per-device tree names are a shared
  change still pending.
- Edit the stock tree, never a tree already through `dtb-lumia.py`:
  decompiling it turns `cpu-release-addr` into a string and the phone boots
  on one core.
- dtc 1.7.0 writes string lists as one string with `\0` escapes, and
  compiling that back eats the "0"s of the accelerometer's mount matrix;
  use dtc 1.7.2 or later.
- If something on the PC talks to the lk1st fastboot device during its six
  second window, lk1st stays in fastboot: `fastboot continue` boots Cheip OS.

## Credits

The port folder, `dtb.py`, `build.sh`, the package helpers and the hardware
notes come from `ozero`'s Lumia 636 (RM-1027) port, PR #183. This 635 variant
only changes the model string, the install text and the documentation.
