# Hardware Wiring Guide: MSI B550M PRO-VDH (ALC892) → TOSLINK Optical Transmitter

![ALC892 TOSLINK Wiring Schematic](alc892_toslink_schematic.png)

---

## 1. Locate Realtek ALC892 Pin 48 (`SPDIFO`)
* Locate the 48-pin square **Realtek ALC892** IC (48-LQFP) near the bottom-left audio section of the motherboard.
* Find the **Pin 1 dot / chamfered corner** on the package. Pins count **counter-clockwise** (12 pins per side):
  * **Pin 1** = `DVDD` (+3.3 V digital supply — reference only; do **not** power the TOSLINK transmitter from here).
  * **Pin 47** = `EAPD / SPDIFI` *(immediately adjacent to Pin 48 — do **not** bridge)*.
  * **Pin 48** = **`SPDIFO`** (Primary S/PDIF Digital Out, 3.3 V CMOS, HDA Node `0x1E` — directly around the corner from Pin 1).

### Multimeter Sanity Check (Before Soldering)
With the PC powered on and audio playing to **`Digital Audio (S/PDIF)`**:
1. Measure **Pin 1 → GND** (metal I/O shield / mounting screw): should read steady **+3.30 V DC**.
2. Measure **Pin 48 → GND**: should read **~1.65 V DC** (DC average of the 3.3 V 50%-duty BMC S/PDIF square wave).
3. Inspect Pin 48 under magnification first — if a PCB trace routes to an unpopulated SMD resistor pad or test via, solder there instead of directly onto the 0.5 mm IC leg.

---

## 2. Select & Wire Your 3-Pin TOSLINK Optical Transmitter

> **Important:** Use a **Transmitter** (650 nm red LED emitter such as `PLT133`, `TOTX147PL`, `TOTX173`, `TOTX177`, `DLT1160`) — **not** an optical Receiver (`PLR135`, `TORX...`, `DLR1160`).

### Supply Voltage Check (`VCC`)

| Module Example | Supply Voltage (`VCC`) | Recommended PC Power Tap |
| :--- | :--- | :--- |
| **Everlight `PLT133` / `PLT133-T10W`** | **3.0 V – 5.0 V** (3.3 V or 5 V safe) | Internal USB 2.0 header (`+5 V`) or SATA orange (`+3.3 V`) |
| **Toshiba `TOTX147` / `TOTX147PL`** | **3.3 V ONLY** (2.7–3.6 V; **5 V destroys it**) | PSU SATA **orange** wire (`+3.3 V`) |
| **Toshiba `TOTX173` / `TOTX177`** | **5.0 V** (TTL input reads 3.3 V logic HIGH) | Internal USB 2.0 header (`JUSB1`/`JUSB2` Pin 1/2) or SATA **red** (`+5 V`) |
| **Everlight `DLT1160`** | **3.0 V – 5.0 V** | `+3.3 V` or `+5 V` |

### Connections
1. **Data (`VIN`, Pin 3):** ALC892 **Pin 48 (`SPDIFO`)** → **47 Ω – 75 Ω** series damping resistor → Transmitter **`VIN`** *(keep lead short)*.
2. **Power (`VCC`, Pin 2):** Clean **+3.3 V** or **+5 V** rail (matching your module's datasheet) → Transmitter **`VCC`**.
3. **Ground (`GND`, Pin 1):** Motherboard / PSU **GND** (`JUSB1`/`JUSB2` Pin 7/8 or SATA **black** wire) → Transmitter **`GND`**.
4. **Decoupling Capacitor (`C1`):** Solder a **0.1 µF (100 nF) ceramic capacitor** directly across the transmitter's **`VCC`** and **`GND`** pins.

*(Always verify your specific part's datasheet for physical pin order before powering on.)*

---

## 3. Bring-Up & Verification
1. Power on the PC (leave the optical cable unplugged first).
2. Play audio to **`Digital Audio (S/PDIF)`** in Windows.
3. Look into the TOSLINK jack — you should see a **bright steady red LED glow**.
4. Connect your optical cable to the **Bose SoundTouch 300** (TV / Optical input).
5. *(Optional)* In **Sound Control Panel → Digital Audio (S/PDIF) → Properties → Supported Formats**, enable **44.1 kHz / 48.0 kHz** and **Dolby Digital / DTS** passthrough if desired.
