import SwiftUI

// MARK: - Candy

enum CandyType: Int, CaseIterable, Equatable {
    case red, orange, green, blue, purple, pink

    var colors: (Color, Color) {
        switch self {
        case .red: return (Color(red: 1.0, green: 0.3, blue: 0.35), Color(red: 0.8, green: 0.12, blue: 0.18))
        case .orange: return (Color(red: 1.0, green: 0.75, blue: 0.2), Color(red: 0.9, green: 0.55, blue: 0.0))
        case .green: return (Color(red: 0.2, green: 0.9, blue: 0.6), Color(red: 0.0, green: 0.6, blue: 0.4))
        case .blue: return (Color(red: 0.35, green: 0.6, blue: 1.0), Color(red: 0.15, green: 0.35, blue: 0.85))
        case .purple: return (Color(red: 0.7, green: 0.45, blue: 1.0), Color(red: 0.45, green: 0.2, blue: 0.8))
        case .pink: return (Color(red: 1.0, green: 0.5, blue: 0.75), Color(red: 0.85, green: 0.25, blue: 0.55))
        }
    }

    var symbol: String {
        switch self {
        case .red: return "heart.fill"
        case .orange: return "star.fill"
        case .green: return "leaf.fill"
        case .blue: return "drop.fill"
        case .purple: return "diamond.fill"
        case .pink: return "moon.fill"
        }
    }

    static func random() -> CandyType {
        allCases.randomElement()!
    }
}

enum SpecialType: Equatable {
    case none, stripedH, stripedV, wrapped, colorBomb
}

struct Candy: Equatable {
    var type: CandyType
    var special: SpecialType = .none
}

// MARK: - Obstacle Layers

enum FloorType: Equatable {
    case none
    case grass(hp: Int)
    case jelly(hp: Int)
}

enum WrapperType: Equatable {
    case none
    case ice(hp: Int)
    case chain
    case cage(hp: Int)
    case vine
    case bubble
    case curtain
    case shield
}

enum BlockerType: Equatable {
    case none
    case box(hp: Int)
    case honey
    case lava
}

// MARK: - Cell

struct Cell: Equatable {
    var candy: Candy?
    var floor: FloorType = .none
    var wrapper: WrapperType = .none
    var blocker: BlockerType = .none
    var isStone: Bool = false
    var bombTimer: Int = 0

    var hasCandy: Bool { candy != nil }
    var isBlocked: Bool { isStone || blocker != .none }

    var isLocked: Bool {
        switch wrapper {
        case .chain, .cage, .bubble: return true
        default: return false
        }
    }

    var isClearable: Bool {
        if floor != .none { return true }
        if wrapper != .none { return true }
        switch blocker {
        case .box, .honey, .lava: return true
        default: break
        }
        if bombTimer > 0 { return true }
        return false
    }
}

// MARK: - Match Run

struct MatchRun {
    let indices: [Int]
    let isHorizontal: Bool
}

// MARK: - Level Config

struct CellSetup: Equatable {
    var floor: FloorType = .none
    var wrapper: WrapperType = .none
    var blocker: BlockerType = .none
    var isStone: Bool = false
    var bombTimer: Int = 0
}

struct LevelConfig {
    let level: Int
    let timeLimit: Int
    let targetScore: Int
    let star2Time: Int
    let star3Time: Int
    let cellSetups: [Int: CellSetup]
    let objectiveText: String
    let hasObstacles: Bool
}

// MARK: - Seeded RNG

struct SeededRNG: RandomNumberGenerator {
    var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 1 : seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
