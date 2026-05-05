import SwiftUI

@Observable
class GameModel {
    let size = 8
    var grid: [Cell] = []
    var score = 0
    var timeRemaining = 60
    var selectedCell: Int? = nil
    var isGameOver = false
    var isBusy = false
    var message = ""
    var level: LevelConfig
    var showResult = false
    var earnedStars = 0
    var comboCount = 0
    var hintCells: (Int, Int)? = nil
    var destroyingCells: Set<Int> = []
    var scorePopup: (text: String, position: Int)? = nil
    var lastGained = 0
    var totalObstacles = 0

    let sound = SoundManager()
    private var hintWork: DispatchWorkItem?
    private var timer: Timer?

    init(level: Int = 1) {
        self.level = LevelGenerator.generate(level: level)
        startGame()
    }

    func idx(_ r: Int, _ c: Int) -> Int { r * size + c }
    private func row(_ i: Int) -> Int { i / size }
    private func col(_ i: Int) -> Int { i % size }

    private func isAdj(_ a: Int, _ b: Int) -> Bool {
        abs(row(a) - row(b)) + abs(col(a) - col(b)) == 1
    }

    private func neighbors(_ i: Int) -> [Int] {
        let r = row(i), c = col(i)
        var n: [Int] = []
        if r > 0 { n.append(idx(r-1, c)) }
        if r < size-1 { n.append(idx(r+1, c)) }
        if c > 0 { n.append(idx(r, c-1)) }
        if c < size-1 { n.append(idx(r, c+1)) }
        return n
    }

    // MARK: - Lifecycle

    func startGame() {
        score = 0
        timeRemaining = level.timeLimit
        isGameOver = false
        isBusy = false
        selectedCell = nil
        showResult = false
        earnedStars = 0
        comboCount = 0
        hintCells = nil
        destroyingCells = []
        scorePopup = nil
        lastGained = 0
        message = level.objectiveText
        seedGrid()
        totalObstacles = grid.filter { $0.isClearable }.count
        ensureValidMoves()
        startTimer()
        scheduleHint()
    }

