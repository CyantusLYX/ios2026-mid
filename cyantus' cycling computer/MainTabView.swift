//
//  MainTabView.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import SwiftUI

struct MainTabView: View {
    @StateObject private var routeSelectionStore = RouteSelectionStore()

    var body: some View {
        TabView {
            RideView()
                .environmentObject(routeSelectionStore)
                .tabItem {
                    Label("Ride", systemImage: "speedometer")
                }

            PlannerView()
                .environmentObject(routeSelectionStore)
                .tabItem {
                    Label("Planner", systemImage: "map")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }

            UtilityView()
                .tabItem {
                    Label("Utility", systemImage: "wrench.and.screwdriver")
                }
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    MainTabView()
}
