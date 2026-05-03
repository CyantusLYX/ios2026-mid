//
//  PlannerView.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Combine
import CoreLocation
import MapKit
import SwiftUI
import UIKit

struct PlannerView: View {
    @StateObject private var viewModel = PlannerViewModel()
    @EnvironmentObject private var routeSelectionStore: RouteSelectionStore
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        locationPanel
                        windPanel
                        searchControls
                        routeList
                    }
                    .padding(18)
                }
            }
            .navigationTitle("Planner")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.routeSelectionStore = routeSelectionStore
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("ROUTE PLANNER")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(.white)

            Text("Check wind, search nearby spots, and choose a route.")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var locationPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("LOCATION SOURCE", systemImage: "location.fill")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.accent)

                Spacer()

                if viewModel.locationMode == .automatic {
                    Button {
                        viewModel.requestLocation()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .tint(AppTheme.accent)
                    .accessibilityLabel("Refresh Location")
                }
            }

            Picker("Location Mode", selection: $viewModel.locationMode) {
                ForEach(PlannerLocationMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: viewModel.locationMode) { _, mode in
                viewModel.locationModeDidChange(mode)
            }

            Text(viewModel.coordinateText)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)

            Text(viewModel.locationStatusText)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)

            if viewModel.locationMode == .automatic {
                Button {
                    viewModel.requestLocation()
                } label: {
                    Label(viewModel.currentLocation == nil ? "Use Current Location" : "Refresh Location", systemImage: "location.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
                .foregroundStyle(.black)
                .font(.system(size: 13, weight: .black, design: .rounded))
            }

            if viewModel.canOpenLocationSettings {
                Button {
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                } label: {
                    Label("Open Location Settings", systemImage: "gearshape.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.accent)
                .font(.system(size: 13, weight: .black, design: .rounded))
            }

            if viewModel.locationMode == .manual {
                HStack(spacing: 10) {
                    coordinateField("LAT", text: $viewModel.manualLatitudeText)
                    coordinateField("LON", text: $viewModel.manualLongitudeText)
                }

                Button {
                    viewModel.applyManualCoordinate()
                } label: {
                    Label("Apply Coordinate", systemImage: "mappin.and.ellipse")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.accent)
                .font(.system(size: 13, weight: .black, design: .rounded))
            }
        }
        .padding(16)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func coordinateField(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)

            TextField(label, text: text)
                .keyboardType(.numbersAndPunctuation)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(10)
                .background(.black.opacity(0.35))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }

    private var windPanel: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(AppTheme.accent.opacity(0.25), lineWidth: 2)
                    .frame(width: 76, height: 76)

                Image(systemName: "location.north.fill")
                    .font(.system(size: 30, weight: .black))
                    .foregroundStyle(viewModel.windConditionColor)
                    .rotationEffect(.degrees(viewModel.wind.direction))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("MOCK WIND")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(viewModel.wind.speedKPH, format: .number.precision(.fractionLength(1)))")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)

                    Text("KM/H")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.accent)
                }

                Text("\(Int(viewModel.wind.direction))° \(viewModel.wind.compassPoint)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(viewModel.windConditionColor)
            }

            Spacer()
        }
        .padding(16)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var searchControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("SEARCH RADIUS")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)

                Spacer()

                Text("\(viewModel.radiusKilometers, format: .number.precision(.fractionLength(0))) KM")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.accent)
            }

            Slider(value: $viewModel.radiusKilometers, in: 10...200, step: 10)
                .tint(AppTheme.accent)

            Button {
                Task {
                    await viewModel.searchNearbyAttractions()
                }
            } label: {
                if viewModel.isSearching {
                    ProgressView()
                        .tint(.black)
                        .frame(maxWidth: .infinity)
                } else {
                    Label("Find Scenic Routes", systemImage: "binoculars.fill")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(AppTheme.accent)
            .foregroundStyle(.black)
            .font(.system(size: 17, weight: .black, design: .rounded))
            .disabled(viewModel.isSearching || viewModel.currentLocation == nil)

            if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    @ViewBuilder
    private var routeList: some View {
        if viewModel.routeOptions.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "map.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(AppTheme.accent)

                Text("NO ROUTES YET")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text("Set a distance and search nearby scenic spots.")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)
            }
            .padding(22)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("ROUTE OPTIONS")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)

                ForEach(viewModel.routeOptions) { option in
                    RouteOptionCard(
                        option: option,
                        isSelected: option.id == viewModel.selectedRouteID,
                        wind: viewModel.wind
                    ) {
                        viewModel.selectRoute(option)
                    }
                }
            }
        }
    }
}

