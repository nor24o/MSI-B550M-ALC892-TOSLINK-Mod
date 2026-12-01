# MSI B550M PRO-VDH (Realtek ALC892) — Native TOSLINK Optical S/PDIF Mod

Unlock the hidden **S/PDIF Optical Output (HDA Node `0x1E` / Pin 48 `SPDIFO`)** on motherboards with a **Realtek ALC892** codec (tested on **MSI B550M PRO-VDH / MS-7C95**) where the OEM omitted the rear TOSLINK jack and disabled Node `0x1E` (`0x411111F0`) in BIOS.

Connect directly to an external soundbar or DAC (e.g. **Bose SoundTouch 300**) over pure digital optical audio — with **no USB dongle, no PCIe sound card, and no phantom HDMI display**.

![ALC892 TOSLINK Wiring Schematic](alc892_toslink_schematic.png)

---

## Repository Contents

| File | Purpose |
| :--- | :--- |
| `alc892_toslink_schematic.png` | Full Realtek ALC892 (48-LQFP) pinout & 3-pin TOSLINK transmitter schematic |
| `Install-Startup-Task.bat` | One-click installer (auto-elevates): registers the `ALC892_SPDIF_Unlock` `SYSTEM` startup task and immediately unlocks S/PDIF |
| `ensure_alc892_spdif.ps1` | Self-healing PowerShell script — dynamically locates the active `VEN_10EC&DEV_0892` registry key and Node `0x1E` verb slots across reboots and Windows Updates |
| `Uninstall-Startup-Task.bat` | Cleanly removes the scheduled startup task |
| `enable_alc892_spdif.reg` | Manual Windows Registry override (HDA Node `0x1E` → `0x01451150`) |
| `restore_alc892_defaults.reg` | One-click rollback to factory BIOS defaults (`0x411111F0`) |
| `WIRING_GUIDE.md` | Detailed hardware wiring, multimeter checks, and transmitter voltage reference |

---

## Quick Start

### 1. Software Unlock (Verify Before Soldering)
1. In BIOS Setup, make sure **HD Audio Controller** is **Enabled** (so `HDAUDIO\FUNC_01&VEN_10EC&DEV_0892` enumerates with Microsoft's inbox `HdAudio.sys` driver).
2. Double-click **`Install-Startup-Task.bat`** and accept the Administrator prompt.
   * Sets **Node `0x1E` (`SPDIF-OUT`)** Configuration Default from `0x411111F0` (disabled) → **`0x01451150`** (Connected Jack, Rear External, S/PDIF Out, Optical, Black, Jack Detect Override = `1`, Association `5`, Sequence `0`).
   * Sets `GlobalSettings\SendFakePcxCfgDefVerbs = 1` and `SpdifOutputEchosRearRenderWhenNoAc3 = 0` so **Digital Audio (S/PDIF)** appears as an independent, always-ready playback device.
   * Registers a silent `SYSTEM` startup task that only touches the registry if a Windows Update ever resets or renumbers the audio class key.
3. Confirm **`Digital Audio (S/PDIF) (High Definition Audio Device)`** appears in Windows Sound playback devices.

### 2. Hardware Mod
See **[WIRING_GUIDE.md](WIRING_GUIDE.md)** and the schematic above:
* Tap **Realtek ALC892 Pin 48 (`SPDIFO`)** through a **47 Ω – 75 Ω** series damping resistor to **`VIN`** of a 3-pin TOSLINK optical transmitter (`PLT133`, `TOTX147PL`, `TOTX173`, `TOTX177`, or `DLT1160`).
* Power the transmitter from a clean PC rail matching its exact datasheet voltage (**3.3 V** or **5 V**, never from ALC892 Pin 1 `DVDD`) with a **0.1 µF** ceramic decoupling capacitor across `VCC` and `GND`.
* Play audio to **`Digital Audio (S/PDIF)`**, confirm the steady red 650 nm optical glow inside the TOSLINK socket, and connect your optical cable to the soundbar.

---

## HDA Verb Reference (Node `0x1E`, `CAd = 0`)

| Byte | HDA Verb | Payload | Meaning | 32-bit Verb | Registry (`REG_BINARY`, LE) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Byte 0 | `0x71C` | `0x50` | Association `5` (unused), Sequence `0` | `0x01E71C50` | `50 1C E7 01` |
| Byte 1 | `0x71D` | `0x11` | Black (`1`), Jack Detect Override = `1` | `0x01E71D11` | `11 1D E7 01` |
| Byte 2 | `0x71E` | `0x45` | Default Device = SPDIF Out (`4`), Optical (`5`) | `0x01E71E45` | `45 1E E7 01` |
| Byte 3 | `0x71F` | `0x01` | Port Connected = Jack (`00`), Rear External (`01`) | `0x01E71F01` | `01 1F E7 01` |