    func loadLevel(_ num: Int) {
        stopTimer()
        level = LevelGenerator.generate(level: num)
        startGame()
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, !self.isGameOver else { return }
            self.timeRemaining -= 1
            if self.timeRemaining <= 0 {
                self.timeRemaining = 0
                self.endGame(won: false)
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Grid Setup

    private func seedGrid() {
        grid = Array(repeating: Cell(), count: size * size)

        for (pos, setup) in level.cellSetups {
            guard pos >= 0 && pos < grid.count else { continue }
            grid[pos].floor = setup.floor
            grid[pos].wrapper = setup.wrapper
            grid[pos].blocker = setup.blocker
            grid[pos].isStone = setup.isStone
            grid[pos].bombTimer = setup.bombTimer
        }

        for i in 0..<grid.count {
            if grid[i].isBlocked { continue }
            let r = row(i), c = col(i)
            var type = CandyType.random()
            var att = 0
            while att < 30 {
                let leftOK = c < 2
                    || grid[idx(r, c-1)].candy?.type != type
                    || grid[idx(r, c-2)].candy?.type != type
                let upOK = r < 2
                    || grid[idx(r-1, c)].candy?.type != type
                    || grid[idx(r-2, c)].candy?.type != type
                if leftOK && upOK { break }
                type = CandyType.random()
                att += 1
            }
            grid[i].candy = Candy(type: type)
        }
    }

    // MARK: - End Game

    private func endGame(won: Bool) {
        isGameOver = true
        stopTimer()
        hintWork?.cancel()
        hintCells = nil

        if won {
            if timeRemaining >= level.star3Time { earnedStars = 3 }
            else if timeRemaining >= level.star2Time { earnedStars = 2 }
            else { earnedStars = 1 }
            message = "레벨 클리어! ⭐×\(earnedStars)"
            sound.playWin()
        } else {
            earnedStars = 0
            message = "시간 초과!"
            sound.playFail()
        }
        showResult = true
    }

    private func checkWin() {
        if level.hasObstacles {
            if !grid.contains(where: { $0.isClearable }) {
                endGame(won: true)
            }
        } else {
            if score >= level.targetScore {
                endGame(won: true)
            }
        }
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
                let i = idx(r, c)
                guard grid[i].hasCandy, !grid[i].isLocked else { continue }
                if grid[i].candy?.special == .colorBomb {
                    for n in neighbors(i) where grid[n].hasCandy {
                        return (i, n)
                    }
                }
            }
        }
        for r in 0..<size {
            for c in 0..<size {
                let i = idx(r, c)
                guard grid[i].hasCandy, !grid[i].isLocked else { continue }
                // Try right
                if c < size-1 {
                    let j = idx(r, c+1)
                    if grid[j].hasCandy && !grid[j].isLocked {
                        let tmpA = grid[i].candy, tmpB = grid[j].candy
                        grid[i].candy = tmpB; grid[j].candy = tmpA
                        let has = !findRawRuns().isEmpty
                        grid[i].candy = tmpA; grid[j].candy = tmpB
                        if has { return (i, j) }
                    }
                }
                // Try down
                if r < size-1 {
                    let j = idx(r+1, c)
                    if grid[j].hasCandy && !grid[j].isLocked {
                        let tmpA = grid[i].candy, tmpB = grid[j].candy
                        grid[i].candy = tmpB; grid[j].candy = tmpA
                        let has = !findRawRuns().isEmpty
                        grid[i].candy = tmpA; grid[j].candy = tmpB
                        if has { return (i, j) }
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
        var indices: [Int] = []
        var candies: [Candy] = []
        for i in grid.indices {
            if let c = grid[i].candy, c.special == .none, !grid[i].isLocked {
                indices.append(i)
                candies.append(c)
            }
        }
        candies.shuffle()
        for (n, i) in indices.enumerated() { grid[i].candy = candies[n] }
        message = "보드가 섞였습니다!"
    }

    // MARK: - Input

    func swapCells(_ a: Int, _ b: Int) {
        guard !isGameOver, !isBusy else { return }
        guard grid.indices.contains(a), grid.indices.contains(b) else { return }
        guard grid[a].hasCandy, grid[b].hasCandy else { return }
        guard !grid[a].isLocked, !grid[b].isLocked else {
            message = "잠긴 블록은 움직일 수 없어요!"
            return
        }
        guard isAdj(a, b) else { return }
        selectedCell = nil
        trySwap(a, b)
    }

    func cellTapped(_ i: Int) {
        guard !isGameOver, !isBusy, grid.indices.contains(i), grid[i].hasCandy else { return }
        hintCells = nil
        if let sel = selectedCell {
            if sel == i { selectedCell = nil; scheduleHint(); return }
            if isAdj(sel, i) && !grid[sel].isLocked && !grid[i].isLocked {
                trySwap(sel, i)
            } else {
                selectedCell = i; scheduleHint()
            }
        } else {
            selectedCell = i; scheduleHint()
        }
    }

    // MARK: - Swap

    private func trySwap(_ a: Int, _ b: Int) {
        isBusy = true
        comboCount = 0
        hintWork?.cancel()
        hintCells = nil

        guard let cA = grid[a].candy, let cB = grid[b].candy else {
            isBusy = false; return
        }

        if cA.special != .none && cB.special != .none {
            selectedCell = nil
            handleSpecialCombo(a, b, cA, cB)
            return
        }

        if cA.special == .colorBomb || cB.special == .colorBomb {
            selectedCell = nil
            handleColorBombSwap(a, b)
            return
        }

        let tmpA = grid[a].candy, tmpB = grid[b].candy
        grid[a].candy = tmpB; grid[b].candy = tmpA
        let runs = findRawRuns()
        if runs.isEmpty {
            grid[a].candy = tmpA; grid[b].candy = tmpB
            selectedCell = nil; isBusy = false
            message = "매치가 안 돼요!"
            scheduleHint()
            return
        }

        selectedCell = nil
        sound.playMatch()
        processMatchesAndCascade(swapPos: b)
    }

    // MARK: - Match Finding

    private func findRawRuns() -> [MatchRun] {
        var runs: [MatchRun] = []
        for r in 0..<size {
            var start = 0
            for c in 1...size {
                let cur = c < size ? grid[idx(r, c)].candy?.type : nil
                let prev = grid[idx(r, c-1)].candy?.type
                if cur != nil && cur == prev { continue }
                if prev != nil && (c - start) >= 3 {
                    runs.append(MatchRun(indices: (start..<c).map { idx(r, $0) }, isHorizontal: true))
                }
                start = c
            }
        }
        for c in 0..<size {
            var start = 0
            for r in 1...size {
                let cur = r < size ? grid[idx(r, c)].candy?.type : nil
                let prev = grid[idx(r-1, c)].candy?.type
                if cur != nil && cur == prev { continue }
                if prev != nil && (r - start) >= 3 {
                    runs.append(MatchRun(indices: (start..<r).map { idx($0, c) }, isHorizontal: false))
                }
                start = r
            }
        }
        return runs
    }

    // MARK: - Process Matches + Cascade

    private func processMatchesAndCascade(swapPos: Int? = nil) {
        let runs = findRawRuns()
        if runs.isEmpty {
            destroyingCells = []
            scorePopup = nil
            finishCascade()
            return
        }

        var matched = Set<Int>()
        for run in runs { matched.formUnion(run.indices) }

        let newSpecials = determineSpecials(runs: runs, swapPos: swapPos)
        let chainRemoved = activateSpecialsInSet(matched)
        matched.formUnion(chainRemoved)

        comboCount += 1
        let mult = min(comboCount, 5)
        let gained = matched.count * 10 * mult
        score += gained
        lastGained = gained

        if comboCount > 1 {
            message = "x\(comboCount) 콤보! +\(gained)점"
            sound.playCombo()
        } else {
            message = "+\(gained)점"
        }

        // Damage obstacles from this match
        damageObstacles(matched: matched)

        destroyingCells = matched
        let popPos = matched.sorted()[matched.count / 2]
        scorePopup = (text: "+\(gained)", position: popPos)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self else { return }
            self.destroyingCells = []
            self.scorePopup = nil

            var savedTypes: [Int: CandyType] = [:]
            for (pos, _) in newSpecials {
                savedTypes[pos] = self.grid[pos].candy?.type
            }
            let specialPositions = Set(newSpecials.map { $0.0 })
            for i in matched where !specialPositions.contains(i) {
                self.grid[i].candy = nil
            }
            for (pos, sp) in newSpecials {
                let t = savedTypes[pos] ?? CandyType.random()
                self.grid[pos].candy = Candy(type: t, special: sp)
            }

            self.collapseBoard()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.processMatchesAndCascade()
            }
        }
    }

    // MARK: - Obstacle Damage

    private func damageObstacles(matched: Set<Int>) {
        // Floors on matched cells
        for i in matched {
            switch grid[i].floor {
            case .grass(let hp):
                grid[i].floor = hp <= 1 ? .none : .grass(hp: hp - 1)
            case .jelly(let hp):
                grid[i].floor = hp <= 1 ? .none : .jelly(hp: hp - 1)
            case .none: break
            }
            if grid[i].bombTimer > 0 { grid[i].bombTimer = 0 }
        }

        // Adjacent damage
        var adjacents = Set<Int>()
        for i in matched {
            for n in neighbors(i) where !matched.contains(n) {
                adjacents.insert(n)
            }
        }

        for i in adjacents {
            switch grid[i].wrapper {
            case .ice(let hp):
                grid[i].wrapper = hp <= 1 ? .none : .ice(hp: hp - 1)
            case .chain:
                grid[i].wrapper = .none
            case .cage(let hp):
                grid[i].wrapper = hp <= 1 ? .none : .cage(hp: hp - 1)
            case .vine:
                grid[i].wrapper = .none
            case .curtain:
                grid[i].wrapper = .none
            case .bubble:
                grid[i].wrapper = .none
            case .shield: break
            case .none: break
            }
            switch grid[i].blocker {
            case .box(let hp):
                grid[i].blocker = hp <= 1 ? .none : .box(hp: hp - 1)
            case .honey:
                grid[i].blocker = .none
            case .lava:
                grid[i].blocker = .none
            case .none: break
            }
        }
    }

    // MARK: - Special Determination

    private func determineSpecials(runs: [MatchRun], swapPos: Int?) -> [(Int, SpecialType)] {
        var specials: [(Int, SpecialType)] = []
        var used = Set<Int>()

        for (ri, run) in runs.enumerated() {
            if run.indices.count >= 5 {
                let pos = (swapPos != nil && run.indices.contains(swapPos!)) ? swapPos! : run.indices[run.indices.count / 2]
                specials.append((pos, .colorBomb))
                used.insert(ri)
            }
        }

        var idxToRuns: [Int: [(ri: Int, isH: Bool)]] = [:]
        for (ri, run) in runs.enumerated() where !used.contains(ri) {
            for i in run.indices { idxToRuns[i, default: []].append((ri, run.isHorizontal)) }
        }
        for (i, refs) in idxToRuns {
            let hasH = refs.contains { $0.isH }
            let hasV = refs.contains { !$0.isH }
            if hasH && hasV {
                specials.append((i, .wrapped))
                for ref in refs { used.insert(ref.ri) }
            }
        }

        for (ri, run) in runs.enumerated() where !used.contains(ri) {
            if run.indices.count == 4 {
                let pos = (swapPos != nil && run.indices.contains(swapPos!)) ? swapPos! : run.indices[1]
                specials.append((pos, run.isHorizontal ? .stripedV : .stripedH))
                used.insert(ri)
            }
        }
        return specials
    }

    // MARK: - Special Activation

    private func activateSpecialsInSet(_ matched: Set<Int>) -> Set<Int> {
        var additional = Set<Int>()
        var toProcess = matched.filter { grid[$0].candy?.special != SpecialType.none }
        var processed = Set<Int>()

        while let i = toProcess.first {
            toProcess.remove(i)
            if processed.contains(i) { continue }
            processed.insert(i)
            guard let candy = grid[i].candy else { continue }

            let affected = cellsAffectedBySpecial(i, candy.special)
            for ai in affected {
                if grid[ai].wrapper == .shield {
                    grid[ai].wrapper = .none
                    continue
                }
                additional.insert(ai)
            }

            for ai in affected where !processed.contains(ai) {
                if let c = grid[ai].candy, c.special != .none { toProcess.insert(ai) }
            }
        }
        return additional
    }

    private func cellsAffectedBySpecial(_ i: Int, _ sp: SpecialType) -> Set<Int> {
        let r = row(i), c = col(i)
        var affected = Set<Int>()
        switch sp {
        case .stripedH:
            for cc in 0..<size { affected.insert(idx(r, cc)) }
        case .stripedV:
            for rr in 0..<size { affected.insert(idx(rr, c)) }
        case .wrapped:
            for dr in -1...1 {
                for dc in -1...1 {
                    let nr = r + dr, nc = c + dc
                    if nr >= 0 && nr < size && nc >= 0 && nc < size { affected.insert(idx(nr, nc)) }
                }
            }
        case .colorBomb:
            if let targetType = CandyType.allCases.filter({ t in
                grid.contains { $0.candy?.type == t }
            }).randomElement() {
                for j in grid.indices where grid[j].candy?.type == targetType { affected.insert(j) }
            }
        case .none: break
        }
        return affected
    }

    // MARK: - Special Combos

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
            let targetType = grid[otherIdx].candy?.type ?? CandyType.random()
            for i in grid.indices where grid[i].candy?.type == targetType { toRemove.insert(i) }
        } else if hasWrap && hasStripe {
            let r = row(b), c = col(b)
            for dr in -1...1 { let nr = r + dr; if nr >= 0 && nr < size { for cc in 0..<size { toRemove.insert(idx(nr, cc)) } } }
            for dc in -1...1 { let nc = c + dc; if nc >= 0 && nc < size { for rr in 0..<size { toRemove.insert(idx(rr, nc)) } } }
        } else if pair.allSatisfy({ $0 == .wrapped }) {
            let r = row(b), c = col(b)
            for dr in -2...2 { for dc in -2...2 {
                let nr = r + dr, nc = c + dc
                if nr >= 0 && nr < size && nc >= 0 && nc < size { toRemove.insert(idx(nr, nc)) }
            }}
        } else {
            let r = row(b), c = col(b)
            for cc in 0..<size { toRemove.insert(idx(r, cc)) }
            for rr in 0..<size { toRemove.insert(idx(rr, c)) }
        }

        let chain = activateSpecialsInSet(toRemove)
        toRemove.formUnion(chain)
        let gained = toRemove.count * 20
        score += gained; lastGained = gained
        sound.playCombo()
        message = "스페셜 콤보! +\(gained)점"

        damageObstacles(matched: toRemove)
        destroyingCells = toRemove
        scorePopup = (text: "+\(gained)", position: b)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self else { return }
            self.destroyingCells = []; self.scorePopup = nil
            for i in toRemove where !self.grid[i].isBlocked { self.grid[i].candy = nil }
            self.collapseBoard()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.processMatchesAndCascade()
            }
        }
    }

    private func handleColorBombSwap(_ a: Int, _ b: Int) {
        let bombIdx = grid[a].candy?.special == .colorBomb ? a : b
        let otherIdx = bombIdx == a ? b : a
        let targetType = grid[otherIdx].candy?.type ?? CandyType.random()
        var toRemove = Set<Int>([a, b])
        for i in grid.indices where grid[i].candy?.type == targetType { toRemove.insert(i) }
        let chain = activateSpecialsInSet(toRemove)
        toRemove.formUnion(chain)
        let gained = toRemove.count * 15
        score += gained; lastGained = gained
        sound.playCombo()
        message = "컬러 폭탄! +\(gained)점"

        damageObstacles(matched: toRemove)
        destroyingCells = toRemove
        scorePopup = (text: "+\(gained)", position: b)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self else { return }
            self.destroyingCells = []; self.scorePopup = nil
            for i in toRemove where !self.grid[i].isBlocked { self.grid[i].candy = nil }
            self.collapseBoard()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.processMatchesAndCascade()
            }
        }
    }

    // MARK: - Collapse

    private func collapseBoard() {
        for c in 0..<size {
            var segments: [[Int]] = []
            var current: [Int] = []
            for r in 0..<size {
                let i = idx(r, c)
                if grid[i].isStone || grid[i].blocker != .none {
                    if !current.isEmpty { segments.append(current); current = [] }
                } else {
                    current.append(r)
                }
            }
            if !current.isEmpty { segments.append(current) }

            for segment in segments {
                var candies: [Candy] = []
                var lockedRows = Set<Int>()

                for r in segment {
                    let i = idx(r, c)
                    if grid[i].isLocked && grid[i].candy != nil {
                        lockedRows.insert(r)
                    } else if let candy = grid[i].candy {
                        candies.append(candy)
                        grid[i].candy = nil
                    }
                }

                var ci = 0
                for r in segment.reversed() {
                    let i = idx(r, c)
                    if lockedRows.contains(r) { continue }
                    if grid[i].candy != nil { continue }
                    if ci < candies.count {
                        grid[i].candy = candies[ci]; ci += 1
                    } else {
                        grid[i].candy = Candy(type: CandyType.random())
                    }
                }
            }
        }
    }

    // MARK: - Finish Cascade

    private func finishCascade() {
        isBusy = false
        checkWin()
        if isGameOver { return }
        if findValidMove() == nil {
            shuffleBoard()
            ensureValidMoves()
        }
        let remaining = grid.filter { $0.isClearable }.count
        if level.hasObstacles && remaining > 0 {
            message = "장애물 \(totalObstacles - remaining)/\(totalObstacles) 제거"
        }
        scheduleHint()
    }
}