enum PlannerLocationMode: String, CaseIterable, Identifiable {
    case automatic
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic:
            "Auto"
        case .manual:
            "Manual"
        }
    }
}

private struct RouteOptionCard: View {
    let option: PlannerRouteOption
    let isSelected: Bool
    let wind: PlannerWindSnapshot
    let select: () -> Void

    private var windCondition: WindCondition {
        WindLogic.condition(course: option.bearing, windDirection: wind.direction)
    }

    var body: some View {
        Button(action: select) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(option.name.uppercased())
                            .font(.system(size: 18, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(2)

                        Text(option.address)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(AppTheme.mutedText)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(isSelected ? AppTheme.accent : AppTheme.mutedText)
                }

                HStack(spacing: 10) {
                    routeMetric(title: "ROUTE", value: option.routeDistanceText)
                    routeMetric(title: "ETA", value: option.travelTimeText)
                    routeMetric(title: "WIND", value: windCondition.label)
                }
            }
            .padding(16)
            .background(.white.opacity(isSelected ? 0.1 : 0.06))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? AppTheme.accent.opacity(0.8) : AppTheme.accent.opacity(0.16), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private func routeMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)

            Text(value)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
final class PlannerViewModel: NSObject, ObservableObject {
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var wind = MockWindManager.wind(
        for: CLLocationCoordinate2D(latitude: 25.0330, longitude: 121.5654)
    )
    @Published private(set) var routeOptions: [PlannerRouteOption] = []
    @Published var radiusKilometers = 10.0
    @Published var locationMode = PlannerLocationMode.automatic
    @Published var manualLatitudeText = ""
    @Published var manualLongitudeText = ""
    @Published var selectedRouteID: UUID?
    @Published private(set) var isSearching = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var isUsingDebugFallbackLocation = false

    var routeSelectionStore: RouteSelectionStore?

    private let locationManager = CLLocationManager()
    private let directionsRequestLimit = 8
    private var hasRequestedAuthorization = false
    private var isRequestingAutomaticLocation = false
    private let debugFallbackCoordinate = CLLocationCoordinate2D(latitude: 25.0330, longitude: 121.5654)

    override init() {
        authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        locationManager.distanceFilter = 50
    }

    var coordinateText: String {
        guard let coordinate = currentLocation?.coordinate else {
            return "--.-----, --.-----"
        }

        return String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
    }

    var locationStatusText: String {
        switch locationMode {
        case .manual:
            return currentLocation == nil ? "Enter latitude and longitude, then apply." : "Manual coordinate ready"
        case .automatic:
            if isUsingDebugFallbackLocation {
                return "Simulator fallback location"
            }

            switch authorizationStatus {
            case .notDetermined:
                return hasRequestedAuthorization ? "Waiting for location permission" : "Tap Use Current Location"
            case .authorizedAlways, .authorizedWhenInUse:
                return currentLocation == nil ? "Waiting for GPS fix" : "Location ready"
            case .denied, .restricted:
                return "Location denied. Switch to manual coordinates."
            @unknown default:
                return "Unknown location status"
            }
        }
    }

    var canOpenLocationSettings: Bool {
        guard locationMode == .automatic else { return false }
        return authorizationStatus == .denied || authorizationStatus == .restricted || hasRequestedAuthorization && authorizationStatus == .notDetermined
    }

    var windConditionColor: Color {
        switch wind.speedKPH {
        case 0..<15:
            return AppTheme.accent
        case 15..<28:
            return .yellow
        default:
            return .red
        }
    }

