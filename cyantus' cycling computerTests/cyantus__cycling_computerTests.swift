//
//  cyantus__cycling_computerTests.swift
//  cyantus' cycling computerTests
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Testing
@testable import cyantus__cycling_computer

struct cyantus__cycling_computerTests {

    @Test func windLogicClassifiesTailwindHeadwindAndCrosswind() async throws {
        #expect(WindLogic.condition(course: 10, windDirection: 20) == .tailwind)
        #expect(WindLogic.condition(course: 0, windDirection: 180) == .headwind)
        #expect(WindLogic.condition(course: 0, windDirection: 90) == .crosswind)
        #expect(WindLogic.condition(course: nil, windDirection: 90) == .unknown)
    }

    @Test func windLogicNormalizesAcrossZeroDegrees() async throws {
        #expect(WindLogic.angleDifference(course: 350, windDirection: 10) == 20)
        #expect(WindLogic.angleDifference(course: -10, windDirection: 10) == 20)
    }

}
