import Foundation

enum ObstacleCategory: CaseIterable {
    case grass1, grass2, jelly1, jelly2
    case ice1, ice2, chain, cage1, cage2
    case box1, box2, box3, stone
    case honey, vine, curtain, shield
    case bubble, bomb, lava
}

struct LevelGenerator {

    static func generate(level: Int) -> LevelConfig {
        var rng = SeededRNG(seed: UInt64(level) &* 31337 &+ 12345)
        let available = availableObstacles(at: level)

        let timeLimit = max(30, 62 - level / 18)

        if available.isEmpty {
            let target = 200 + level * 40
            return LevelConfig(
                level: level, timeLimit: timeLimit, targetScore: target,
                star2Time: timeLimit * 2 / 3, star3Time: timeLimit / 3,
                cellSetups: [:],
                objectiveText: "목표 점수를 달성하세요!",
                hasObstacles: false
            )
        }

        let obstacleCount = min(3 + level / 22, 26)
        let typeCount = min(available.count, 1 + level / 120)
        let selectedTypes = pickRandom(from: available, count: typeCount, rng: &rng)

        var positions = Set<Int>()
        var attempts = 0
        while positions.count < obstacleCount && attempts < 400 {
            let pos = Int(rng.next() % 64)
            let row = pos / 8, col = pos % 8
            let rowCount = positions.filter { $0 / 8 == row }.count
            let colCount = positions.filter { $0 % 8 == col }.count
            if rowCount < 5 && colCount < 5 && !positions.contains(pos) {
                positions.insert(pos)
            }
            attempts += 1
        }

        var setups: [Int: CellSetup] = [:]
        for pos in positions {
            let cat = selectedTypes[Int(rng.next() % UInt64(selectedTypes.count))]
            setups[pos] = makeSetup(cat)
        }

        let targetScore = 300 + level * 35
        return LevelConfig(
            level: level, timeLimit: timeLimit, targetScore: targetScore,
            star2Time: max(5, timeLimit * 2 / 3),
            star3Time: max(10, timeLimit / 3),
            cellSetups: setups,
            objectiveText: describeObjective(setups),
            hasObstacles: true
        )
    }

    static func availableObstacles(at level: Int) -> [ObstacleCategory] {
        var t: [ObstacleCategory] = []
        if level >= 5 { t.append(.grass1) }
        if level >= 30 { t.append(.grass2) }
        if level >= 40 { t.append(.jelly1) }
        if level >= 80 { t.append(.ice1) }
        if level >= 100 { t.append(.jelly2) }
        if level >= 120 { t.append(.chain) }
        if level >= 120 { t.append(.box1) }
        if level >= 170 { t.append(.ice2) }
        if level >= 170 { t.append(.box2) }
        if level >= 230 { t.append(.cage1) }
        if level >= 230 { t.append(.curtain) }
        if level >= 300 { t.append(.stone) }
        if level >= 300 { t.append(.box3) }
        if level >= 350 { t.append(.cage2) }
        if level >= 400 { t.append(.honey) }
        if level >= 450 { t.append(.shield) }
        if level >= 500 { t.append(.vine) }
        if level >= 550 { t.append(.bomb) }
        if level >= 600 { t.append(.bubble) }
        if level >= 700 { t.append(.lava) }
        return t
    }

    private static func pickRandom(from array: [ObstacleCategory], count: Int, rng: inout SeededRNG) -> [ObstacleCategory] {
        guard !array.isEmpty, count > 0 else { return [] }
        var shuffled = array
        for i in stride(from: shuffled.count - 1, through: 1, by: -1) {
            let j = Int(rng.next() % UInt64(i + 1))
            shuffled.swapAt(i, j)
        }
        return Array(shuffled.prefix(min(count, shuffled.count)))
    }

    private static func makeSetup(_ cat: ObstacleCategory) -> CellSetup {
        switch cat {
        case .grass1: return CellSetup(floor: .grass(hp: 1))
        case .grass2: return CellSetup(floor: .grass(hp: 2))
        case .jelly1: return CellSetup(floor: .jelly(hp: 1))
        case .jelly2: return CellSetup(floor: .jelly(hp: 2))
        case .ice1: return CellSetup(wrapper: .ice(hp: 1))
        case .ice2: return CellSetup(wrapper: .ice(hp: 2))
        case .chain: return CellSetup(wrapper: .chain)
        case .cage1: return CellSetup(wrapper: .cage(hp: 1))
        case .cage2: return CellSetup(wrapper: .cage(hp: 2))
        case .box1: return CellSetup(blocker: .box(hp: 1))
        case .box2: return CellSetup(blocker: .box(hp: 2))
        case .box3: return CellSetup(blocker: .box(hp: 3))
        case .stone: return CellSetup(isStone: true)
        case .honey: return CellSetup(blocker: .honey)
        case .vine: return CellSetup(wrapper: .vine)
        case .curtain: return CellSetup(wrapper: .curtain)
        case .shield: return CellSetup(wrapper: .shield)
        case .bubble: return CellSetup(wrapper: .bubble)
        case .bomb: return CellSetup(bombTimer: 15)
        case .lava: return CellSetup(blocker: .lava)
        }
    }

    private static func describeObjective(_ setups: [Int: CellSetup]) -> String {
        var names = Set<String>()
        for (_, s) in setups {
            switch s.floor {
            case .grass: names.insert("잔디")
            case .jelly: names.insert("젤리")
            case .none: break
            }
            switch s.wrapper {
            case .ice: names.insert("얼음")
            case .chain: names.insert("체인")
            case .cage: names.insert("새장")
            case .vine: names.insert("덩굴")
            case .curtain: names.insert("커튼")
            case .bubble: names.insert("버블")
            case .shield: names.insert("방패")
            case .none: break
            }
            switch s.blocker {
            case .box: names.insert("상자")
            case .honey: names.insert("꿀")
            case .lava: names.insert("용암")
            case .none: break
            }
            if s.isStone { names.insert("돌") }
            if s.bombTimer > 0 { names.insert("폭탄") }
        }
        if names.isEmpty { return "목표 점수를 달성하세요!" }
        return "장애물을 제거하세요! (\(names.sorted().joined(separator: ", ")))"
    }
}