    func requestLocation() {
        locationMode = .automatic
        errorMessage = nil
        authorizationStatus = locationManager.authorizationStatus

        print("[Planner] authorizationStatus = \(locationManager.authorizationStatus.rawValue)")

        switch locationManager.authorizationStatus {
        case .notDetermined:
            hasRequestedAuthorization = true
            errorMessage = "Waiting for location permission. Choose While Using App in the permission prompt or Settings."
            print("[Planner] Requesting authorization from user action...")

            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                locationManager.requestWhenInUseAuthorization()

                #if DEBUG
                try? await Task.sleep(for: .seconds(1))
                if authorizationStatus == .notDetermined, currentLocation == nil {
                    useDebugFallbackLocation(reason: "Simulator did not show the location prompt.")
                }
                #endif
            }
        case .authorizedAlways, .authorizedWhenInUse:
            startAutomaticLocationUpdates()
        case .denied, .restricted:
            errorMessage = "Location permission denied. Open Settings or use manual coordinates."
        @unknown default:
            errorMessage = "Unable to read location permission."
        }
    }

    func locationModeDidChange(_ mode: PlannerLocationMode) {
        errorMessage = nil
        resetRouteOptions(reason: "Location source changed.")

        switch mode {
        case .automatic:
            requestLocation()
        case .manual:
            locationManager.stopUpdatingLocation()
            currentLocation = nil
        }
    }

    private func startAutomaticLocationUpdates() {
        errorMessage = nil
        isRequestingAutomaticLocation = true
        isUsingDebugFallbackLocation = false
        print("[Planner] Starting location updates...")
        locationManager.startUpdatingLocation()
        locationManager.requestLocation()
    }

    #if DEBUG
    private func useDebugFallbackLocation(reason: String) {
        let location = CLLocation(
            coordinate: debugFallbackCoordinate,
            altitude: 15,
            horizontalAccuracy: 50,
            verticalAccuracy: 50,
            timestamp: Date()
        )

        currentLocation = location
        wind = MockWindManager.wind(for: location.coordinate)
        resetRouteOptions(reason: "Simulator fallback location changed.")
        isRequestingAutomaticLocation = false
        isUsingDebugFallbackLocation = true
        errorMessage = "\(reason) Using simulator fallback coordinate."
        print("[Planner] Using DEBUG fallback location: \(location.coordinate.latitude), \(location.coordinate.longitude)")
    }
    #endif

    func applyManualCoordinate() {
        let latitudeText = manualLatitudeText.trimmingCharacters(in: .whitespacesAndNewlines)
        let longitudeText = manualLongitudeText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard
            let latitude = Double(latitudeText),
            let longitude = Double(longitudeText),
            (-90...90).contains(latitude),
            (-180...180).contains(longitude)
        else {
            errorMessage = "Enter valid latitude (-90...90) and longitude (-180...180)."
            return
        }

        let location = CLLocation(latitude: latitude, longitude: longitude)
        currentLocation = location
        wind = MockWindManager.wind(for: location.coordinate)
        resetRouteOptions(reason: "Manual coordinate changed.")
        isUsingDebugFallbackLocation = false
        errorMessage = nil
    }

    func searchNearbyAttractions() async {
        guard !isSearching else { return }

        guard let currentLocation else {
            errorMessage = "Current location is not ready yet."
            requestLocation()
            return
        }

        isSearching = true
        errorMessage = nil
        clearSelectedRoute(reason: "Route search refreshed.")

        do {
            let mapItems = try await searchMapItems(near: currentLocation)
            let options = await buildRouteOptions(from: currentLocation, mapItems: mapItems)
            routeOptions = options

            if options.isEmpty {
                errorMessage = "No scenic spots found within \(Int(radiusKilometers)) km."
            }
        } catch {
            errorMessage = "Search failed. Try another distance."
        }

        isSearching = false
    }

    private func searchMapItems(near origin: CLLocation) async throws -> [MKMapItem] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "景點"
        request.resultTypes = .pointOfInterest
        request.region = MKCoordinateRegion(
            center: origin.coordinate,
            latitudinalMeters: radiusKilometers * 2_000,
            longitudinalMeters: radiusKilometers * 2_000
        )

        let response = try await MKLocalSearch(request: request).start()
        let targetDistanceMeters = radiusKilometers * 1_000
        let candidateLimit = directionsRequestLimit

