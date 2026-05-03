//
//  LocationManager.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Combine
import CoreLocation
import Foundation

final class LocationManager: NSObject, ObservableObject {
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var speedKPH: Double = 0
    @Published private(set) var distanceMeters: Double = 0
    @Published private(set) var elapsedTime: TimeInterval = 0
    @Published private(set) var course: Double?
    @Published private(set) var routeCoordinates: [CLLocationCoordinate2D] = []
    @Published private(set) var locationErrorMessage: String?
    @Published var isSimulatingRide = false {
        didSet {
            isSimulatingRide ? startSimulatedRide() : stopSimulatedRide()
        }
    }

    private let manager = CLLocationManager()
    private var lastLocation: CLLocation?
    private(set) var rideStartDate: Date?
    private var rideTimer: Timer?
    private var simulationTimer: Timer?
    private var simulatedStep = 0
    private var hasRequestedAuthorization = false

    override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 3
    }

    func startRide() {
        resetRide()
        rideStartDate = Date()
        startElapsedTimer()

        if isSimulatingRide {
            startSimulatedRide()
            return
        }

        locationErrorMessage = nil

        print("[Ride] authorizationStatus = \(manager.authorizationStatus.rawValue)")

        switch manager.authorizationStatus {
        case .notDetermined:
            guard !hasRequestedAuthorization else {
                locationErrorMessage = "Waiting for location permission. If no prompt appears, use Simulate Ride or reset Simulator privacy."
                return
            }

            hasRequestedAuthorization = true
            print("[Ride] Requesting authorization...")
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            print("[Ride] Starting location updates...")
            manager.startUpdatingLocation()
        case .denied, .restricted:
            locationErrorMessage = "Location permission denied. Enable it in Settings or use Simulate Ride."
        @unknown default:
            locationErrorMessage = "Unable to read location permission."
        }
    }

    func stopRide() {
        manager.stopUpdatingLocation()
        stopSimulatedRide()
        rideTimer?.invalidate()
        rideTimer = nil
        speedKPH = 0
    }

    func resetRide() {
        currentLocation = nil
        speedKPH = 0
        distanceMeters = 0
        elapsedTime = 0
        course = nil
        routeCoordinates = []
        locationErrorMessage = nil
        lastLocation = nil
        simulatedStep = 0
        rideStartDate = nil
    }

    private func startElapsedTimer() {
        rideTimer?.invalidate()
        rideTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, let rideStartDate else { return }
            elapsedTime = Date().timeIntervalSince(rideStartDate)
        }
    }

    private func startSimulatedRide() {
        manager.stopUpdatingLocation()

        if rideStartDate == nil {
            rideStartDate = Date()
            startElapsedTimer()
        }

        simulationTimer?.invalidate()
        simulationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.pushSimulatedLocation()
        }
        pushSimulatedLocation()
    }

    private func stopSimulatedRide() {
        simulationTimer?.invalidate()
        simulationTimer = nil
    }

    private func pushSimulatedLocation() {
        let baseLatitude = 25.0330
        let baseLongitude = 121.5654
        let heading = 72.0 + sin(Double(simulatedStep) / 12) * 22
        let speedMetersPerSecond = 8.4 + sin(Double(simulatedStep) / 8) * 1.8
        let metersPerDegreeLatitude = 111_111.0
        let metersPerDegreeLongitude = metersPerDegreeLatitude * cos(baseLatitude * .pi / 180)
        let totalMeters = Double(simulatedStep) * speedMetersPerSecond
        let radians = heading * .pi / 180
        let northMeters = cos(radians) * totalMeters
        let eastMeters = sin(radians) * totalMeters

        let coordinate = CLLocationCoordinate2D(
            latitude: baseLatitude + northMeters / metersPerDegreeLatitude,
            longitude: baseLongitude + eastMeters / metersPerDegreeLongitude
        )

        let location = CLLocation(
            coordinate: coordinate,
            altitude: 15,
            horizontalAccuracy: 4,
            verticalAccuracy: 4,
            course: heading,
            speed: speedMetersPerSecond,
            timestamp: Date()
        )

        simulatedStep += 1
        handle(location)
    }

    private func handle(_ location: CLLocation) {
        guard location.horizontalAccuracy >= 0 else { return }

        locationErrorMessage = nil

        if let lastLocation {
            let segmentDistance = location.distance(from: lastLocation)
            if segmentDistance >= 0 {
                distanceMeters += segmentDistance
            }
        }

        lastLocation = location
        currentLocation = location
        course = location.course >= 0 ? location.course : course
        speedKPH = max(location.speed, 0) * 3.6
        routeCoordinates.append(location.coordinate)
    }
}

extension LocationManager: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        print("[Ride] 🔑 Authorization changed → \(manager.authorizationStatus.rawValue)")

        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            if rideStartDate != nil, !isSimulatingRide {
                locationErrorMessage = nil
                print("[Ride] Starting location updates after auth...")
                manager.startUpdatingLocation()
            }
        case .notDetermined:
            if hasRequestedAuthorization {
                locationErrorMessage = "Waiting for location permission. If no prompt appears, use Simulate Ride or reset Simulator privacy."
            }
        case .denied, .restricted:
            locationErrorMessage = "Location permission denied. Enable it in Settings or use Simulate Ride."
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard !isSimulatingRide else { return }
        print("[Ride] 📍 didUpdateLocations: \(locations.count) location(s)")

        for location in locations {
            handle(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard !isSimulatingRide else { return }
        print("[Ride] ⚠️ didFailWithError: \(error.localizedDescription)")

        if let coreLocationError = error as? CLError {
            switch coreLocationError.code {
            case .denied:
                locationErrorMessage = "Location permission denied. Reset Simulator privacy or allow location in Settings."
            case .locationUnknown:
                locationErrorMessage = "Waiting for location fix..."
            default:
                locationErrorMessage = "GPS unavailable: \(coreLocationError.localizedDescription)"
            }
        } else {
            locationErrorMessage = "GPS unavailable: \(error.localizedDescription)"
        }
    }
}
