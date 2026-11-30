import SwiftUI

struct ConnectionView: View {
    @EnvironmentObject private var coordinator: OBDCoordinator
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(scheme: colorScheme) }

    var body: some View {
        NavigationStack {
            List {
                // Bluetooth BLE Scanner Section
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Connection Status")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(coordinator.connectionBadgeText)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                        }
                        Spacer()
                        if coordinator.bleManager.state.isConnected {
                            Button("Disconnect", role: .destructive) {
                                coordinator.bleManager.disconnect()
                            }
                            .buttonStyle(.bordered)
                        } else if case .scanning = coordinator.bleManager.state {
                            Button("Stop") {
                                coordinator.bleManager.stopScanning()
                            }
                            .buttonStyle(.bordered)
                        } else {
                            Button("Scan BLE") {
                                coordinator.setDemoMode(false)
                                coordinator.bleManager.startScanning()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.cyan)
                            .foregroundStyle(theme.onCyanButton)
                        }
                    }

                    if !coordinator.bleManager.state.isConnected {
                        Button {
                            coordinator.setDemoMode(false)
                            coordinator.bleManager.reconnectLastDevice()
                        } label: {
                            Label("Reconnect Last Adapter", systemImage: "arrow.clockwise")
                        }
                    }

                    Picker("ECU Protocol", selection: Binding(
                        get: { coordinator.bleManager.preferredProtocol },
                        set: { coordinator.bleManager.preferredProtocol = $0 }
                    )) {
                        ForEach(ELMProtocolOption.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }

                    Toggle("Show Unnamed BLE Devices", isOn: Binding(
                        get: { coordinator.bleManager.showAllBLEDevices },
                        set: { coordinator.bleManager.showAllBLEDevices = $0 }
                    ))

                    ForEach(coordinator.bleManager.discoveredDevices) { device in
                        Button {
                            coordinator.setDemoMode(false)
                            coordinator.bleManager.connect(to: device)
                        } label: {
                            HStack {
                                Image(systemName: device.isLikelyOBD ? "antenna.radiowaves.left.and.right" : "cpu")
                                    .foregroundStyle(device.isLikelyOBD ? theme.mint : theme.cyan)
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(device.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(theme.primaryText)
                                        if device.isLikelyOBD {
                                            Text("OBD")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 1)
                                                .background(theme.mint.opacity(0.18), in: Capsule())
                                                .foregroundStyle(theme.mint)
                                        }
                                    }
                                    Text("Signal: \(device.rssi) dBm")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("Connect")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(theme.cyan)
                            }
                        }
                    }

                    if !coordinator.bleManager.commandLog.isEmpty {
                        DisclosureGroup("ELM327 Connection Log") {
                            VStack(alignment: .leading, spacing: 3) {
                                ForEach(Array(coordinator.bleManager.commandLog.suffix(12).enumerated()), id: \.offset) { _, line in
                                    Text(line)
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(line.hasPrefix("!") ? Color.red : (line.hasPrefix(">") ? theme.cyan : Color.secondary))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                } header: {
                    Text("Bluetooth LE ELM327 Adapter")
                } footer: {
                    Text("Do NOT pair in iPhone Settings — connect directly here via Scan BLE. Supports ELM327 BLE 4.0/5.0 dongles (FFF0/FFE0/18F0/Nordic/ISSC). Note: Older Bluetooth Classic 2.0/3.0 blue ELM327 dongles are blocked by iOS hardware restrictions.")
                }

                // Live Simulator Toggle
                Section {
                    Toggle(isOn: Binding(
                        get: { coordinator.isDemoMode },
                        set: { coordinator.setDemoMode($0) }
                    )) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Suzuki Alto 800 Demo Mode")
                                Text("Simulates UK town & A-road driving with live MAP Speed-Density MPG.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } icon: {
                            Image(systemName: "play.circle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                } header: {
                    Text("Testing & Preview")
                }

                // Vehicle Presets & Engine Calibration
                Section {
                    Menu {
                        ForEach(VehicleProfile.presets, id: \.name) { preset in
                            Button(preset.name) {
                                var updated = preset
                                updated.unitSystem = coordinator.profile.unitSystem
                                updated.fuelPricePerLiter = coordinator.profile.fuelPricePerLiter
                                updated.appearanceMode = coordinator.profile.appearanceMode
                                coordinator.profile = updated
                            }
                        }
                    } label: {
                        HStack {
                            Text("Vehicle Preset")
                            Spacer()
                            Text(coordinator.profile.name)
                                .foregroundStyle(theme.cyan)
                        }
                    }

                    Picker("Units", selection: $coordinator.profile.unitSystem) {
                        ForEach(UnitSystem.allCases) { unit in
                            Text(unit.rawValue).tag(unit)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Engine Displacement")
                            Spacer()
                            Text(String(format: "%.3f L (%d cc)", coordinator.profile.displacementLiters, Int(coordinator.profile.displacementLiters * 1000)))
                                .monospacedDigit()
                                .foregroundStyle(theme.cyan)
                        }
                        Slider(value: $coordinator.profile.displacementLiters, in: 0.65...2.0, step: 0.002)
                            .tint(theme.cyan)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Volumetric Efficiency (MPG Calibration)")
                            Spacer()
                            Text("\(Int((coordinator.profile.volumetricEfficiency * 100).rounded()))%")
                                .monospacedDigit()
                                .foregroundStyle(theme.mint)
                        }
                        Slider(value: $coordinator.profile.volumetricEfficiency, in: 0.65...0.98, step: 0.01)
                            .tint(theme.mint)
                    }

                    Stepper(value: $coordinator.profile.fuelTankLiters, in: 20...65, step: 1) {
                        HStack {
                            Text("Fuel Tank Capacity")
                            Spacer()
                            Text("\(Int(coordinator.profile.fuelTankLiters)) L")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    Stepper(value: $coordinator.profile.fuelPricePerLiter, in: 0.50...3.00, step: 0.02) {
                        HStack {
                            Text("Petrol Price")
                            Spacer()
                            Text(String(format: "%@%.2f / L", coordinator.profile.currencySymbol, coordinator.profile.fuelPricePerLiter))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    NavigationLink {
                        GearCalibrationView()
                    } label: {
                        HStack {
                            Label("Calibrate 5-Speed Gears", systemImage: "gearshape.2.fill")
                            Spacer()
                            Text("Tune G1–G5")
                                .font(.caption)
                                .foregroundStyle(theme.cyan)
                        }
                    }
                } header: {
                    Text("Alto 800 Cruz Calibration")
                } footer: {
                    Text("Because the 796cc Suzuki Alto 800 uses a MAP sensor instead of a MAF sensor, adjust Volumetric Efficiency (default 82%) slightly up or down after a full-tank fill-up to match pump-measured MPG within 1–2%.")
                }

                // Cockpit Preferences & Theme
                Section {
                    Picker("Appearance", selection: $coordinator.profile.appearanceMode) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }

                    Toggle(isOn: $coordinator.profile.keepScreenAwake) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Keep Screen Awake While Driving")
                            Text("Prevents iPhone from auto-locking while mounted on your dash. Even if turned off or locked manually, BLE mileage tracking keeps running in the background.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Stepper(value: $coordinator.profile.coolantWarningCelsius, in: 92...112, step: 1) {
                        HStack {
                            Text("Coolant Overheat Alert")
                            Spacer()
                            Text("\(Int(coordinator.profile.coolantWarningCelsius))°C")
                                .monospacedDigit()
                                .foregroundStyle(.orange)
                        }
                    }
                } header: {
                    Text("Cockpit, Theme & Safety")
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Connect & Setup")
        }
    }
}

/// Interactive 5-speed manual gear ratio calibration screen (supports both manual Speed + RPM entry and 1-tap Live Capture).
struct GearCalibrationView: View {
    @EnvironmentObject private var coordinator: OBDCoordinator
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedGear: Int = 4
    @State private var speedInput: String = "40"
    @State private var rpmInput: String = ""
    @State private var statusMessage: String?

    private var theme: AppTheme { AppTheme(scheme: colorScheme) }
    private var units: UnitSystem { coordinator.profile.unitSystem }
    private var liveRatio: Double? {
        guard coordinator.telemetry.speedKmh >= 4.0, coordinator.telemetry.rpm >= 950.0 else { return nil }
        return coordinator.telemetry.rpm / coordinator.telemetry.speedKmh
    }

    var body: some View {
        List {
            // Method 1: Enter Speed + RPM directly (works parked or anytime)
            Section {
                Picker("Gear to Calibrate", selection: $selectedGear) {
                    ForEach(1...5, id: \.self) { g in
                        Text("Gear \(g)").tag(g)
                    }
                }

                HStack {
                    Text("Steady Speed (\(units.speedUnit))")
                    Spacer()
                    TextField("e.g. 40", text: $speedInput)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }

                HStack {
                    Text("Engine RPM at that Speed")
                    Spacer()
                    TextField("e.g. 2200", text: $rpmInput)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }

                Button {
                    guard let spd = Double(speedInput.trimmingCharacters(in: .whitespaces)),
                          let rpm = Double(rpmInput.trimmingCharacters(in: .whitespaces)),
                          coordinator.setGearRatio(gear: selectedGear, rpm: rpm, displayedSpeed: spd) else {
                        statusMessage = "Enter a valid speed (≥ 2) and RPM (≥ 600)."
                        return
                    }
                    let saved = coordinator.profile.gearRatiosRPMPerKmh[selectedGear - 1]
                    statusMessage = String(format: "Saved Gear %d = %.1f RPM per km/h (from %.0f %@ @ %.0f RPM).",
                                           selectedGear, saved, spd, units.speedUnit, rpm)
                } label: {
                    Label("Calculate & Save Gear \(selectedGear)", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.cyan)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundStyle(theme.mint)
                }
            } header: {
                Text("Enter Steady Speed & RPM")
            } footer: {
                Text("Example: Drive at a steady 40 \(units.speedUnit) in 4th gear, note your RPM, then type both numbers above and tap Calculate & Save. Do this for gears 3, 4, and 5 for pinpoint accuracy.")
            }

            // Method 2: Live 1-Tap Capture (for passenger use while cruising steadily)
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Live Reading")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        let dispSpeed = units.convertSpeed(kmh: coordinator.telemetry.speedKmh)
                        Text(String(format: "%.0f %@ • %.0f RPM", dispSpeed, units.speedUnit, coordinator.telemetry.rpm))
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(theme.primaryText)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Detected")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(coordinator.telemetry.estimatedGear.map { "Gear \($0)" } ?? "Neutral")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(theme.mint)
                    }
                }

                ForEach(1...5, id: \.self) { gear in
                    let ratio = coordinator.profile.gearRatiosRPMPerKmh[gear - 1]
                    let refSpeedDisplay = referenceSpeed(for: gear)
                    let refSpeedKmh = (units == .ukImperial || units == .usImperial) ? (refSpeedDisplay / 0.621371) : refSpeedDisplay
                    let expectedRPM = ratio * refSpeedKmh

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gear \(gear)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.primaryText)
                            Text(String(format: "%.1f RPM/km/h  (%.0f %@ ≈ %.0f RPM)", ratio, refSpeedDisplay, units.speedUnit, expectedRPM))
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Capture") {
                            if coordinator.captureLiveGearRatio(gear: gear) {
                                let updated = coordinator.profile.gearRatiosRPMPerKmh[gear - 1]
                                statusMessage = String(format: "Captured live Gear %d = %.1f RPM/km/h.", gear, updated)
                            } else {
                                statusMessage = "Drive steadily above 5 km/h with OBD connected to capture live."
                            }
                        }
                        .font(.caption.weight(.bold))
                        .buttonStyle(.bordered)
                        .tint(theme.cyan)
                        .disabled(liveRatio == nil)
                    }
                }
            } header: {
                Text("Saved Gear Ratios & Live Capture")
            } footer: {
                Text("If Gear 4 shows as Gear 5, your actual Gear 4 ratio is lower than the default. Capture or enter Gear 3, 4, and 5 once and it will lock on accurately.")
            }

            // Reset Presets
            Section("Quick Presets") {
                Button("Reset to Alto 800 Defaults (148 / 92 / 57 / 39 / 32)") {
                    coordinator.profile.gearRatiosRPMPerKmh = VehicleProfile.alto800CruzUK.gearRatiosRPMPerKmh
                    statusMessage = "Reset gear ratios to Alto 800 defaults."
                }
                Button("Use Taller UK Alto 1.0 Ratios (135 / 81 / 51 / 36 / 29)") {
                    coordinator.profile.gearRatiosRPMPerKmh = VehicleProfile.alto1000UK.gearRatiosRPMPerKmh
                    statusMessage = "Applied taller UK Alto 1.0 gear ratios (keeping your 0.796L displacement)."
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Gear Calibration")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func referenceSpeed(for gear: Int) -> Double {
        let isMPH = (units == .ukImperial || units == .usImperial)
        switch gear {
        case 1: return isMPH ? 10 : 15
        case 2: return isMPH ? 20 : 30
        case 3: return isMPH ? 30 : 50
        case 4: return isMPH ? 40 : 60
        default: return isMPH ? 50 : 80
        }
    }
}
