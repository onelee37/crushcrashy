import SwiftUI

// MARK: - Types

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
    case none
    case stripedH
    case stripedV
    case wrapped
    case colorBomb
}

struct Candy: Equatable {
    var type: CandyType
    var special: SpecialType

    init(_ type: CandyType, special: SpecialType = .none) {
        self.type = type
        self.special = special
    }
}

struct MatchRun {
    let indices: [Int]
    let isHorizontal: Bool
}

struct LevelConfig {
    let level: Int
    let targetScore: Int
    let maxMoves: Int
    let star2Score: Int
    let star3Score: Int
}

// MARK: - Game Model

@Observable
class GameModel {
    let size = 8

    var grid: [Candy?] = []
    var score = 0
    var movesLeft = 30
    var selectedCell: Int? = nil
    var isGameOver = false
    var isBusy = false
    var message = "블록을 탭하여 매치하세요!"
    var level: LevelConfig
    var showResult = false
    var earnedStars = 0
    var comboCount = 0
    var hintCells: (Int, Int)? = nil

    let sound = SoundManager()
    private var hintWork: DispatchWorkItem?

    init() {
        level = LevelConfig(level: 1, targetScore: 500, maxMoves: 30, star2Score: 800, star3Score: 1200)
        startGame()
    }

    func index(_ row: Int, _ col: Int) -> Int { row * size + col }
    private func row(_ index: Int) -> Int { index / size }
    private func col(_ index: Int) -> Int { index % size }

    private func isAdjacent(_ a: Int, _ b: Int) -> Bool {
        abs(row(a) - row(b)) + abs(col(a) - col(b)) == 1
    }

    // MARK: - Lifecycle

    func startGame() {
        score = 0
        movesLeft = level.maxMoves
        isGameOver = false
        isBusy = false
        selectedCell = nil
        showResult = false
        earnedStars = 0
        comboCount = 0
        hintCells = nil
        message = "블록을 탭하여 매치하세요!"
        seedGrid()
        ensureValidMoves()
        sound.startBackgroundMusic()
        scheduleHint()
    }

    func nextLevel() {
        let next = level.level + 1
        let target = 500 + (next - 1) * 200
        level = LevelConfig(
            level: next,
            targetScore: target,
            maxMoves: max(20, 32 - next),
            star2Score: Int(Double(target) * 1.6),
            star3Score: Int(Double(target) * 2.4)
        )
        startGame()
    }

    private func seedGrid() {
        grid = Array(repeating: nil, count: size * size)
        for r in 0..<size {
            for c in 0..<size {
                var type = CandyType.random()
                while (c >= 2 && grid[index(r, c - 1)]?.type == type && grid[index(r, c - 2)]?.type == type) ||
                      (r >= 2 && grid[index(r - 1, c)]?.type == type && grid[index(r - 2, c)]?.type == type) {
                    type = CandyType.random()
                }
                grid[index(r, c)] = Candy(type)
            }
        }
    }

    private func endGame() {
        isGameOver = true
        hintWork?.cancel()
        hintCells = nil
        if score >= level.star3Score { earnedStars = 3 }
        else if score >= level.star2Score { earnedStars = 2 }
        else if score >= level.targetScore { earnedStars = 1 }
        else { earnedStars = 0 }
        showResult = true
        message = earnedStars > 0 ? "레벨 클리어!" : "목표 점수에 도달하지 못했어요"
        if earnedStars > 0 { sound.playWin() } else { sound.playFail() }
    }

    // MARK: - Hint

