//
//  AppTheme.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum AppTheme {
    static let background = Color.black
    static let accent = Color(red: 222 / 255, green: 255 / 255, blue: 154 / 255)
    static let mutedText = Color.white.opacity(0.65)

    #if canImport(UIKit)
    static func configureAppearance() {
        let backgroundColor = UIColor.black
        let accentColor = UIColor(red: 222 / 255, green: 255 / 255, blue: 154 / 255, alpha: 1)
        let mutedColor = UIColor.white.withAlphaComponent(0.65)

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = backgroundColor
        tabAppearance.shadowColor = UIColor.white.withAlphaComponent(0.12)

        [tabAppearance.stackedLayoutAppearance, tabAppearance.inlineLayoutAppearance, tabAppearance.compactInlineLayoutAppearance]
            .forEach { itemAppearance in
                itemAppearance.selected.iconColor = accentColor
                itemAppearance.selected.titleTextAttributes = [.foregroundColor: accentColor]
                itemAppearance.normal.iconColor = mutedColor
                itemAppearance.normal.titleTextAttributes = [.foregroundColor: mutedColor]
            }

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().tintColor = accentColor
        UITabBar.appearance().unselectedItemTintColor = mutedColor

        let navigationAppearance = UINavigationBarAppearance()
        navigationAppearance.configureWithOpaqueBackground()
        navigationAppearance.backgroundColor = backgroundColor
        navigationAppearance.shadowColor = .clear
        navigationAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]

        UINavigationBar.appearance().standardAppearance = navigationAppearance
        UINavigationBar.appearance().compactAppearance = navigationAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navigationAppearance
        UINavigationBar.appearance().tintColor = accentColor
    }
    #endif
}
