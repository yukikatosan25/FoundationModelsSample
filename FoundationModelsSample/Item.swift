//
//  Item.swift
//  FoundationModelsSample
//
//  Created by 加藤雄輝 on 2026/04/01.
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
