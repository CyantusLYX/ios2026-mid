//
//  RideRouteMapView.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import CoreLocation
import MapKit
import SwiftUI

struct RideRouteMapView: View {
    let recordedCoordinates: [CLLocationCoordinate2D]
    let plannedCoordinates: [CLLocationCoordinate2D]
    let currentCoordinate: CLLocationCoordinate2D?

    @State private var cameraPosition: MapCameraPosition = .userLocation(
        fallback: .region(Self.defaultRegion)
    )
    @State private var isFollowingCurrentPosition = true

    private static let defaultRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 25.0330, longitude: 121.5654),
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )

    private var currentCoordinateKey: String {
        guard let currentCoordinate else { return "none" }
        return "\(currentCoordinate.latitude),\(currentCoordinate.longitude)"
    }

    var body: some View {
        Map(position: $cameraPosition, interactionModes: .all) {
            if plannedCoordinates.count >= 2 {
                MapPolyline(coordinates: plannedCoordinates)
                    .stroke(.cyan.opacity(0.78), lineWidth: 4)
            }

            if recordedCoordinates.count >= 2 {
                MapPolyline(coordinates: recordedCoordinates)
                    .stroke(AppTheme.accent, lineWidth: 6)
            }

            if let currentCoordinate {
                Annotation("Current Position", coordinate: currentCoordinate) {
                    ZStack {
                        Circle()
                            .fill(.black)
                            .frame(width: 24, height: 24)

                        Circle()
                            .fill(AppTheme.accent)
                            .frame(width: 14, height: 14)
                    }
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
                }
            } else {
                UserAnnotation()
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .onAppear {
            followCurrentPosition()
        }
        .onChange(of: currentCoordinateKey) { _, _ in
            if isFollowingCurrentPosition {
                followCurrentPosition()
            }
        }
        .onMapCameraChange(frequency: .onEnd) { _ in
            if cameraPosition.positionedByUser {
                isFollowingCurrentPosition = false
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                isFollowingCurrentPosition = true
                followCurrentPosition()
            } label: {
                Image(systemName: isFollowingCurrentPosition ? "location.fill" : "location")
                    .font(.system(size: 17, weight: .black))
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.black)
            .background(AppTheme.accent)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.45), radius: 6, y: 3)
            .padding(12)
            .accessibilityLabel("Follow Current Location")
        }
    }

    private func followCurrentPosition() {
        cameraPosition = .userLocation(fallback: .region(fallbackRegion))
    }

    private var fallbackRegion: MKCoordinateRegion {
        let center = currentCoordinate
            ?? recordedCoordinates.last
            ?? plannedCoordinates.first
            ?? Self.defaultRegion.center

        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
        )
    }
}
