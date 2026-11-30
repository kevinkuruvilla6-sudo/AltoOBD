# Alto OBD Dashboard (iOS / SwiftUI)

A native iOS SwiftUI OBD-II cockpit dashboard tailored for the **UK Suzuki Alto 1.0 K10B (996 cc)** — with built-in support for the **Suzuki Alto 800 F8D (796 cc)** and any standard EOBD petrol vehicle.

---

## Features

### 1. Live Cockpit Dashboard
- **Custom Vector Gauges:** Speedometer (`mph` or `km/h`) and Tachometer with `6,200 RPM` K10B redline and smart gear-shift hints (`GEAR 4`, `SHIFT → 5`, etc.).
- **Calculated 5-Speed Manual Gear Indicator (`Neutral`, `Gear 1`–`Gear 5`):** Automatically detects the engaged gear from raw ECU `RPM ÷ Speed (km/h)` with a 2-reading anti-flicker filter, Neutral / clutch-in detection, and an in-app **Calibrate 5-Speed Gears** tool (works identically in UK `mph` and Metric `km/h`).
- **Accurate Mileage Without a MAF Sensor:** Small 3-cylinder Suzuki ECUs typically expose **MAP (`010B`) + IAT (`010F`) + RPM (`010C`)** rather than a Mass Air Flow sensor. The app automatically uses MAF if present and falls back to **Speed-Density fuel math** (`0.996 L` K10B default, `85%` MPG Calibration, plus live Short/Long Term Fuel Trim correction).
- **Exhaust & Emissions ($\text{CO}_2$ + Smoke / Rich-Burn Risk):**
  - Calculates live **`g CO₂/km`**, **`g/min`**, **Trip `kg CO₂`**, and **Lifetime `kg CO₂`** from petrol burn (`2.31 kg CO₂` per litre).
  - Estimates a **0–100% Smoke / Combustion Cleanliness Risk** (`Clean Burn`, `Cold Warmup`, `Elevated Output`, `Rich / High Risk`) using coolant warmup (`< 65°C` cold catalyst), rich/lean fuel trims (`STFT + LTFT`), heavy engine load enrichment, and Check Engine status. *(Note: Petrol OBD-II ECUs have no physical tailpipe soot sensor, so smoke risk is an ECU-derived estimate.)*
- **Live Engine & Electrical Health Grid:** Coolant Temperature (with overheat alert), Battery / Alternator Voltage (`0142` with `ATRV` fallback), Engine Load, Throttle Position, Manifold Pressure (`MAP`), Intake Air Temp (`IAT`), Short/Long Term Fuel Trims, Ignition Timing, **O2 Lambda Sensor (`B1S1`)**, **Fuel System Loop (`Closed` / `Open`)**, **Intake Vacuum (`Baro - MAP`)**, and **Current Gear**.

### 2. Background Tracking, Average Mileage Trend & Saved Trip Graphs
- **Tracks While iPhone Is Locked:** Uses iOS `UIBackgroundModes` (`bluetooth-central`) and `CoreBluetooth` state restoration so live distance, fuel burned, $\text{CO}_2$, and the mileage trend continue updating even when your iPhone is locked in your pocket. Active trips auto-checkpoint every 10 seconds.
- **Smooth Average Mileage Trend (`Avg` / `Live` Toggle + Gear Dots):** Plots your cumulative running **Average MPG** by default (avoiding `200 MPG` coasting spikes), with an **`Avg / Live`** toggle and toggleable color-coded **Gear dots (`G1`–`G5`)** showing how gear choice lifts your average economy.
- **Mileage by Gear (1–5) Bar Chart:** Compares average MPG / km/L across gears 1 through 5.
- **Tappable Saved Trips Popup:** Tap **Save & Reset** to store a trip, then tap any saved trip row to open a full **Trip Summary** popup with interactive **Average Mileage**, **Mileage by Gear**, and **Speed & RPM** graphs plus complete trip statistics.

### 3. Diagnostics & UK MOT Readiness
- **UK MOT / Emissions Readiness Monitors (`0101`):** Displays live readiness status (`OK` / `Wait`) for Misfire, Fuel System, Components, Catalyst, EVAP System, O2 Sensor, and O2 Heater.
- **Fault Code Scanner & Clearer:** Reads Stored (`Mode 03`) and Pending (`Mode 07`) DTCs with a built-in offline Suzuki / EOBD fault description database, plus Mode `04` code clearing with safety confirmation.
- **Supported PIDs & ELM327 Terminal:** Auto-detects supported ECU sensors and includes a raw AT command console (`ATI`, `ATRV`, `ATDP`, `010C`, `0902`, etc.).

### 4. Built-In Demo Mode & Adaptive Theme
- **Demo Mode:** Preview every gauge, live gear shift, $\text{CO}_2$/smoke meter, average mileage curve, and simulated fault alert indoors (**Connect → Suzuki Alto Demo Mode**).
- **Light, Dark & Auto (iPhone) Appearance:** Choose under **Connect → Cockpit, Theme & Safety → Appearance**. **Light Mode** uses crisp silver-mist/white cards and high-contrast teal/emerald accents for bright daylight driving; **Dark Mode** keeps the deep obsidian night-cockpit layout; **Auto (iPhone)** follows iOS automatically.

---

## Calculated 5-Speed Gear Logic (UK 996 cc K10B `mph` Reference)

Under the international OBD-II standard (`PID 01 0D`), all ECUs transmit raw speed in **`km/h`** (even on UK `mph` cars). The app defaults to the factory UK **Suzuki Alto 1.0 K10B (996 cc, 155/65 R14 tyres, 4.105 final drive)** ratios and includes an in-app **Connect → Calibrate 5-Speed Gears** tool (enter steady `mph` + `RPM`, or 1-tap **Capture** live) plus a `796 cc F8D` preset:

