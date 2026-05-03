//
//  RideView.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import CoreLocation
import SwiftData
import SwiftUI
import UIKit

struct RideView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var routeSelectionStore: RouteSelectionStore
    @Query(sort: \BikePart.lastServiceDate, order: .reverse) private var bikeParts: [BikePart]
    @Query(sort: \UtilityTimer.createdAt, order: .forward) private var utilityTimers: [UtilityTimer]
    @StateObject private var locationManager = LocationManager()
    @State private var isRiding = false
    @State private var windDirection = 90.0
    @State private var rideSaveMessage: String?
    @State private var timerTriggerCounts: [UUID: Int] = [:]
    @State private var completedTimerIDs: Set<UUID> = []
    @State private var activeTimerAlert: RideTimerAlert?

    private var windCondition: WindCondition {
        WindLogic.condition(course: locationManager.course, windDirection: windDirection)
    }

    private var enabledTimers: [UtilityTimer] {
        utilityTimers.filter(\.isEnabled)
    }

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 16) {
                        header

                        RideRouteMapView(
                            recordedCoordinates: locationManager.routeCoordinates,
                            plannedCoordinates: routeSelectionStore.remainingRouteCoordinates,
                            currentCoordinate: locationManager.currentLocation?.coordinate
                        )
                            .frame(height: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(AppTheme.accent.opacity(0.35), lineWidth: 1)
                            }

                        if let selectedRoute = routeSelectionStore.selectedRoute {
                            routeStatusPanel(selectedRoute)
                        }

                        if let locationErrorMessage = locationManager.locationErrorMessage {
                            Text(locationErrorMessage)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        speedPanel

                        HStack(spacing: 12) {
                            metricPanel(title: "DIST", value: distanceText, unit: "KM")
                            metricPanel(title: "TIME", value: elapsedText, unit: "")
                        }

                        if let rideSaveMessage {
                            Text(rideSaveMessage)
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(AppTheme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        windPanel
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .padding(.bottom, 18)
                }
                .safeAreaPadding(.top, 6)

                rideControls
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                    .background(AppTheme.background.opacity(0.96))
            }

            if let activeTimerAlert {
                timerAlertBanner(activeTimerAlert)
                    .padding(.horizontal, 18)
                    .safeAreaPadding(.top, 8)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: activeTimerAlert?.id)
        .onChange(of: locationManager.isSimulatingRide) { _, isSimulating in
            isSimulating ? startRide() : stopRide()
        }
        .onChange(of: locationManager.elapsedTime) { _, _ in
            evaluateUtilityTimers()
        }
        .onChange(of: locationManager.distanceMeters) { _, _ in
            evaluateUtilityTimers()
        }
        .onChange(of: locationManager.routeCoordinates.count) { _, _ in
            guard let currentLocation = locationManager.currentLocation else { return }
            routeSelectionStore.updateRouteProgress(with: currentLocation)
            clearPlannedRouteIfNeeded(for: currentLocation)
        }
    }

    private var header: some View {
        ZStack {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RIDE")
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.accent)

                    Text(isRiding ? "LIVE TRACKING" : "READY")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }

                Spacer()

                Image(systemName: "location.north.line.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppTheme.accent)
                    .rotationEffect(.degrees(locationManager.course ?? 0))
                    .animation(.easeInOut(duration: 0.2), value: locationManager.course)
            }

            if !enabledTimers.isEmpty {
                RideTimerCarouselView(
                    timers: enabledTimers,
                    rideDistanceKilometers: isRiding ? locationManager.distanceMeters / 1_000 : 0,
                    elapsedTime: isRiding ? locationManager.elapsedTime : 0,
                    triggerCounts: timerTriggerCounts,
                    completedTimerIDs: completedTimerIDs
                )
                .frame(width: 168, height: 66)
            }
        }
    }

    private var speedPanel: some View {
        VStack(spacing: 0) {
            Text(speedText)
                .font(.system(size: 82, weight: .black, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.65)
                .foregroundStyle(.white)

            Text("KM/H")
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func routeStatusPanel(_ route: SelectedRoute) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(.cyan)

            VStack(alignment: .leading, spacing: 3) {
                Text("PLANNED ROUTE")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)

                Text(route.name.uppercased())
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }

            Spacer()

            Text((route.routeDistanceMeters / 1_000).formatted(.number.precision(.fractionLength(1))) + " KM")
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.accent)
                .monospacedDigit()
        }
        .padding(12)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color.cyan.opacity(0.35), lineWidth: 1)
        }
    }

    private var windPanel: some View {
        VStack(spacing: 12) {
            HStack {
                Text("WIND ANGLE")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.mutedText)

                Spacer()

                Text("\(Int(windDirection))°")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(AppTheme.accent)
                    .monospacedDigit()
            }

            HStack {
                Text(windCondition.label)
                    .font(.system(size: 25, weight: .black, design: .rounded))
                    .foregroundStyle(windConditionColor)

                Spacer()

                Image(systemName: "wind")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(windConditionColor)
            }

            Slider(value: $windDirection, in: 0...359, step: 1)
                .tint(AppTheme.accent)
        }
        .padding(16)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var rideControls: some View {
        HStack(spacing: 12) {
            Button {
                isRiding ? stopRide() : startRide()
            } label: {
                Label(isRiding ? "Stop" : "Start", systemImage: isRiding ? "stop.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(isRiding ? .red : AppTheme.accent)
            .foregroundStyle(isRiding ? .white : .black)

            Button {
                if locationManager.isSimulatingRide {
                    locationManager.isSimulatingRide = false
                }

                locationManager.resetRide()
                resetTimerRuntime()
                isRiding = false
                rideSaveMessage = nil
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .frame(width: 48)
            }
            .buttonStyle(.bordered)
            .tint(AppTheme.accent)
            .disabled(isRiding)
        }
        .font(.system(size: 17, weight: .black, design: .rounded))
        .controlSize(.large)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.white.opacity(0.12))
                .frame(height: 1)
                .offset(y: -10)
        }
    }

    private func metricPanel(title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(value)
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)

                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.accent)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func startRide() {
        rideSaveMessage = nil
        resetTimerRuntime()
        isRiding = true
        locationManager.startRide()
    }

    private func stopRide() {
        let shouldRecordRide = isRiding
        let startTime = locationManager.rideStartDate ?? Date()
        let endTime = Date()
        let totalDistanceMeters = locationManager.distanceMeters
        let duration = locationManager.elapsedTime
        let routeCoordinates = locationManager.routeCoordinates

        isRiding = false

        if locationManager.isSimulatingRide {
            locationManager.isSimulatingRide = false
        }

        locationManager.stopRide()
        resetTimerRuntime()

        if shouldRecordRide {
            saveRide(
                startTime: startTime,
                endTime: endTime,
                totalDistanceMeters: totalDistanceMeters,
                duration: duration,
                routeCoordinates: routeCoordinates
            )
        }
    }

    private func saveRide(
        startTime: Date,
        endTime: Date,
        totalDistanceMeters: Double,
        duration: TimeInterval,
        routeCoordinates: [CLLocationCoordinate2D]
    ) {
        guard totalDistanceMeters > 0 else {
            rideSaveMessage = "Ride stopped. No mileage recorded."
            return
        }

        let distanceKilometers = totalDistanceMeters / 1_000
        let averageSpeedKmh = duration > 0 ? distanceKilometers / (duration / 3_600) : 0

        for part in bikeParts {
            part.totalMileage += distanceKilometers
        }

        if totalDistanceMeters >= 2_000 {
            let session = RideSession(
                startTime: startTime,
                endTime: endTime,
                totalDistanceMeters: totalDistanceMeters,
                averageSpeedKmh: averageSpeedKmh,
                routeCoordinates: routeCoordinates
            )

            modelContext.insert(session)
        }

        do {
            try modelContext.save()
            if totalDistanceMeters >= 2_000 {
                rideSaveMessage = "Saved \(distanceKilometers.formatted(.number.precision(.fractionLength(2)))) km to history and \(bikeParts.count) consumable\(bikeParts.count == 1 ? "" : "s")."
            } else {
                rideSaveMessage = "Under 2 km: added to consumables only. No route history created."
            }
        } catch {
            rideSaveMessage = "Failed to save ride mileage."
            assertionFailure("Failed to save ride mileage: \(error)")
        }
    }

    private func clearPlannedRouteIfNeeded(for currentLocation: CLLocation) {
        if routeSelectionStore.isOutsideSelectedRouteBuffer(currentLocation) {
            routeSelectionStore.clearSelection(reason: "Current location moved outside the planned route buffer.")
        }
    }

    private func evaluateUtilityTimers() {
        guard isRiding else { return }

        for timer in enabledTimers {
            let targetValue = targetValue(for: timer)
            guard targetValue > 0 else { continue }

            let currentValue = currentValue(for: timer)

            if timer.repeats {
                let intervalsReached = Int(currentValue / targetValue)
                let triggeredIntervals = timerTriggerCounts[timer.id] ?? 0

                if intervalsReached > triggeredIntervals {
                    timerTriggerCounts[timer.id] = intervalsReached
                    trigger(timer)
                }
            } else if currentValue >= targetValue, !completedTimerIDs.contains(timer.id) {
                completedTimerIDs.insert(timer.id)
                timerTriggerCounts[timer.id] = 1
                trigger(timer)
            }
        }
    }

    private func trigger(_ timer: UtilityTimer) {
        let alert = RideTimerAlert(
            timerName: timer.name,
            triggerText: triggerText(for: timer)
        )
        activeTimerAlert = alert
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if activeTimerAlert?.id == alert.id {
                activeTimerAlert = nil
            }
        }
    }

    private func resetTimerRuntime() {
        timerTriggerCounts = [:]
        completedTimerIDs = []
        activeTimerAlert = nil
    }

    private func targetValue(for timer: UtilityTimer) -> Double {
        switch timer.triggerMode {
        case .distance:
            timer.targetDistanceKilometers
        case .time:
            timer.targetDuration
        }
    }

    private func currentValue(for timer: UtilityTimer) -> Double {
        switch timer.triggerMode {
        case .distance:
            locationManager.distanceMeters / 1_000
        case .time:
            locationManager.elapsedTime
        }
    }

    private func triggerText(for timer: UtilityTimer) -> String {
        switch timer.triggerMode {
        case .distance:
            "\(timer.targetDistanceKilometers.formatted(.number.precision(.fractionLength(1)))) KM"
        case .time:
            formatDuration(timer.targetDuration)
        }
    }

    private func timerAlertBanner(_ alert: RideTimerAlert) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "bell.and.waves.left.and.right.fill")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(.black)

            VStack(alignment: .leading, spacing: 2) {
                Text("REMINDER")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .foregroundStyle(.black.opacity(0.68))

                Text("\(alert.timerName.uppercased()) / \(alert.triggerText)")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer()
        }
        .padding(14)
        .background(AppTheme.accent)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: AppTheme.accent.opacity(0.28), radius: 16, y: 6)
    }

    private var speedText: String {
        locationManager.speedKPH.formatted(.number.precision(.fractionLength(1)))
    }

    private var distanceText: String {
        (locationManager.distanceMeters / 1_000).formatted(.number.precision(.fractionLength(2)))
    }

    private var elapsedText: String {
        let totalSeconds = Int(locationManager.elapsedTime)
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }

        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = max(Int(duration), 0)
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }

        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var windConditionColor: Color {
        switch windCondition {
        case .tailwind:
            AppTheme.accent
        case .headwind:
            .red
        case .crosswind:
            .white
        case .unknown:
            AppTheme.mutedText
        }
    }
}

