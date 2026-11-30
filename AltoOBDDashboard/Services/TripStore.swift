import Foundation
import Combine
import SwiftUI

/// Time-series sample recorded during a trip so saved trips display full interactive graphs when tapped.
struct TripSample: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: Date
    let speedKmh: Double
    let rpm: Double
    let kmPerLiter: Double?
    let runningAvgKmPerLiter: Double?
    let coolantCelsius: Double?
    let co2GramsPerKm: Double?
    let gear: Int?

    init(
        id: UUID = UUID(),
        timestamp: Date,
        speedKmh: Double,
        rpm: Double,
        kmPerLiter: Double?,
        runningAvgKmPerLiter: Double? = nil,
        coolantCelsius: Double?,
        co2GramsPerKm: Double?,
        gear: Int? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.speedKmh = speedKmh
        self.rpm = rpm
        self.kmPerLiter = kmPerLiter
        self.runningAvgKmPerLiter = runningAvgKmPerLiter
        self.coolantCelsius = coolantCelsius
        self.co2GramsPerKm = co2GramsPerKm
        self.gear = gear
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        timestamp = try c.decode(Date.self, forKey: .timestamp)
        speedKmh = try c.decode(Double.self, forKey: .speedKmh)
        rpm = try c.decode(Double.self, forKey: .rpm)
        kmPerLiter = try c.decodeIfPresent(Double.self, forKey: .kmPerLiter)
        runningAvgKmPerLiter = try c.decodeIfPresent(Double.self, forKey: .runningAvgKmPerLiter)
        coolantCelsius = try c.decodeIfPresent(Double.self, forKey: .coolantCelsius)
        co2GramsPerKm = try c.decodeIfPresent(Double.self, forKey: .co2GramsPerKm)
        gear = try c.decodeIfPresent(Int.self, forKey: .gear)
    }
}

/// Aggregated fuel economy & usage stats for a single manual gear (1...5).
struct GearMileageStat: Identifiable {
    let gear: Int
    let distanceKm: Double
    let fuelLiters: Double
    let seconds: Double

    var id: Int { gear }

    var averageKmPerLiter: Double? {
        guard distanceKm > 0.02, fuelLiters > 0.002 else { return nil }
        return distanceKm / fuelLiters
    }
}

/// A completed or active driving trip with integrated distance, fuel consumption, per-gear mileage, and recorded graph samples.
struct TripRecord: Identifiable, Codable, Equatable {
    let id: UUID
    var startDate: Date
    var endDate: Date
    var distanceKm: Double
    var fuelUsedLiters: Double
    var idleSeconds: Double
    var movingSeconds: Double
    var maxSpeedKmh: Double
    var maxRPM: Double
    var maxCoolantCelsius: Double?
    var fuelPricePerLiter: Double
    var currencySymbol: String
    var samples: [TripSample]
    var gearDistanceKm: [Int: Double]
    var gearFuelLiters: [Int: Double]
    var gearSeconds: [Int: Double]

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date = Date(),
        distanceKm: Double = 0,
        fuelUsedLiters: Double = 0,
        idleSeconds: Double = 0,
        movingSeconds: Double = 0,
        maxSpeedKmh: Double = 0,
        maxRPM: Double = 0,
        maxCoolantCelsius: Double? = nil,
        fuelPricePerLiter: Double = 1.45,
        currencySymbol: String = "£",
        samples: [TripSample] = [],
        gearDistanceKm: [Int: Double] = [:],
        gearFuelLiters: [Int: Double] = [:],
        gearSeconds: [Int: Double] = [:]
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.distanceKm = distanceKm
        self.fuelUsedLiters = fuelUsedLiters
        self.idleSeconds = idleSeconds
        self.movingSeconds = movingSeconds
        self.maxSpeedKmh = maxSpeedKmh
        self.maxRPM = maxRPM
        self.maxCoolantCelsius = maxCoolantCelsius
        self.fuelPricePerLiter = fuelPricePerLiter
        self.currencySymbol = currencySymbol
        self.samples = samples
        self.gearDistanceKm = gearDistanceKm
        self.gearFuelLiters = gearFuelLiters
        self.gearSeconds = gearSeconds
    }

    /// Backwards-compatible decoder so older saved trips without `samples` or gear stats still load cleanly.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        startDate = try c.decode(Date.self, forKey: .startDate)
        endDate = try c.decode(Date.self, forKey: .endDate)
        distanceKm = try c.decode(Double.self, forKey: .distanceKm)
        fuelUsedLiters = try c.decode(Double.self, forKey: .fuelUsedLiters)
        idleSeconds = try c.decode(Double.self, forKey: .idleSeconds)
        movingSeconds = try c.decode(Double.self, forKey: .movingSeconds)
        maxSpeedKmh = try c.decode(Double.self, forKey: .maxSpeedKmh)
        maxRPM = try c.decode(Double.self, forKey: .maxRPM)
        maxCoolantCelsius = try c.decodeIfPresent(Double.self, forKey: .maxCoolantCelsius)
        fuelPricePerLiter = try c.decode(Double.self, forKey: .fuelPricePerLiter)
        currencySymbol = try c.decode(String.self, forKey: .currencySymbol)
        samples = try c.decodeIfPresent([TripSample].self, forKey: .samples) ?? []
        gearDistanceKm = try c.decodeIfPresent([Int: Double].self, forKey: .gearDistanceKm) ?? [:]
        gearFuelLiters = try c.decodeIfPresent([Int: Double].self, forKey: .gearFuelLiters) ?? [:]
        gearSeconds = try c.decodeIfPresent([Int: Double].self, forKey: .gearSeconds) ?? [:]
    }

    var totalDurationSeconds: Double {
        idleSeconds + movingSeconds
    }

    var averageKmPerLiter: Double? {
        guard distanceKm > 0.05, fuelUsedLiters > 0.005 else { return nil }
        return distanceKm / fuelUsedLiters
    }

    var averageSpeedKmh: Double {
        let totalHours = totalDurationSeconds / 3600.0
        guard totalHours > 0.001 else { return 0 }
        return distanceKm / totalHours
    }

    var idlePercentage: Double {
        guard totalDurationSeconds > 1 else { return 0 }
        return (idleSeconds / totalDurationSeconds) * 100.0
    }

    var estimatedFuelCost: Double {
        fuelUsedLiters * fuelPricePerLiter
    }

    /// Total CO2 emitted during this trip in kilograms (~2.31 kg per litre of petrol burned).
    var totalCO2Kg: Double {
        (fuelUsedLiters * ELM327Parser.EmissionsEstimate.petrolCO2GramsPerLiter) / 1000.0
    }

    /// Average CO2 emissions in grams per km for this trip.
    var averageCO2GramsPerKm: Double? {
        guard distanceKm > 0.05, fuelUsedLiters > 0.005 else { return nil }
        return (fuelUsedLiters * ELM327Parser.EmissionsEstimate.petrolCO2GramsPerLiter) / distanceKm
    }

    /// Per-gear mileage breakdown for gears 1 through 5.
    var gearBreakdown: [GearMileageStat] {
        (1...5).compactMap { g in
            let dist = gearDistanceKm[g] ?? 0
            let fuel = gearFuelLiters[g] ?? 0
            let secs = gearSeconds[g] ?? 0
            guard secs > 0.5 || dist > 0.01 else { return nil }
            return GearMileageStat(gear: g, distanceKm: dist, fuelLiters: fuel, seconds: secs)
        }
    }
}

