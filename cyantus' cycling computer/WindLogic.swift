//
//  WindLogic.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Foundation

enum WindCondition: Equatable {
    case tailwind
    case headwind
    case crosswind
    case unknown

    var label: String {
        switch self {
        case .tailwind:
            "TAILWIND 🟢"
        case .headwind:
            "HEADWIND 🔴"
        case .crosswind:
            "CROSSWIND"
        case .unknown:
            "NO COURSE"
        }
    }
}

enum WindLogic {
    static func angleDifference(course: Double, windDirection: Double) -> Double {
        let course = normalizedDegrees(course)
        let windDirection = normalizedDegrees(windDirection)
        let difference = abs(course - windDirection)
        return min(difference, 360 - difference)
    }

    static func condition(course: Double?, windDirection: Double) -> WindCondition {
        guard let course, course >= 0 else {
            return .unknown
        }

        let difference = angleDifference(course: course, windDirection: windDirection)

        if difference < 45 {
            return .tailwind
        }

        if difference > 135 {
            return .headwind
        }

        return .crosswind
    }

    private static func normalizedDegrees(_ degrees: Double) -> Double {
        let value = degrees.truncatingRemainder(dividingBy: 360)
        return value >= 0 ? value : value + 360
    }
}