| Gear | Target (`RPM / km/h`) | Equivalent (`RPM / mph`) | Example UK Speed & RPM |
| :---: | :---: | :---: | :--- |
| **1st** | `138.6` | `~223` | `10 mph` → `~2,230 RPM` |
| **2nd** | `74.4` | `~120` | `20 mph` → `~2,400 RPM` |
| **3rd** | `50.0` | `~80.5` | `30 mph` → `~2,415 RPM` |
| **4th** | `35.7` | `~57.5` | `40 mph` → `~2,300 RPM` |
| **5th** | `29.6` | `~47.6` | `50 mph` → `~2,380 RPM` / `70 mph` → `~3,330 RPM` |

*(Stopped `< 4 km/h` or `< 950 RPM` / clutch pressed reports **Neutral**.)*

---

## Bluetooth OBD-II Adapter & Splitter Compatibility

- **iOS BLE Requirement:** Apple `CoreBluetooth` requires a **Bluetooth Low Energy (BLE 4.0 / 5.0)** ELM327 adapter (e.g., *Veepeak OBDCheck BLE*, *Vgate iCar Pro BLE 4.0*, *OBDLink CX*, *LELink*, or BLE ELM327 v1.5/v2.1 dongles). Older **Bluetooth Classic 2.0/3.0** blue mini dongles are blocked by iOS.
- **Do NOT pair in iPhone Settings → Bluetooth:** Turn ignition ON, open **Alto OBD → Connect**, and tap **Scan BLE** directly inside the app (or tap **Reconnect Last Adapter** on future drives).
- **Broad ELM327 BLE Support:** Automatically discovers `FFF0`, `FFE0` (HM-10/CC2541/JDY-23), `18F0`, `AE30`/`AF30`, LELink, Nordic UART, and ISSC Transparent UART services with clone-safe `ATZ` / `ATI` initialization and `ATSP0` auto-protocol detection.
- **Using an OBD-II Splitter:** Always test the BLE adapter solo first. If sharing the port with another active OBD display on a passive Y-splitter causes flickering/dropouts, use an active or switched OBD-II splitter to prevent bus collisions. Pin 16 (`+12V`) is typically always live when parked — use an auto-sleep BLE adapter or unplug if parked for several days.

---

## Installing on iPhone Without a Mac (Windows + GitHub Actions + Sideloadly)

This repository includes a GitHub Actions workflow (`.github/workflows/build-ipa.yml`) that uses XcodeGen on GitHub's free macOS runners to build **`AltoOBDDashboard.ipa`** automatically on every push to `main`.

### 1. Build & Download the `.ipa`
1. Push your changes to GitHub (`git push`).
2. Open the **Actions** tab → click the latest green **Build iOS IPA (Unsigned)** run → click **Summary** (top-left).
3. Scroll to **Artifacts** and download **`AltoOBDDashboard-iOS-IPA`**, then unzip it to get **`AltoOBDDashboard.ipa`**.

### 2. Install onto iPhone from Windows
1. Install **[Sideloadly](https://sideloadly.io/)** along with Apple's direct web installers for **iTunes** and **iCloud** (not the Microsoft Store versions).
2. Connect your iPhone via USB, tap **Trust This Computer**, drag **`AltoOBDDashboard.ipa`** into Sideloadly, enter your Apple ID (free account works), and click **Start**.
3. On your iPhone:
   - **Settings → General → VPN & Device Management** → tap your Apple ID → **Trust**.
   - **Settings → Privacy & Security → Developer Mode** → toggle **ON** (reboots once).

### 3. Automatic Wi-Fi Refresh (No Cable Every 7 Days)
Free Apple ID certificates expire after 7 days. To renew automatically over Wi-Fi:
1. Connect iPhone via USB, open **iTunes**, click the small **iPhone icon** next to `♫ Music`, scroll to **Options**, tick **"Sync with this iPhone over Wi-Fi"** (leave *"Automatically sync when connected"* unchecked), and click **Apply**.
2. Keep **Sideloadly Daemon** running in your Windows system tray (default **Refresh timeout: 96 hrs** automatically renews **Alto OBD** every 4 days whenever your PC and iPhone share the same Wi-Fi).

*(If you have a Mac with Xcode 15+, you can also open `AltoOBDDashboard.xcodeproj` or run `xcodegen generate`, select your Apple ID Team under Signing & Capabilities, and press `Cmd + R`.)*

---

## Calibrating MPG to Match the Petrol Pump
The app computes **Average MPG** using **Total Distance Driven ÷ Total Fuel Burned** (integrated every ~0.3s from engine airflow + fuel trims, including idling in traffic). To calibrate it within ~1–3% of the petrol pump:
1. Fill your petrol tank full and tap **Save & Reset** on the **Mileage** tab.
2. Drive normally, refill to full, and compare litres pumped against **Fuel Burned** in the app.
3. In **Connect → Vehicle & Calibration**, adjust **MPG Calibration** (default `85%` for 996 cc K10B):
   - Pump took *more* litres than the app reported → slide **up** slightly (e.g. `85% → 89%`).
   - Pump took *fewer* litres than the app reported → slide **down** slightly (e.g. `85% → 81%`).

## Cockpit Setting: Keep Screen Awake While Driving
- **ON:** Prevents your iPhone from auto-locking while mounted on the dashboard.
- **OFF:** Lets your iPhone lock normally to save battery — background Bluetooth tracking continues recording live mileage and economy trends while locked.
