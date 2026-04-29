//
//  Item.swift
//  cyantus' cycling computer
//
//  Created by Lin Yu Xiang on 2026/4/30.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