private struct RideTimerAlert: Identifiable, Equatable {
    let id = UUID()
    let timerName: String
    let triggerText: String
}

private struct RideTimerCarouselView: View {
    let timers: [UtilityTimer]
    let rideDistanceKilometers: Double
    let elapsedTime: TimeInterval
    let triggerCounts: [UUID: Int]
    let completedTimerIDs: Set<UUID>
    @State private var selectedTimerID: UUID?

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTimerID) {
                ForEach(timers) { timer in
                    RideTimerTile(
                        timer: timer,
                        rideDistanceKilometers: rideDistanceKilometers,
                        elapsedTime: elapsedTime,
                        triggerCount: triggerCounts[timer.id] ?? 0,
                        isCompleted: completedTimerIDs.contains(timer.id)
                    )
                    .padding(.horizontal, 2)
                    .tag(Optional(timer.id))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            if timers.count > 1 {
                HStack(spacing: 4) {
                    ForEach(timers) { timer in
                        Circle()
                            .fill(timer.id == selectedTimerID ? AppTheme.accent : .white.opacity(0.32))
                            .frame(width: 4, height: 4)
                    }
                }
                .padding(.bottom, 5)
                .allowsHitTesting(false)
            }
        }
        .onAppear {
            if selectedTimerID == nil {
                selectedTimerID = timers.first?.id
            }
        }
        .onChange(of: timers.map(\.id)) { _, timerIDs in
            guard let selectedTimerID, timerIDs.contains(selectedTimerID) else {
                self.selectedTimerID = timerIDs.first
                return
            }
        }
    }
}

