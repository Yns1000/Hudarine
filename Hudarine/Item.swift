//
//  Item.swift
//  Hudarine
//
//  Created by Younes Boughriet on 07/03/2026.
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
