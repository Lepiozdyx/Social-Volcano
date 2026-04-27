import SwiftData
import Foundation
import SwiftUI

// MARK: - Court Type

enum CourtType: String, CaseIterable, Codable {
    case socialGroup  = "Social Group"
    case workStructure = "Work Structure"
    case eventNetwork = "Event Network"
    case custom       = "Custom"
}

// MARK: - Court Color

enum CourtColor: String, CaseIterable, Codable {
    case gold   = "Gold"
    case pink   = "Pink"
    case blue   = "Blue"
    case green  = "Green"
    case white  = "White"
    case black  = "Black"
    case red    = "Red"
    case silver = "Silver"
    case yellow = "Yellow"
    
    var color: Color {
        switch self {
        case .gold:   return Color(red: 0.85, green: 0.65, blue: 0.13)
        case .pink:   return Color(red: 0.9,  green: 0.4,  blue: 0.7)
        case .blue:   return Color(red: 0.3,  green: 0.55, blue: 0.95)
        case .green:  return Color(red: 0.3,  green: 0.75, blue: 0.4)
        case .white:  return Color.white
        case .black:  return Color(white: 0.25)
        case .red:    return Color(red: 0.85, green: 0.2,  blue: 0.2)
        case .silver: return Color(white: 0.65)
        case .yellow: return Color(red: 0.95, green: 0.85, blue: 0.1)
        }
    }
}

// MARK: - Person Node

@Model
class PersonNode {
    var id = UUID()
    var name: String
    var role: String
    var whereMet: String
    var tag: String
    var notes: String
    
    // Canvas position
    var x: Double
    var y: Double
    
    // Court membership (stored as UUID strings)
    var courtIDs: [String]
    
    init(name: String, role: String = "", whereMet: String = "", tag: String = "", notes: String = "", x: Double = 200, y: Double = 300) {
        self.name = name
        self.role = role
        self.whereMet = whereMet
        self.tag = tag
        self.notes = notes
        self.x = x
        self.y = y
        self.courtIDs = []
    }
}

// MARK: - Court

@Model
class Court {
    var id = UUID()
    var name: String
    var type: CourtType
    var courtColor: CourtColor
    
    // Circle on canvas
    var x: Double
    var y: Double
    var radius: Double
    
    init(name: String, type: CourtType = .custom, courtColor: CourtColor = .gold, x: Double = 150, y: Double = 250, radius: Double = 120) {
        self.name = name
        self.type = type
        self.courtColor = courtColor
        self.x = x
        self.y = y
        self.radius = radius
    }
}

// MARK: - Connection

@Model
class Connection {
    var id = UUID()
    var fromID: String  // PersonNode.id.uuidString
    var toID: String    // PersonNode.id.uuidString
    
    init(fromID: String, toID: String) {
        self.fromID = fromID
        self.toID = toID
    }
}
