//
//  cyantus__cycling_computerApp.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import SwiftUI
import SwiftData

@main
struct cyantus__cycling_computerApp: App {
    init() {
        AppTheme.configureAppearance()
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            BikePart.self,
            RideSession.self,
            UtilityTimer.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(sharedModelContainer)
    }
}