/// Manages active trip integration (including while iPhone screen is locked in background BLE mode)
/// and persists saved trips with graph samples and per-gear mileage to local JSON storage.
@MainActor
final class TripStore: ObservableObject {
    @Published var currentTrip: TripRecord
    @Published private(set) var savedTrips: [TripRecord] = []
    @Published private(set) var recentEconomyPoints: [EconomyDataPoint] = []

    private var lastUpdateTimestamp: Date?
    private var lastSampleRecordedAt: Date?
    private var lastActiveSaveAt: Date = Date()
    private let fileURL: URL
    private let activeTripURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.fileURL = docs.appendingPathComponent("alto_obd_trips.json")
        self.activeTripURL = docs.appendingPathComponent("alto_obd_active_trip.json")
        self.currentTrip = TripRecord()
        loadTrips()
        loadActiveTrip()
    }

    func recordTelemetry(_ snapshot: TelemetrySnapshot, profile: VehicleProfile) {
        let now = snapshot.timestamp
        defer { lastUpdateTimestamp = now }

        currentTrip.fuelPricePerLiter = profile.fuelPricePerLiter
        currentTrip.currencySymbol = profile.currencySymbol

        guard let prev = lastUpdateTimestamp else { return }
        let dt = now.timeIntervalSince(prev)
        // Allow up to 15s gaps so slightly slower background BLE intervals still integrate accurately
        guard dt > 0.02 && dt < 15.0 else { return }

        // Only accumulate when engine is running
        guard snapshot.rpm > 200 else { return }

        let hours = dt / 3600.0
        let deltaDistanceKm = snapshot.speedKmh * hours
        let deltaFuelLiters = snapshot.fuelFlowLitersPerHour * hours

        currentTrip.endDate = now
        currentTrip.distanceKm += deltaDistanceKm
        currentTrip.fuelUsedLiters += deltaFuelLiters

        if snapshot.speedKmh >= 2.0 {
            currentTrip.movingSeconds += dt
        } else {
            currentTrip.idleSeconds += dt
        }

        // Accumulate per-gear distance, fuel, and time for Economy-by-Gear trending
        if let gear = snapshot.estimatedGear {
            currentTrip.gearDistanceKm[gear, default: 0] += deltaDistanceKm
            currentTrip.gearFuelLiters[gear, default: 0] += deltaFuelLiters
            currentTrip.gearSeconds[gear, default: 0] += dt
        }

        if snapshot.speedKmh > currentTrip.maxSpeedKmh {
            currentTrip.maxSpeedKmh = snapshot.speedKmh
        }
        if snapshot.rpm > currentTrip.maxRPM {
            currentTrip.maxRPM = snapshot.rpm
        }
        if let coolant = snapshot.coolantTempCelsius {
            currentTrip.maxCoolantCelsius = max(currentTrip.maxCoolantCelsius ?? coolant, coolant)
        }

        let runningAvg = currentTrip.averageKmPerLiter

        // Update mileage trend chart (works in foreground and when locked in background)
        if let kpl = snapshot.smoothedKmPerLiter ?? runningAvg, snapshot.speedKmh >= 5.0 || runningAvg != nil {
            recentEconomyPoints.append(
                EconomyDataPoint(
                    timestamp: now,
                    speedKmh: snapshot.speedKmh,
                    kmPerLiter: kpl,
                    runningAvgKmPerLiter: runningAvg,
                    gear: snapshot.estimatedGear
                )
            )
            if recentEconomyPoints.count > 120 {
                recentEconomyPoints.removeFirst(recentEconomyPoints.count - 120)
            }
        }

        // Record a downsampled TripSample every ~2 seconds for the saved-trip detail popup graphs
        let shouldSample = lastSampleRecordedAt.map { now.timeIntervalSince($0) >= 2.0 } ?? true
        if shouldSample {
            lastSampleRecordedAt = now
            currentTrip.samples.append(TripSample(
                timestamp: now,
                speedKmh: snapshot.speedKmh,
                rpm: snapshot.rpm,
                kmPerLiter: snapshot.speedKmh >= 5.0 ? snapshot.smoothedKmPerLiter : nil,
                runningAvgKmPerLiter: runningAvg,
                coolantCelsius: snapshot.coolantTempCelsius,
                co2GramsPerKm: snapshot.co2GramsPerKm,
                gear: snapshot.estimatedGear
            ))
            if currentTrip.samples.count > 400 {
                currentTrip.samples = currentTrip.samples.enumerated()
                    .filter { $0.offset % 2 == 0 }
                    .map(\.element)
            }
        }

        // Periodically checkpoint active trip so background/lock-screen progress is never lost
        if now.timeIntervalSince(lastActiveSaveAt) >= 10.0 {
            lastActiveSaveAt = now
            persistActiveTrip()
        }
    }

    func saveAndResetTrip(profile: VehicleProfile) {
        if currentTrip.distanceKm >= 0.05 || currentTrip.totalDurationSeconds >= 10 {
            var completed = currentTrip
            completed.endDate = Date()
            savedTrips.insert(completed, at: 0)
            persistTrips()
        }
        resetCurrentTrip(profile: profile)
    }

    func resetCurrentTrip(profile: VehicleProfile) {
        currentTrip = TripRecord(
            fuelPricePerLiter: profile.fuelPricePerLiter,
            currencySymbol: profile.currencySymbol
        )
        recentEconomyPoints.removeAll()
        lastUpdateTimestamp = nil
        lastSampleRecordedAt = nil
        try? FileManager.default.removeItem(at: activeTripURL)
    }

    func deleteTrip(_ trip: TripRecord) {
        savedTrips.removeAll { $0.id == trip.id }
        persistTrips()
    }

    func deleteTrips(at offsets: IndexSet) {
        savedTrips.remove(atOffsets: offsets)
        persistTrips()
    }

    var lifetimeDistanceKm: Double {
        savedTrips.reduce(0) { $0 + $1.distanceKm } + currentTrip.distanceKm
    }

    var lifetimeFuelLiters: Double {
        savedTrips.reduce(0) { $0 + $1.fuelUsedLiters } + currentTrip.fuelUsedLiters
    }

    var lifetimeAverageKmPerLiter: Double? {
        guard lifetimeDistanceKm > 0.1, lifetimeFuelLiters > 0.01 else { return nil }
        return lifetimeDistanceKm / lifetimeFuelLiters
    }

    var lifetimeCO2Kg: Double {
        (lifetimeFuelLiters * ELM327Parser.EmissionsEstimate.petrolCO2GramsPerLiter) / 1000.0
    }

    private func loadTrips() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([TripRecord].self, from: data) else {
            return
        }
        savedTrips = decoded
    }

    private func persistTrips() {
        guard let data = try? JSONEncoder().encode(savedTrips) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    private func loadActiveTrip() {
        guard let data = try? Data(contentsOf: activeTripURL),
              let decoded = try? JSONDecoder().decode(TripRecord.self, from: data) else {
            return
        }
        currentTrip = decoded
        recentEconomyPoints = Array(decoded.samples.compactMap { s -> EconomyDataPoint? in
            guard let kpl = s.kmPerLiter ?? s.runningAvgKmPerLiter else { return nil }
            return EconomyDataPoint(
                timestamp: s.timestamp,
                speedKmh: s.speedKmh,
                kmPerLiter: kpl,
                runningAvgKmPerLiter: s.runningAvgKmPerLiter,
                gear: s.gear
            )
        }.suffix(120))
    }

    private func persistActiveTrip() {
        guard let data = try? JSONEncoder().encode(currentTrip) else { return }
        try? data.write(to: activeTripURL, options: [.atomic])
    }
}