        return response.mapItems
            .filter { item in
                guard let location = item.placemark.location else { return false }
                return location.distance(from: origin) <= targetDistanceMeters
            }
            .sorted { lhs, rhs in
                let lhsDistance = lhs.placemark.location?.distance(from: origin) ?? .greatestFiniteMagnitude
                let rhsDistance = rhs.placemark.location?.distance(from: origin) ?? .greatestFiniteMagnitude
                return abs(lhsDistance - targetDistanceMeters) < abs(rhsDistance - targetDistanceMeters)
            }
            .prefix(candidateLimit)
            .map { $0 }
    }

    private func buildRouteOptions(from origin: CLLocation, mapItems: [MKMapItem]) async -> [PlannerRouteOption] {
        var options: [PlannerRouteOption] = []

        for item in mapItems.prefix(directionsRequestLimit) {
            guard let destinationLocation = item.placemark.location else { continue }

            let calculatedRoute: MKRoute?
            do {
                calculatedRoute = try await route(from: origin, to: item)
            } catch {
                if isDirectionsThrottleError(error) {
                    errorMessage = "Directions are cooling down. Wait a moment and search again."
                    break
                }

                calculatedRoute = nil
            }

            let distance = calculatedRoute?.distance ?? destinationLocation.distance(from: origin)
            let travelTime = calculatedRoute?.expectedTravelTime ?? distance / 4.2
            let routeCoordinates = calculatedRoute?.polyline.routeCoordinates ?? [origin.coordinate, destinationLocation.coordinate]

            options.append(
                PlannerRouteOption(
                    name: item.name ?? "Scenic Spot",
                    address: item.placemark.title ?? "Nearby destination",
                    coordinate: destinationLocation.coordinate,
                    routeCoordinates: routeCoordinates,
                    routeDistanceMeters: distance,
                    expectedTravelTime: travelTime,
                    bearing: bearing(from: origin.coordinate, to: destinationLocation.coordinate)
                )
            )
        }

        let targetDistanceMeters = radiusKilometers * 1_000
        let sortedOptions = options.sorted {
            abs($0.routeDistanceMeters - targetDistanceMeters) < abs($1.routeDistanceMeters - targetDistanceMeters)
        }
        let upperBoundMeters = targetDistanceMeters * 1.25
        let boundedOptions = sortedOptions.filter { $0.routeDistanceMeters <= upperBoundMeters }

        return Array((boundedOptions.isEmpty ? sortedOptions : boundedOptions).prefix(8))
    }

    private func route(from origin: CLLocation, to destination: MKMapItem) async throws -> MKRoute? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin.coordinate))
        request.destination = destination
        request.transportType = .walking

        let response = try await MKDirections(request: request).calculate()
        return response.routes.min { $0.distance < $1.distance }
    }

    private func isDirectionsThrottleError(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == "GEOErrorDomain" && nsError.code == -3
    }

    private func bearing(from origin: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) -> Double {
        let lat1 = origin.latitude * .pi / 180
        let lat2 = destination.latitude * .pi / 180
        let deltaLongitude = (destination.longitude - origin.longitude) * .pi / 180
        let y = sin(deltaLongitude) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(deltaLongitude)
        let bearing = atan2(y, x) * 180 / .pi
        return bearing >= 0 ? bearing : bearing + 360
    }

    func selectRoute(_ option: PlannerRouteOption) {
        selectedRouteID = option.id

        guard
            let boundingCircle = RouteBoundingCircle(coordinates: option.routeCoordinates),
            !option.routeCoordinates.isEmpty
        else {
            routeSelectionStore?.clearSelection(reason: "Selected route has no valid geometry.")
            return
        }

        routeSelectionStore?.select(
            SelectedRoute(
                id: option.id,
                name: option.name,
                coordinates: option.routeCoordinates,
                routeDistanceMeters: option.routeDistanceMeters,
                boundingCircle: boundingCircle
            )
        )
    }

    private func resetRouteOptions(reason: String) {
        routeOptions = []
        clearSelectedRoute(reason: reason)
    }

    private func clearSelectedRoute(reason: String) {
        selectedRouteID = nil
        routeSelectionStore?.clearSelection(reason: reason)
    }
}