    private func scheduleHint() {
        hintWork?.cancel()
        hintCells = nil
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.isGameOver, !self.isBusy else { return }
            self.hintCells = self.findValidMove()
        }
        hintWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: work)
    }

    // MARK: - Valid Moves

    private func findValidMove() -> (Int, Int)? {
        for r in 0..<size {
            for c in 0..<size {
                let idx = index(r, c)
                guard grid[idx] != nil else { continue }
                if grid[idx]?.special == .colorBomb {
                    if c < size - 1, grid[index(r, c + 1)] != nil { return (idx, index(r, c + 1)) }
                    if r < size - 1, grid[index(r + 1, c)] != nil { return (idx, index(r + 1, c)) }
                }
                if c < size - 1 {
                    let right = index(r, c + 1)
                    if grid[right] != nil {
                        grid.swapAt(idx, right)
                        let has = !findRawRuns().isEmpty
                        grid.swapAt(idx, right)
                        if has { return (idx, right) }
                    }
                }
                if r < size - 1 {
                    let down = index(r + 1, c)
                    if grid[down] != nil {
                        grid.swapAt(idx, down)
                        let has = !findRawRuns().isEmpty
                        grid.swapAt(idx, down)
                        if has { return (idx, down) }
                    }
                }
            }
        }
        return nil
    }

    private func ensureValidMoves() {
        var attempts = 0
        while findValidMove() == nil && attempts < 10 {
            shuffleBoard()
            attempts += 1
        }
        if findValidMove() == nil { seedGrid() }
    }

    private func shuffleBoard() {
        var regularIndices: [Int] = []
        var regularCandies: [Candy] = []
        for i in grid.indices {
            if let candy = grid[i], candy.special == .none {
                regularIndices.append(i)
                regularCandies.append(candy)
            }
        }
        regularCandies.shuffle()
        for (i, idx) in regularIndices.enumerated() {
            grid[idx] = regularCandies[i]
        }
        message = "보드가 섞였습니다!"
    }

    // MARK: - Input

    func cellTapped(_ cellIndex: Int) {
        guard !isGameOver, !isBusy, grid.indices.contains(cellIndex), grid[cellIndex] != nil else { return }
        hintCells = nil

        if let selected = selectedCell {
            if selected == cellIndex {
                selectedCell = nil
                scheduleHint()
                return
            }
            if isAdjacent(selected, cellIndex) {
                trySwap(selected, cellIndex)
            } else {
                selectedCell = cellIndex
                scheduleHint()
            }
        } else {
            selectedCell = cellIndex
            scheduleHint()
        }
    }

    // MARK: - Swap

    private func trySwap(_ a: Int, _ b: Int) {
        isBusy = true
        comboCount = 0
        hintWork?.cancel()
        hintCells = nil

        guard let cA = grid[a], let cB = grid[b] else {
            isBusy = false
            return
        }

        // Both specials → combo
        if cA.special != .none && cB.special != .none {
            selectedCell = nil
            movesLeft -= 1
            handleSpecialCombo(a, b, cA, cB)
            return
        }

        // One color bomb
        if cA.special == .colorBomb || cB.special == .colorBomb {
            selectedCell = nil
            movesLeft -= 1
            handleColorBombSwap(a, b)
            return
        }

        // Regular swap
        grid.swapAt(a, b)
        let runs = findRawRuns()
        if runs.isEmpty {
            grid.swapAt(a, b)
            selectedCell = nil
            isBusy = false
            message = "매치가 안 돼요!"
            scheduleHint()
            return
        }

        selectedCell = nil
        movesLeft -= 1
        sound.playMatch()
        processMatchesAndCascade(swapPos: b)
    }

    // MARK: - Match Finding

    private func findRawRuns() -> [MatchRun] {
        var runs: [MatchRun] = []

        for r in 0..<size {
            var start = 0
            for c in 1...size {
                let cur = c < size ? grid[index(r, c)]?.type : nil
                let prev = grid[index(r, c - 1)]?.type
                if cur != nil && cur == prev { continue }
                if prev != nil && (c - start) >= 3 {
                    runs.append(MatchRun(indices: (start..<c).map { index(r, $0) }, isHorizontal: true))
                }
                start = c
            }
        }

        for c in 0..<size {
            var start = 0
            for r in 1...size {
                let cur = r < size ? grid[index(r, c)]?.type : nil
                let prev = grid[index(r - 1, c)]?.type
                if cur != nil && cur == prev { continue }
                if prev != nil && (r - start) >= 3 {
                    runs.append(MatchRun(indices: (start..<r).map { index($0, c) }, isHorizontal: false))
                }
                start = r
            }
        }

        return runs
    }

    // MARK: - Match Processing + Cascade

    private func processMatchesAndCascade(swapPos: Int? = nil) {
        let runs = findRawRuns()
        if runs.isEmpty {
            finishCascade()
            return
        }

        var allMatched = Set<Int>()
        for run in runs { allMatched.formUnion(run.indices) }

        let newSpecials = determineSpecials(runs: runs, swapPos: swapPos)
        let chainRemoved = activateSpecialsInSet(allMatched)
        allMatched.formUnion(chainRemoved)

        comboCount += 1
        let multiplier = min(comboCount, 5)
        let gained = allMatched.count * 10 * multiplier
        score += gained

        if comboCount > 1 {
            message = "x\(comboCount) 콤보! +\(gained)점"
            sound.playCombo()
        }

        // Save types before clearing
        var savedTypes: [Int: CandyType] = [:]
        for (pos, _) in newSpecials {
            savedTypes[pos] = grid[pos]?.type
        }

        let specialPositions = Set(newSpecials.map { $0.0 })
        for idx in allMatched where !specialPositions.contains(idx) {
            grid[idx] = nil
        }

        for (pos, specialType) in newSpecials {
            let type = savedTypes[pos] ?? CandyType.random()
            grid[pos] = Candy(type, special: specialType)
        }

        collapseBoard()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.processMatchesAndCascade()
        }
    }

    // MARK: - Special Determination

    private func determineSpecials(runs: [MatchRun], swapPos: Int?) -> [(Int, SpecialType)] {
        var specials: [(Int, SpecialType)] = []
        var usedRuns = Set<Int>()

        // 1) 5+ in a row → color bomb
        for (ri, run) in runs.enumerated() {
            if run.indices.count >= 5 {
                let pos = (swapPos != nil && run.indices.contains(swapPos!)) ? swapPos! : run.indices[run.indices.count / 2]
                specials.append((pos, .colorBomb))
                usedRuns.insert(ri)
            }
        }

        // 2) L/T intersection → wrapped
        var indexToRuns: [Int: [(runIdx: Int, isH: Bool)]] = [:]
        for (ri, run) in runs.enumerated() where !usedRuns.contains(ri) {
            for idx in run.indices {
                indexToRuns[idx, default: []].append((ri, run.isHorizontal))
            }
        }
        for (idx, refs) in indexToRuns {
            let hasH = refs.contains { $0.isH }
            let hasV = refs.contains { !$0.isH }
            if hasH && hasV {
                specials.append((idx, .wrapped))
                for ref in refs { usedRuns.insert(ref.runIdx) }
            }
        }

        // 3) 4 in a row → striped
        for (ri, run) in runs.enumerated() where !usedRuns.contains(ri) {
            if run.indices.count == 4 {
                let pos = (swapPos != nil && run.indices.contains(swapPos!)) ? swapPos! : run.indices[1]
                specials.append((pos, run.isHorizontal ? .stripedV : .stripedH))
                usedRuns.insert(ri)
            }
        }

        return specials
    }

    // MARK: - Special Activation

    private func activateSpecialsInSet(_ matched: Set<Int>) -> Set<Int> {
        var additional = Set<Int>()
        var toProcess = matched.filter { grid[$0]?.special != .none && grid[$0]?.special != nil }
        var processed = Set<Int>()

        while let idx = toProcess.first {
            toProcess.remove(idx)
            if processed.contains(idx) { continue }
            processed.insert(idx)
            guard let candy = grid[idx] else { continue }

            let affected = cellsAffectedBySpecial(idx, candy.special)
            additional.formUnion(affected)

            for ai in affected where !processed.contains(ai) {
                if let c = grid[ai], c.special != .none {
                    toProcess.insert(ai)
                }
            }
        }

        return additional
    }

    private func cellsAffectedBySpecial(_ idx: Int, _ special: SpecialType) -> Set<Int> {
        let r = row(idx), c = col(idx)
        var affected = Set<Int>()

        switch special {
        case .stripedH:
            for cc in 0..<size { affected.insert(index(r, cc)) }
        case .stripedV:
            for rr in 0..<size { affected.insert(index(rr, c)) }
        case .wrapped:
            for dr in -1...1 {
                for dc in -1...1 {
                    let nr = r + dr, nc = c + dc
                    if nr >= 0 && nr < size && nc >= 0 && nc < size {
                        affected.insert(index(nr, nc))
                    }
                }
            }
        case .colorBomb:
            if let targetType = CandyType.allCases.filter({ t in
                grid.contains { $0?.type == t }
            }).randomElement() {
                for i in grid.indices where grid[i]?.type == targetType {
                    affected.insert(i)
                }
            }
        case .none:
            break
        }

        return affected
    }

    // MARK: - Special + Special Combos

    private func handleSpecialCombo(_ a: Int, _ b: Int, _ cA: Candy, _ cB: Candy) {
        var toRemove = Set<Int>([a, b])

        let pair = [cA.special, cB.special]
        let hasCB = pair.contains(.colorBomb)
        let hasWrap = pair.contains(.wrapped)
        let hasStripe = pair.contains(.stripedH) || pair.contains(.stripedV)

        if pair.allSatisfy({ $0 == .colorBomb }) {
            for i in grid.indices { toRemove.insert(i) }
        } else if hasCB {
            let bombIdx = cA.special == .colorBomb ? a : b
            let otherIdx = bombIdx == a ? b : a
            let targetType = grid[otherIdx]?.type ?? CandyType.random()
            let otherSpecial = grid[otherIdx]?.special ?? .none

            for i in grid.indices where grid[i]?.type == targetType {
                toRemove.insert(i)
                if otherSpecial != .none && otherSpecial != .colorBomb {
                    toRemove.formUnion(cellsAffectedBySpecial(i, otherSpecial))
                }
            }
        } else if hasWrap && hasStripe {
            let r = row(b), c = col(b)
            for dr in -1...1 {
                let nr = r + dr
                if nr >= 0 && nr < size { for cc in 0..<size { toRemove.insert(index(nr, cc)) } }
            }
            for dc in -1...1 {
                let nc = c + dc
                if nc >= 0 && nc < size { for rr in 0..<size { toRemove.insert(index(rr, nc)) } }
            }
        } else if pair.allSatisfy({ $0 == .wrapped }) {
            let r = row(b), c = col(b)
            for dr in -2...2 {
                for dc in -2...2 {
                    let nr = r + dr, nc = c + dc
                    if nr >= 0 && nr < size && nc >= 0 && nc < size {
                        toRemove.insert(index(nr, nc))
                    }
                }
            }
        } else {
            let r = row(b), c = col(b)
            for cc in 0..<size { toRemove.insert(index(r, cc)) }
            for rr in 0..<size { toRemove.insert(index(rr, c)) }
        }

        let chain = activateSpecialsInSet(toRemove)
        toRemove.formUnion(chain)
        score += toRemove.count * 20
        sound.playCombo()
        message = "스페셜 콤보! +\(toRemove.count * 20)점"

        for i in toRemove { grid[i] = nil }
        collapseBoard()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.processMatchesAndCascade()
        }
    }

    private func handleColorBombSwap(_ a: Int, _ b: Int) {
        let bombIdx = grid[a]?.special == .colorBomb ? a : b
        let otherIdx = bombIdx == a ? b : a
        let targetType = grid[otherIdx]?.type ?? CandyType.random()

        var toRemove = Set<Int>([a, b])
        for i in grid.indices where grid[i]?.type == targetType {
            toRemove.insert(i)
        }

        let chain = activateSpecialsInSet(toRemove)
        toRemove.formUnion(chain)
        score += toRemove.count * 15
        sound.playCombo()
        message = "컬러 폭탄! +\(toRemove.count * 15)점"

        for i in toRemove { grid[i] = nil }
        collapseBoard()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.processMatchesAndCascade()
        }
    }

    // MARK: - Board Helpers

    private func collapseBoard() {
        for c in 0..<size {
            var stack: [Candy] = []
            for r in stride(from: size - 1, through: 0, by: -1) {
                if let v = grid[index(r, c)] { stack.append(v) }
            }
            for r in stride(from: size - 1, through: 0, by: -1) {
                grid[index(r, c)] = stack.isEmpty ? Candy(CandyType.random()) : stack.removeFirst()
            }
        }
    }

    private func finishCascade() {
        isBusy = false
        if movesLeft <= 0 {
            endGame()
        } else {
            if findValidMove() == nil {
                shuffleBoard()
                ensureValidMoves()
            }
            let progress = Double(score) / Double(level.targetScore)
            message = progress >= 1.0 ? "목표 달성! 계속 점수를 올려보세요!" : "남은 이동: \(movesLeft)회"
            scheduleHint()
        }
    }
}