private struct RideTimerTile: View {
    let timer: UtilityTimer
    let rideDistanceKilometers: Double
    let elapsedTime: TimeInterval
    let triggerCount: Int
    let isCompleted: Bool

    private var targetValue: Double {
        switch timer.triggerMode {
        case .distance:
            timer.targetDistanceKilometers
        case .time:
            timer.targetDuration
        }
    }

    private var currentValue: Double {
        switch timer.triggerMode {
        case .distance:
            rideDistanceKilometers
        case .time:
            elapsedTime
        }
    }

    private var remainingText: String {
        guard targetValue > 0 else { return "--" }

        if isCompleted, !timer.repeats {
            return "DONE"
        }

        let nextTargetValue = timer.repeats ? Double(triggerCount + 1) * targetValue : targetValue
        let remainingValue = max(nextTargetValue - currentValue, 0)

        switch timer.triggerMode {
        case .distance:
            return "\(remainingValue.formatted(.number.precision(.fractionLength(1)))) KM LEFT"
        case .time:
            return "\(formatDuration(remainingValue)) LEFT"
        }
    }

    var body: some View {
        VStack(spacing: 3) {
            Text(timer.name.uppercased())
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(AppTheme.accent)
                .lineLimit(1)

            Text(remainingText)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.68)
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.accent.opacity(0.2), lineWidth: 1)
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = max(Int(duration), 0)
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds / 60 % 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }

        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    RideView()
        .environmentObject(RouteSelectionStore())
}
