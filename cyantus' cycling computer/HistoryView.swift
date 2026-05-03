//
//  HistoryView.swift
//  cyantus' cycling computer
//
//  Created by Codex on 2026/5/4.
//

import MapKit
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(sort: \RideSession.startTime, order: .reverse) private var rideSessions: [RideSession]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header

                        if rideSessions.isEmpty {
                            emptyState
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(rideSessions) { session in
                                    RideHistoryCard(session: session)
                                }
                            }
                        }
                    }
                    .padding(18)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("HISTORY")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(.white)

            Text("Review completed ride timelines and routes.")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.mutedText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(AppTheme.accent)

            VStack(spacing: 6) {
                Text("NO HISTORY")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text("2.0 km+ rides will appear here.")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(AppTheme.mutedText)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct RideHistoryCard: View {
    let session: RideSession

    private var distanceKilometers: Double {
        session.totalDistanceMeters / 1_000
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(dateText)
                        .font(.system(size: 21, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text(timeRangeText)
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                        .monospacedDigit()
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 5) {
                    Text("\(distanceKilometers.formatted(.number.precision(.fractionLength(2)))) KM")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.accent)
                        .monospacedDigit()

                    Text("\(session.averageSpeedKmh.formatted(.number.precision(.fractionLength(1)))) KM/H AVG")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                        .monospacedDigit()
                }
            }

            RideHistoryMapPreview(coordinates: session.routeCoordinates)
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.accent.opacity(0.18), lineWidth: 1)
                }
        }
        .padding(14)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var dateText: String {
        session.startTime.formatted(.dateTime.month(.defaultDigits).day())
    }

    private var timeRangeText: String {
        let start = session.startTime.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        let end = session.endTime.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        return "\(start) - \(end)"
    }
}

private struct RideHistoryMapPreview: View {
    let coordinates: [CLLocationCoordinate2D]

    var body: some View {
        if coordinates.count >= 2 {
            Map(interactionModes: []) {
                MapPolyline(coordinates: coordinates)
                    .stroke(AppTheme.accent, lineWidth: 4)
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .safeAreaPadding(20)
            .allowsHitTesting(false)
        } else {
            ZStack {
                Color.white.opacity(0.05)

                VStack(spacing: 8) {
                    Image(systemName: "map")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(AppTheme.accent)

                    Text("NO ROUTE DATA")
                        .font(.system(size: 12, weight: .black, design: .rounded))
                        .foregroundStyle(AppTheme.mutedText)
                }
            }
        }
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: RideSession.self, inMemory: true)
}