extension PlannerViewModel: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        print("[Planner] 🔑 Authorization changed → \(status.rawValue)")

        Task { @MainActor in
            authorizationStatus = status

            switch status {
            case .authorizedAlways, .authorizedWhenInUse:
                errorMessage = nil
                startAutomaticLocationUpdates()
            case .notDetermined:
                if hasRequestedAuthorization {
                    errorMessage = "Waiting for location permission. If no prompt appears, open Settings or reset Simulator privacy."
                }
            case .denied, .restricted:
                errorMessage = "Location permission denied. Open Settings or use manual coordinates."
            default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        print("[Planner] 📍 didUpdateLocations: \(locations.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" })")

        Task { @MainActor in
            guard locationMode == .automatic else { return }
            guard let location = locations.last else { return }
            currentLocation = location
            wind = MockWindManager.wind(for: location.coordinate)
            manager.stopUpdatingLocation()
            isRequestingAutomaticLocation = false
            isUsingDebugFallbackLocation = false
            print("[Planner] ✅ Location set: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("[Planner] ⚠️ didFailWithError: \(error.localizedDescription)")

        Task { @MainActor in
            guard locationMode == .automatic else { return }

            if let coreLocationError = error as? CLError {
                switch coreLocationError.code {
                case .denied:
                    authorizationStatus = manager.authorizationStatus
                    isRequestingAutomaticLocation = false
                    isUsingDebugFallbackLocation = false
                    errorMessage = "Location permission denied. Open Settings or use manual coordinates."
                case .locationUnknown:
                    errorMessage = "Waiting for location fix..."
                    try? await Task.sleep(for: .seconds(2))
                    if locationMode == .automatic, currentLocation == nil, isRequestingAutomaticLocation {
                        print("[Planner] Retrying requestLocation()...")
                        locationManager.requestLocation()

                        #if DEBUG
                        try? await Task.sleep(for: .seconds(1))
                        if currentLocation == nil, isRequestingAutomaticLocation {
                            useDebugFallbackLocation(reason: "Simulator location fix timed out.")
                        }
                        #endif
                    }
                default:
                    isRequestingAutomaticLocation = false
                    isUsingDebugFallbackLocation = false
                    errorMessage = "GPS unavailable: \(coreLocationError.localizedDescription)"
                }
            } else {
                isRequestingAutomaticLocation = false
                isUsingDebugFallbackLocation = false
                errorMessage = "GPS unavailable: \(error.localizedDescription)"
            }
        }
    }
}

struct PlannerWindSnapshot {
    let speedKPH: Double
    let direction: Double

    var compassPoint: String {
        let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int((direction + 22.5) / 45) % points.count
        return points[index]
    }
}

enum MockWindManager {
    static func wind(for coordinate: CLLocationCoordinate2D) -> PlannerWindSnapshot {
        let rawDirection = (coordinate.latitude * 12.7 + coordinate.longitude * 4.3)
            .truncatingRemainder(dividingBy: 360)
        let direction = rawDirection >= 0 ? rawDirection : rawDirection + 360
        let speed = 10 + abs(sin(coordinate.latitude + coordinate.longitude)) * 22
        return PlannerWindSnapshot(speedKPH: speed, direction: direction)
    }
}

struct PlannerRouteOption: Identifiable {
    let id = UUID()
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    let routeCoordinates: [CLLocationCoordinate2D]
    let routeDistanceMeters: CLLocationDistance
    let expectedTravelTime: TimeInterval
    let bearing: Double

    var routeDistanceText: String {
        (routeDistanceMeters / 1_000).formatted(.number.precision(.fractionLength(1))) + " KM"
    }

    var travelTimeText: String {
        let minutes = max(Int(expectedTravelTime / 60), 1)
        return "\(minutes) MIN"
    }
}

private extension MKPolyline {
    var routeCoordinates: [CLLocationCoordinate2D] {
        var coordinates = Array(
            repeating: kCLLocationCoordinate2DInvalid,
            count: pointCount
        )

        getCoordinates(&coordinates, range: NSRange(location: 0, length: pointCount))
        return coordinates.filter(CLLocationCoordinate2DIsValid)
    }
}

#Preview {
    PlannerView()
        .environmentObject(RouteSelectionStore())
}
