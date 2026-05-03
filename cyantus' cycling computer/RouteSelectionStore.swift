//
//  RouteSelectionStore.swift
//  cyantus' cycling computer
//
//  Created by Codex on 2026/4/30.
//

import Combine
import CoreLocation
import Foundation
import MapKit

struct RouteBoundingCircle {
    let center: CLLocationCoordinate2D
    let radiusMeters: CLLocationDistance

    init?(coordinates: [CLLocationCoordinate2D]) {
        let mapPoints = coordinates
            .filter { CLLocationCoordinate2DIsValid($0) }
            .map(MKMapPoint.init)

        guard let firstPoint = mapPoints.first else { return nil }

        var minX = firstPoint.x
        var maxX = firstPoint.x
        var minY = firstPoint.y
        var maxY = firstPoint.y

        for point in mapPoints.dropFirst() {
            minX = min(minX, point.x)
            maxX = max(maxX, point.x)
            minY = min(minY, point.y)
            maxY = max(maxY, point.y)
        }

        let centerPoint = MKMapPoint(x: (minX + maxX) / 2, y: (minY + maxY) / 2)
        let radiusMeters = mapPoints
            .map { centerPoint.distance(to: $0) }
            .max() ?? 0

        self.center = centerPoint.coordinate
        self.radiusMeters = radiusMeters
    }
}

struct SelectedRoute: Identifiable {
    let id: UUID
    let name: String
    let coordinates: [CLLocationCoordinate2D]
    let routeDistanceMeters: CLLocationDistance
    let boundingCircle: RouteBoundingCircle
}

@MainActor
final class RouteSelectionStore: ObservableObject {
    @Published private(set) var selectedRoute: SelectedRoute?
    @Published private(set) var lastClearReason: String?
    @Published private(set) var routeProgressIndex: Int = 0

    private let deviationBufferMeters: CLLocationDistance = 5_000
    private let routeProgressWindowSize = 1_000
    private let routeProgressToleranceMeters: CLLocationDistance = 50

    var remainingRouteCoordinates: [CLLocationCoordinate2D] {
        guard let selectedRoute else { return [] }
        guard selectedRoute.coordinates.indices.contains(routeProgressIndex) else { return [] }
        return Array(selectedRoute.coordinates[routeProgressIndex...])
    }

    func select(_ route: SelectedRoute) {
        selectedRoute = route
        lastClearReason = nil
        routeProgressIndex = 0
    }

    func clearSelection(reason: String? = nil) {
        selectedRoute = nil
        lastClearReason = reason
        routeProgressIndex = 0
    }

    func isOutsideSelectedRouteBuffer(_ location: CLLocation) -> Bool {
        guard let selectedRoute else { return false }

        let circleCenter = CLLocation(
            latitude: selectedRoute.boundingCircle.center.latitude,
            longitude: selectedRoute.boundingCircle.center.longitude
        )

        return location.distance(from: circleCenter) > selectedRoute.boundingCircle.radiusMeters + deviationBufferMeters
    }

    func updateRouteProgress(with currentLocation: CLLocation) {
        guard let selectedRoute else { return }
        guard selectedRoute.coordinates.indices.contains(routeProgressIndex) else { return }

        let endIndex = min(
            routeProgressIndex + routeProgressWindowSize,
            selectedRoute.coordinates.count - 1
        )

        var nearestIndex = routeProgressIndex
        var nearestDistance = CLLocationDistance.greatestFiniteMagnitude

        for index in routeProgressIndex...endIndex {
            let coordinate = selectedRoute.coordinates[index]
            let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            let distance = currentLocation.distance(from: location)

            if distance < nearestDistance {
                nearestDistance = distance
                nearestIndex = index
            }
        }

        guard nearestDistance <= routeProgressToleranceMeters else { return }
        guard nearestIndex > routeProgressIndex else { return }

        routeProgressIndex = nearestIndex
    }
}
