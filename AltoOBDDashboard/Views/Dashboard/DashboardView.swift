import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var coordinator: OBDCoordinator
    @EnvironmentObject private var tripStore: TripStore
    @Environment(\.colorScheme) private var colorScheme

    var onOpenConnect: () -> Void
    var onOpenDiagnostics: () -> Void

    private var units: UnitSystem { coordinator.profile.unitSystem }
    private var snap: TelemetrySnapshot { coordinator.telemetry }
    private var theme: AppTheme { AppTheme(scheme: colorScheme) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerStatusBar

                    // Active critical / warning banners (coolant overheat, battery, MIL)
                    let alerts = snap.activeAlerts(for: coordinator.profile)
                    if !alerts.isEmpty {
                        VStack(spacing: 8) {
                            ForEach(alerts) { alert in
                                alertBanner(alert)
                            }
                        }
                    }

                    // Quick start banner if not connected yet
                    if !coordinator.isLiveOrSimulated {
                        notConnectedCard
                    }

                    // Primary Dual Gauges (Speedometer + Tachometer)
                    HStack(spacing: 14) {
                        let displaySpeed = units.convertSpeed(kmh: snap.speedKmh)
                        CircularGaugeView(
                            title: "Speed",
                            value: displaySpeed,
                            formattedValue: "\(Int(displaySpeed.rounded()))",
                            unit: units.speedUnit,
                            minValue: 0,
                            maxValue: units.maxSpeedGauge,
                            accentColor: theme.cyan
                        )
                        .padding(8)
                        .background(theme.cardBackground)

                        CircularGaugeView(
                            title: "Engine",
                            value: snap.rpm,
                            formattedValue: "\(Int(snap.rpm.rounded()))",
                            unit: "RPM",
                            minValue: 0,
                            maxValue: coordinator.profile.maxGaugeRPM,
                            warningThreshold: coordinator.profile.redlineRPM,
                            accentColor: theme.mint,
                            subtitle: snap.shiftAdvice
                        )
                        .padding(8)
                        .background(theme.cardBackground)
                    }

                    // Prominent Mileage & Fuel Economy Card
                    mileageHeroCard

                    // Exhaust CO2 & Combustion Cleanliness / Smoke Risk Card
                    emissionsCard

                    // Vital Engine & Electrical Health Grid
                    vitalsGridSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        Text(coordinator.profile.name)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(theme.primaryText)
                        Text(coordinator.bleManager.detectedProtocolName == "Auto" && coordinator.isDemoMode
                             ? "996cc K10B • MAP Speed-Density"
                             : "\(Int((coordinator.profile.displacementLiters * 1000).rounded()))cc • \(coordinator.bleManager.detectedProtocolName)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    // MARK: - Subviews

    private var headerStatusBar: some View {
        HStack {
            Button(action: onOpenConnect) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 9, height: 9)
                    Text(coordinator.connectionBadgeText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(theme.subtleSurface, in: Capsule())
            }

            Spacer()

            if coordinator.isLiveOrSimulated {
                Text(snap.fuelSource.rawValue)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(theme.cyan.opacity(theme.isDark ? 0.15 : 0.12), in: Capsule())
                    .foregroundStyle(theme.cyan)
            } else {
                Button("Try Demo") {
                    coordinator.setDemoMode(true)
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(theme.cyan.opacity(theme.isDark ? 0.20 : 0.14), in: Capsule())
                .foregroundStyle(theme.cyan)
            }
        }
    }

    private var notConnectedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "car.badge.gearshape.fill")
                    .font(.title2)
                    .foregroundStyle(theme.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect Your Bluetooth OBD-II")
                        .font(.headline)
                        .foregroundStyle(theme.primaryText)
                    Text("Plug into the Alto 800 OBD port under the steering column and turn ignition ON.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 10) {
                Button(action: onOpenConnect) {
                    Label("Scan BLE Adapter", systemImage: "dot.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(theme.cyan, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(theme.onCyanButton)
                }
                Button {
                    coordinator.setDemoMode(true)
                } label: {
                    Label("Alto 800 Demo", systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(theme.subtleSurface, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(theme.primaryText)
                }
            }
        }
        .padding(14)
        .background(theme.cardBackground)
    }

    private var mileageHeroCard: some View {
        let liveEcon = units.convertEconomy(kmPerLiter: snap.smoothedKmPerLiter)
        let tripEcon = units.convertEconomy(kmPerLiter: tripStore.currentTrip.averageKmPerLiter)
        let estRange = coordinator.estimatedRangeKm.map { units.convertDistance(km: $0) }

        return VStack(spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("LIVE MILEAGE", systemImage: "fuelpump.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.cyan)
                        .tracking(0.8)

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(liveEcon.map { String(format: "%.1f", $0) } ?? "--.-")
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.primaryText)
                        Text(units.economyUnit)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    Text("TRIP AVG")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(tripEcon.map { String(format: "%.1f %@", $0, units.economyUnit) } ?? "--")
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(theme.mint)

                    Text(String(format: "%.2f L/h burn", snap.fuelFlowLitersPerHour))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }

            // Eco Driving Score Bar
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Eco Driving Score")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(snap.ecoScore)/100")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(ecoColor(score: snap.ecoScore))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.track)
                        Capsule()
                            .fill(ecoColor(score: snap.ecoScore))
                            .frame(width: geo.size.width * CGFloat(snap.ecoScore) / 100.0)
                            .animation(.easeOut(duration: 0.3), value: snap.ecoScore)
                    }
                }
                .frame(height: 8)
            }

            Divider().overlay(theme.divider)

            HStack {
                miniStat(
                    title: "Trip Dist",
                    value: String(format: "%.2f %@", units.convertDistance(km: tripStore.currentTrip.distanceKm), units.distanceUnit)
                )
                Spacer()
                miniStat(
                    title: "Fuel Used",
                    value: String(format: "%.2f L", tripStore.currentTrip.fuelUsedLiters)
                )
                Spacer()
                miniStat(
                    title: "Est. Cost",
                    value: String(format: "%@%.2f", coordinator.profile.currencySymbol, tripStore.currentTrip.estimatedFuelCost)
                )
                Spacer()
                miniStat(
                    title: "Est. Range",
                    value: estRange.map { String(format: "%.0f %@", $0, units.distanceUnit) } ?? "--"
                )
            }
        }
        .padding(16)
        .background(theme.cardBackground)
    }

    private var emissionsCard: some View {
        let badgeColor = exhaustColor(for: snap.exhaustCleanliness)
        let tripCO2g = tripStore.currentTrip.totalCO2Kg * 1000.0
        let tripCO2Text = tripStore.currentTrip.totalCO2Kg >= 1.0
            ? String(format: "%.2f kg", tripStore.currentTrip.totalCO2Kg)
            : String(format: "%.0f g", tripCO2g)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("EXHAUST & EMISSIONS", systemImage: "smoke.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(badgeColor)
                    .tracking(0.8)
                Spacer()
                Text(snap.exhaustCleanliness.rawValue)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(badgeColor.opacity(theme.isDark ? 0.20 : 0.14), in: Capsule())
                    .foregroundStyle(badgeColor)
            }

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(snap.co2GramsPerKm.map { String(format: "%.0f", $0) } ?? "--")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(theme.primaryText)
                        Text("g CO₂/km")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Text(String(format: "%.0f g/min live • Trip: %@", snap.co2GramsPerMinute, tripCO2Text))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("SMOKE / RICH RISK")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text("\(snap.smokeRiskScore)%")
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(badgeColor)
                    Text(snap.exhaustFactor)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.track)
                    Capsule()
                        .fill(badgeColor)
                        .frame(width: geo.size.width * CGFloat(snap.smokeRiskScore) / 100.0)
                        .animation(.easeOut(duration: 0.3), value: snap.smokeRiskScore)
                }
            }
            .frame(height: 7)

            Text("CO₂ calculated from petrol burn (2.31 kg/L). Smoke risk estimated from coolant warmup, fuel trims & load (no physical tailpipe soot sensor on petrol OBD-II).")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(theme.cardBackground)
    }

    private func exhaustColor(for state: ELM327Parser.ExhaustCleanliness) -> Color {
        switch state {
        case .clean: return .green
        case .warmingUp: return theme.cyan
        case .elevated: return .orange
        case .highRisk: return .red
        }
    }

    private var vitalsGridSection: some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

        return VStack(alignment: .leading, spacing: 10) {
            Text("ENGINE & ELECTRICAL VITALS")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .tracking(0.8)
                .padding(.leading, 4)

            LazyVGrid(columns: columns, spacing: 12) {
                // Coolant Temperature
                vitalTile(
                    icon: "thermometer.medium",
                    title: "Coolant Temp",
                    value: snap.coolantTempCelsius.map {
                        String(format: "%.0f%@", units.convertTemperature(celsius: $0), units.temperatureUnit)
                    } ?? "--",
                    subtitle: coolantStatusText(snap.coolantTempCelsius),
                    tint: coolantColor(snap.coolantTempCelsius)
                )

                // Battery / Alternator Voltage
                vitalTile(
                    icon: "bolt.car.fill",
                    title: "Battery / Alt",
                    value: snap.batteryVoltage.map { String(format: "%.2f V", $0) } ?? "--",
                    subtitle: batteryStatusText(snap.batteryVoltage),
                    tint: batteryColor(snap.batteryVoltage)
                )

                // Engine Load
                vitalTile(
                    icon: "gauge.with.needle",
                    title: "Engine Load",
                    value: String(format: "%.0f%%", snap.engineLoadPercent),
                    subtitle: snap.engineLoadPercent > 80 ? "High Demand" : "Normal",
                    tint: snap.engineLoadPercent > 80 ? .orange : theme.cyan
                )

                // Throttle Position
                vitalTile(
                    icon: "dial.high.fill",
                    title: "Throttle",
                    value: String(format: "%.0f%%", snap.throttlePositionPercent),
                    subtitle: snap.throttlePositionPercent < 15 ? "Idle / Coast" : "Active",
                    tint: theme.mint
                )

                // Intake Manifold Pressure (MAP)
                vitalTile(
                    icon: "wind",
                    title: "Manifold (MAP)",
                    value: snap.manifoldPressureKpa.map { String(format: "%.0f kPa", $0) } ?? "--",
                    subtitle: "Vacuum / Load",
                    tint: .indigo
                )

                // Intake Air Temperature (IAT)
                vitalTile(
                    icon: "aqi.medium",
                    title: "Intake Air",
                    value: snap.intakeAirTempCelsius.map {
                        String(format: "%.0f%@", units.convertTemperature(celsius: $0), units.temperatureUnit)
                    } ?? "--",
                    subtitle: "Air Density Sensor",
                    tint: .teal
                )

                // Fuel Trims (Mixture Health)
                let stftStr = snap.shortTermFuelTrimPercent.map { String(format: "%+.1f%%", $0) } ?? "--"
                let ltftStr = snap.longTermFuelTrimPercent.map { String(format: "%+.1f%%", $0) } ?? "--"
                vitalTile(
                    icon: "drop.halffull",
                    title: "Fuel Trim (S/L)",
                    value: "\(stftStr) / \(ltftStr)",
                    subtitle: fuelTrimStatus(ltft: snap.longTermFuelTrimPercent),
                    tint: abs(snap.longTermFuelTrimPercent ?? 0) > 10 ? .orange : .green
                )

                // Ignition Timing / Run Time
                vitalTile(
                    icon: "sparkle",
                    title: "Ignition Timing",
                    value: snap.timingAdvanceDegrees.map { String(format: "%.1f°", $0) } ?? "--",
                    subtitle: "Run \(formatDuration(snap.runTimeSeconds))",
                    tint: .purple
                )

                // Upstream O2 Lambda Sensor Voltage (B1S1)
                vitalTile(
                    icon: "waveform.path.ecg",
                    title: "O2 Lambda (B1S1)",
                    value: snap.o2SensorB1S1Voltage.map { String(format: "%.2f V", $0) } ?? "--",
                    subtitle: o2StatusText(snap.o2SensorB1S1Voltage),
                    tint: o2Color(snap.o2SensorB1S1Voltage)
                )

                // Fuel System Control Loop (Closed vs Open Loop)
                vitalTile(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Fuel Loop",
                    value: snap.fuelSystemLoop.map { $0.replacingOccurrences(of: " (O2)", with: "") } ?? "--",
                    subtitle: (snap.fuelSystemLoop?.contains("Closed") ?? false) ? "O2 Efficient Control" : "Warmup / Load Mode",
                    tint: (snap.fuelSystemLoop?.contains("Closed") ?? false) ? .green : .orange
                )

                // Engine Manifold Vacuum (Baro - MAP)
                vitalTile(
                    icon: "gauge.low",
                    title: "Intake Vacuum",
                    value: snap.manifoldVacuumKpa.map { String(format: "%.0f kPa", $0) } ?? "--",
                    subtitle: vacuumStatusText(vacuum: snap.manifoldVacuumKpa, rpm: snap.rpm),
                    tint: theme.cyan
                )

                // Calculated Manual Gear Position (from RPM / Speed ratio)
                vitalTile(
                    icon: "gearshape.2.fill",
                    title: "Current Gear",
                    value: snap.estimatedGear.map { "Gear \($0)" } ?? "Neutral",
                    subtitle: snap.shiftAdvice ?? (snap.speedKmh < 4 ? "Stopped / Idle" : "Clutch / Coast"),
                    tint: snap.estimatedGear == 5 ? theme.mint : theme.cyan
                )
            }
        }
    }

    private func alertBanner(_ alert: VehicleAlert) -> some View {
        let color: Color = alert.level == .critical ? .red : .orange
        return Button(action: onOpenDiagnostics) {
            HStack(spacing: 12) {
                Image(systemName: alert.systemImage)
                    .font(.title3)
                    .foregroundStyle(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(alert.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.primaryText)
                    Text(alert.message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(color.opacity(theme.isDark ? 0.20 : 0.12), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.55), lineWidth: 1))
        }
    }

    private func vitalTile(icon: String, title: String, value: String, subtitle: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(theme.primaryText)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Text(subtitle)
                .font(.caption2.weight(.medium))
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(theme.cardBackground)
    }

    private func miniStat(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(theme.primaryText)
        }
    }

    // MARK: - Formatting & Status Helpers

    private var statusDotColor: Color {
        if coordinator.isDemoMode { return .orange }
        switch coordinator.bleManager.state {
        case .connected: return .green
        case .connecting, .initializingELM, .scanning: return theme.amber
        default: return .red
        }
    }

    private func ecoColor(score: Int) -> Color {
        if score >= 75 { return .green }
        if score >= 45 { return theme.amber }
        return .orange
    }

    private func coolantColor(_ tempC: Double?) -> Color {
        guard let t = tempC else { return .secondary }
        if t < 60 { return .blue }
        if t >= coordinator.profile.coolantWarningCelsius { return .red }
        if t >= 96 { return .orange }
        return .green
    }

    private func coolantStatusText(_ tempC: Double?) -> String {
        guard let t = tempC else { return "Waiting…" }
        if t < 60 { return "Cold Engine" }
        if t >= coordinator.profile.coolantWarningCelsius { return "OVERHEATING" }
        if t >= 96 { return "Warm / Fan On" }
        return "Optimal"
    }

    private func batteryColor(_ volts: Double?) -> Color {
        guard let v = volts else { return .secondary }
        if v < 11.8 || v > 15.0 { return .red }
        if v < 13.0 { return .orange }
        return .green
    }

    private func batteryStatusText(_ volts: Double?) -> String {
        guard let v = volts else { return "Waiting…" }
        if v > 15.0 { return "Overcharging" }
        if v >= 13.5 { return "Alternator OK" }
        if v >= 12.2 { return "Battery (Key On)" }
        return "Low Voltage"
    }

    private func fuelTrimStatus(ltft: Double?) -> String {
        guard let v = ltft else { return "Closed Loop" }
        if abs(v) <= 5 { return "Mixture Optimal" }
        if v > 10 { return "Running Lean" }
        if v < -10 { return "Running Rich" }
        return "Slight Trim"
    }

    private func o2StatusText(_ volts: Double?) -> String {
        guard let v = volts else { return "Waiting…" }
        if v < 0.20 { return "Lean Swing" }
        if v > 0.75 { return "Rich Swing" }
        return "Active Switching"
    }

    private func o2Color(_ volts: Double?) -> Color {
        guard let v = volts else { return .secondary }
        if v < 0.05 || v > 1.05 { return .red }
        return theme.mint
    }

    private func vacuumStatusText(vacuum: Double?, rpm: Double) -> String {
        guard let v = vacuum else { return "Waiting…" }
        if rpm < 1100 && rpm > 400 {
            return v >= 50 ? "Healthy Idle Vac" : "Check Vac Leak"
        }
        return v < 15 ? "Full Load" : "Normal Draw"
    }

    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%dm %02ds", m, s)
    }
}
