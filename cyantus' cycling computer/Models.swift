//
//  Models.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Foundation
import CoreLocation
import SwiftData

enum UtilityTimerTriggerMode: String, CaseIterable, Identifiable {
    case distance
    case time

    var id: String { rawValue }

    var title: String {
        switch self {
        case .distance:
            "Distance"
        case .time:
            "Time"
        }
    }
}

@Model
final class BikePart {
    var name: String
    var totalMileage: Double
    var threshold: Double
    var lastServiceDate: Date

    init(
        name: String,
        totalMileage: Double = 0,
        threshold: Double = 1_000,
        lastServiceDate: Date = Date()
    ) {
        self.name = name
        self.totalMileage = totalMileage
        self.threshold = threshold
        self.lastServiceDate = lastServiceDate
    }
}

@Model
final class RideSession {
    var id: UUID
    var startTime: Date
    var endTime: Date
    var totalDistanceMeters: Double
    var averageSpeedKmh: Double
    var routeCoordinatesData: Data

    init(
        id: UUID = UUID(),
        startTime: Date = Date(),
        endTime: Date = Date(),
        totalDistanceMeters: Double = 0,
        averageSpeedKmh: Double = 0,
        routeCoordinates: [CLLocationCoordinate2D] = []
    ) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.totalDistanceMeters = totalDistanceMeters
        self.averageSpeedKmh = averageSpeedKmh
        self.routeCoordinatesData = Self.encode(routeCoordinates)
    }

    var routeCoordinates: [CLLocationCoordinate2D] {
        Self.decode(routeCoordinatesData)
    }

    var duration: TimeInterval {
        endTime.timeIntervalSince(startTime)
    }

    private static func encode(_ coordinates: [CLLocationCoordinate2D]) -> Data {
        let payload = coordinates.map {
            RideRouteCoordinate(latitude: $0.latitude, longitude: $0.longitude)
        }

        return (try? JSONEncoder().encode(payload)) ?? Data()
    }

    private static func decode(_ data: Data) -> [CLLocationCoordinate2D] {
        guard
            !data.isEmpty,
            let payload = try? JSONDecoder().decode([RideRouteCoordinate].self, from: data)
        else {
            return []
        }

        return payload.map {
            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
        }
    }
}

struct RideRouteCoordinate: Codable {
    let latitude: Double
    let longitude: Double
}

@Model
final class UtilityTimer {
    var id: UUID
    var name: String
    var triggerModeRawValue: String
    var targetDistanceKilometers: Double
    var targetDuration: TimeInterval
    var repeats: Bool
    var isEnabled: Bool
    var createdAt: Date

    var triggerMode: UtilityTimerTriggerMode {
        get {
            UtilityTimerTriggerMode(rawValue: triggerModeRawValue) ?? .distance
        }
        set {
            triggerModeRawValue = newValue.rawValue
        }
    }

    init(
        id: UUID = UUID(),
        name: String,
        triggerMode: UtilityTimerTriggerMode = .distance,
        targetDistanceKilometers: Double = 10,
        targetDuration: TimeInterval = 20 * 60,
        repeats: Bool = true,
        isEnabled: Bool = true,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.triggerModeRawValue = triggerMode.rawValue
        self.targetDistanceKilometers = targetDistanceKilometers
        self.targetDuration = targetDuration
        self.repeats = repeats
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }
}
