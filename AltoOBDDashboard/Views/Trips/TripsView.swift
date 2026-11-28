import SwiftUI
import Charts

struct TripsView: View {
    @EnvironmentObject private var coordinator: OBDCoordinator
    @EnvironmentObject private var tripStore: TripStore
    @State private var selectedTrip: TripRecord?
    @State private var showGearOnTrend: Bool = true

    private var units: UnitSystem { coordinator.profile.unitSystem }
    private var trip: TripRecord { tripStore.currentTrip }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    currentTripCard
                    mileageChartCard
                    gearEconomyCard(for: trip)
                    lifetimeSummaryCard
                    savedTripsSection
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea())
            .navigationTitle("Mileage & Trips")
            .sheet(item: $selectedTrip) { tripItem in
                TripDetailSheet(
                    trip: tripItem,
                    units: units,
                    onDelete: {
                        tripStore.deleteTrip(tripItem)
                        selectedTrip = nil
                    }
                )
            }
        }
    }

    private var currentTripCard: some View {
        let avgEcon = units.convertEconomy(kmPerLiter: trip.averageKmPerLiter)
        let dist = units.convertDistance(km: trip.distanceKm)
        let avgSpeed = units.convertSpeed(kmh: trip.averageSpeedKmh)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ACTIVE TRIP COMPUTER")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.cyan)
                        .tracking(0.8)
                    Text("Started \(trip.startDate.formatted(date: .omitted, time: .shortened)) • Tracks while locked")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Save & Reset") {
                    tripStore.saveAndResetTrip(profile: coordinator.profile)
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.cyan.opacity(0.2), in: Capsule())
                .foregroundStyle(.cyan)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(avgEcon.map { String(format: "%.1f", $0) } ?? "--.-")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("Avg \(units.economyUnit)")
                    .font(.headline)
                    .foregroundStyle(.mint)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "%@%.2f", trip.currencySymbol, trip.estimatedFuelCost))
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("Est. Fuel Cost")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statCell("Distance", String(format: "%.2f %@", dist, units.distanceUnit))
                statCell("Fuel Burned", String(format: "%.2f L", trip.fuelUsedLiters))
                statCell("Trip CO₂", String(format: "%.2f kg", trip.totalCO2Kg))
                statCell("Avg CO₂", trip.averageCO2GramsPerKm.map { String(format: "%.0f g/km", $0) } ?? "--")
                statCell("Avg Speed", String(format: "%.0f %@", avgSpeed, units.speedUnit))
                statCell("Idle Time", String(format: "%.0f%%", trip.idlePercentage))
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private var mileageChartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("LIVE ECONOMY TREND", systemImage: "chart.xyaxis.line")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.mint)
                Spacer()
                Button {
                    showGearOnTrend.toggle()
                } label: {
                    Label(showGearOnTrend ? "Gear: ON" : "Gear: OFF", systemImage: "gearshape.fill")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(showGearOnTrend ? Color.cyan.opacity(0.22) : Color.white.opacity(0.08), in: Capsule())
                        .foregroundStyle(showGearOnTrend ? .cyan : .secondary)
                }
            }

            if tripStore.recentEconomyPoints.count < 2 {
                VStack(spacing: 6) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Drive above 5 km/h (or start Demo Mode) to plot live mileage. Continues updating while locked.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 140)
            } else {
                Chart(tripStore.recentEconomyPoints) { point in
                    if let val = units.convertEconomy(kmPerLiter: point.kmPerLiter) {
                        AreaMark(
                            x: .value("Time", point.timestamp),
                            y: .value(units.economyUnit, val)
                        )
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color.mint.opacity(0.30), Color.mint.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        LineMark(
                            x: .value("Time", point.timestamp),
                            y: .value(units.economyUnit, val)
                        )
                        .foregroundStyle(.mint)
                        .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))

                        if showGearOnTrend, let g = point.gear {
                            PointMark(
                                x: .value("Time", point.timestamp),
                                y: .value(units.economyUnit, val)
                            )
                            .symbolSize(24)
                            .foregroundStyle(gearColor(g))
                        }
                    }
                }
                .chartXAxis(.hidden)
                .frame(height: 155)

                if showGearOnTrend {
                    HStack(spacing: 10) {
                        ForEach(1...5, id: \.self) { g in
                            HStack(spacing: 4) {
                                Circle().fill(gearColor(g)).frame(width: 7, height: 7)
                                Text("G\(g)")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Text("Now: \(coordinator.telemetry.estimatedGear.map { "G\($0)" } ?? "N")")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.cyan)
                    }
                }
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private func gearEconomyCard(for targetTrip: TripRecord) -> some View {
        let stats = targetTrip.gearBreakdown
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("MILEAGE BY GEAR (1–5)", systemImage: "gearshape.2.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.cyan)
                Spacer()
                Text(units.economyUnit)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            if stats.isEmpty {
                Text("Drive through gears 1–5 to compare fuel economy per gear and find your Alto 800's sweet spot.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Chart(stats) { item in
                    if let econ = units.convertEconomy(kmPerLiter: item.averageKmPerLiter) {
                        BarMark(
                            x: .value("Gear", "G\(item.gear)"),
                            y: .value(units.economyUnit, econ)
                        )
                        .foregroundStyle(gearColor(item.gear))
                        .cornerRadius(6)
                        .annotation(position: .top) {
                            Text(String(format: "%.0f", econ))
                                .font(.caption2.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        }
                    }
                }
                .frame(height: 135)
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private func gearColor(_ gear: Int) -> Color {
        switch gear {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        case 4: return .cyan
        default: return .mint
        }
    }

    private var lifetimeSummaryCard: some View {
        let totalDist = units.convertDistance(km: tripStore.lifetimeDistanceKm)
        let avgEcon = units.convertEconomy(kmPerLiter: tripStore.lifetimeAverageKmPerLiter)

        return HStack {
            statCell("Logged Dist", String(format: "%.1f %@", totalDist, units.distanceUnit))
            Spacer()
            statCell("Total Fuel", String(format: "%.2f L", tripStore.lifetimeFuelLiters))
            Spacer()
            statCell("Total CO₂", String(format: "%.1f kg", tripStore.lifetimeCO2Kg))
            Spacer()
            statCell("Overall Avg", avgEcon.map { String(format: "%.1f %@", $0, units.economyUnit) } ?? "--")
        }
        .padding(16)
        .background(cardBackground)
    }

    private var savedTripsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("SAVED TRIPS")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(0.8)
                Spacer()
                if !tripStore.savedTrips.isEmpty {
                    Text("Tap a trip for full graphs")
                        .font(.caption2)
                        .foregroundStyle(.cyan)
                }
            }
            .padding(.horizontal, 4)

            if tripStore.savedTrips.isEmpty {
                Text("No saved trips yet. Tap \"Save & Reset\" after a drive to build your Alto 800 mileage log.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(cardBackground)
            } else {
                ForEach(tripStore.savedTrips) { item in
                    let econ = units.convertEconomy(kmPerLiter: item.averageKmPerLiter)
                    let dist = units.convertDistance(km: item.distanceKm)
                    Button {
                        selectedTrip = item
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.startDate.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Text(String(format: "%.1f %@ • %.2f L • %.2f kg CO₂",
                                            dist, units.distanceUnit, item.fuelUsedLiters, item.totalCO2Kg))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(econ.map { String(format: "%.1f %@", $0, units.economyUnit) } ?? "--")
                                    .font(.headline.weight(.bold))
                                    .monospacedDigit()
                                    .foregroundStyle(.mint)
                                Text(String(format: "%@%.2f", item.currencySymbol, item.estimatedFuelCost))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                        }
                        .padding(14)
                        .background(cardBackground)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func statCell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(red: 0.09, green: 0.11, blue: 0.15))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
    }
}

/// Popup sheet displaying full trip breakdown, Economy graph, and Speed/RPM profile when a saved trip is tapped.
private struct TripDetailSheet: View {
    let trip: TripRecord
    let units: UnitSystem
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirm = false

    private var economySamples: [(Date, Double)] {
        trip.samples.compactMap { sample in
            guard let val = units.convertEconomy(kmPerLiter: sample.kmPerLiter) else { return nil }
            return (sample.timestamp, val)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    economyGraphCard
                    if !trip.gearBreakdown.isEmpty {
                        savedTripGearBreakdownCard
                    }
                    speedRPMGraphCard
                    fullStatsGrid
                }
                .padding(16)
            }
            .background(Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea())
            .navigationTitle("Trip Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                }
            }
            .alert("Delete Saved Trip?", isPresented: $showDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive, action: onDelete)
            } message: {
                Text("This saved trip and its recorded graphs will be permanently removed.")
            }
        }
    }

    private var headerCard: some View {
        let avgEcon = units.convertEconomy(kmPerLiter: trip.averageKmPerLiter)
        let dist = units.convertDistance(km: trip.distanceKm)
        return VStack(alignment: .leading, spacing: 10) {
            Text("\(trip.startDate.formatted(date: .abbreviated, time: .shortened)) – \(trip.endDate.formatted(date: .omitted, time: .shortened))")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline) {
                Text(avgEcon.map { String(format: "%.1f", $0) } ?? "--.-")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(units.economyUnit)
                    .font(.headline)
                    .foregroundStyle(.mint)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "%.2f %@", dist, units.distanceUnit))
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.cyan)
                    Text(String(format: "%@%.2f • %.2f L", trip.currencySymbol, trip.estimatedFuelCost, trip.fuelUsedLiters))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private var economyGraphCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("MILEAGE GRAPH", systemImage: "fuelpump.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.mint)
                Spacer()
                Text(units.economyUnit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if economySamples.count < 2 {
                Text("Not enough moving samples recorded for this trip to draw a mileage graph.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 18)
            } else {
                Chart(Array(economySamples.enumerated()), id: \.offset) { _, pt in
                    AreaMark(
                        x: .value("Time", pt.0),
                        y: .value(units.economyUnit, pt.1)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.mint.opacity(0.35), Color.mint.opacity(0.03)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    LineMark(
                        x: .value("Time", pt.0),
                        y: .value(units.economyUnit, pt.1)
                    )
                    .foregroundStyle(.mint)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
                .frame(height: 165)
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private var savedTripGearBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("MILEAGE BY GEAR", systemImage: "gearshape.2.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.cyan)
                Spacer()
                Text(units.economyUnit)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Chart(trip.gearBreakdown) { item in
                if let econ = units.convertEconomy(kmPerLiter: item.averageKmPerLiter) {
                    BarMark(
                        x: .value("Gear", "G\(item.gear)"),
                        y: .value(units.economyUnit, econ)
                    )
                    .foregroundStyle(savedGearColor(item.gear))
                    .cornerRadius(6)
                    .annotation(position: .top) {
                        Text(String(format: "%.0f", econ))
                            .font(.caption2.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
            }
            .frame(height: 135)
        }
        .padding(16)
        .background(cardBackground)
    }

    private func savedGearColor(_ gear: Int) -> Color {
        switch gear {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        case 4: return .cyan
        default: return .mint
        }
    }

    private var speedRPMGraphCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("SPEED & ENGINE RPM PROFILE", systemImage: "speedometer")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.cyan)
                Spacer()
                Text("\(units.speedUnit) • RPM/100")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if trip.samples.count < 2 {
                Text("Not enough samples recorded for speed/RPM graph.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 14)
            } else {
                Chart(trip.samples) { sample in
                    LineMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Value", units.convertSpeed(kmh: sample.speedKmh))
                    )
                    .foregroundStyle(by: .value("Metric", "Speed (\(units.speedUnit))"))
                    .lineStyle(StrokeStyle(lineWidth: 2.2))

                    LineMark(
                        x: .value("Time", sample.timestamp),
                        y: .value("Value", sample.rpm / 100.0)
                    )
                    .foregroundStyle(by: .value("Metric", "RPM ÷ 100"))
                    .lineStyle(StrokeStyle(lineWidth: 1.8, dash: [4, 3]))
                }
                .chartForegroundStyleScale([
                    "Speed (\(units.speedUnit))": Color.cyan,
                    "RPM ÷ 100": Color.orange
                ])
                .frame(height: 165)
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private var fullStatsGrid: some View {
        let cols = [GridItem(.flexible()), GridItem(.flexible())]
        return VStack(alignment: .leading, spacing: 10) {
            Text("COMPLETE TRIP DETAILS")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .tracking(0.8)

            LazyVGrid(columns: cols, spacing: 12) {
                detailTile("Duration", formatSeconds(trip.totalDurationSeconds))
                detailTile("Moving / Idle", String(format: "%.0f%% / %.0f%%", 100 - trip.idlePercentage, trip.idlePercentage))
                detailTile("Avg Speed", String(format: "%.1f %@", units.convertSpeed(kmh: trip.averageSpeedKmh), units.speedUnit))
                detailTile("Max Speed", String(format: "%.0f %@", units.convertSpeed(kmh: trip.maxSpeedKmh), units.speedUnit))
                detailTile("Peak RPM", String(format: "%.0f RPM", trip.maxRPM))
                detailTile("Peak Coolant", trip.maxCoolantCelsius.map {
                    String(format: "%.0f%@", units.convertTemperature(celsius: $0), units.temperatureUnit)
                } ?? "--")
                detailTile("Total CO₂", String(format: "%.2f kg", trip.totalCO2Kg))
                detailTile("Avg CO₂", trip.averageCO2GramsPerKm.map { String(format: "%.0f g/km", $0) } ?? "--")
            }
        }
        .padding(16)
        .background(cardBackground)
    }

    private func detailTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }

    private func formatSeconds(_ secs: Double) -> String {
        let total = Int(secs)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0 ? String(format: "%dh %02dm", h, m) : String(format: "%dm %02ds", m, s)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(red: 0.09, green: 0.11, blue: 0.15))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
    }
}
