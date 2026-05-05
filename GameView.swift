import SwiftUI

struct GameView: View {
    var game: GameModel
    var onExit: () -> Void
    var onComplete: (Int) -> Void

    var body: some View {
        GeometryReader { geo in
            let boardSize = min(geo.size.width - 16, geo.size.height * 0.65)
            let cellSize = boardSize / 8

            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.08, green: 0.12, blue: 0.35), Color(red: 0.15, green: 0.08, blue: 0.4)],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 8) {
                    topBar
                    timerBar
                    objectiveText

                    boardView(cellSize: cellSize)
                        .frame(width: boardSize, height: boardSize)

                    messageText
                    Spacer()
                }
                .padding(.top, 8)

                if game.showResult {
                    resultOverlay
                }
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button(action: onExit) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("나가기")
                }
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.white.opacity(0.15), in: Capsule())
            }

            Spacer()

            Text("레벨 \(game.level.level)")
                .font(.headline.bold())
                .foregroundStyle(.white)

            Spacer()

            Text("\(game.score)점")
                .font(.subheadline.bold())
                .foregroundStyle(.yellow)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.white.opacity(0.15), in: Capsule())
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Timer

    private var timerBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "clock.fill")
                .foregroundStyle(game.timeRemaining <= 10 ? .red : .white)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule()
                        .fill(timerColor)
                        .frame(width: geo.size.width * CGFloat(game.timeRemaining) / CGFloat(max(1, game.level.timeLimit)))
                }
            }
            .frame(height: 10)

            Text("\(game.timeRemaining)초")
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(game.timeRemaining <= 10 ? .red : .white)
                .frame(width: 40, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    private var timerColor: LinearGradient {
        let ratio = Double(game.timeRemaining) / Double(max(1, game.level.timeLimit))
        if ratio > 0.5 { return LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing) }
        if ratio > 0.2 { return LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing) }
        return LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing)
    }

    // MARK: - Objective

    private var objectiveText: some View {
        Group {
            if game.level.hasObstacles {
                let remaining = game.grid.filter { $0.isClearable }.count
                Text("장애물: \(remaining)개 남음")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            } else {
                Text("목표: \(game.level.targetScore)점")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            }
        }
    }

    // MARK: - Board

    private func boardView(cellSize: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<8, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { c in
                        let i = r * 8 + c
                        cellView(index: i, size: cellSize)
                            .gesture(dragGesture(index: i, cellSize: cellSize))
                            .onTapGesture { game.cellTapped(i) }
                    }
                }
            }
        }
        .background(Color.black.opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func dragGesture(index: Int, cellSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: cellSize * 0.3)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                let r = index / 8, c = index % 8
                var target = index
                if abs(dx) > abs(dy) {
                    target = dx > 0 ? (c < 7 ? index + 1 : index) : (c > 0 ? index - 1 : index)
                } else {
                    target = dy > 0 ? (r < 7 ? index + 8 : index) : (r > 0 ? index - 8 : index)
                }
                if target != index { game.swapCells(index, target) }
            }
    }

    // MARK: - Cell View

    private func cellView(index: Int, size: CGFloat) -> some View {
        let cell = game.grid.indices.contains(index) ? game.grid[index] : Cell()
        let isSelected = game.selectedCell == index
        let isHint = game.hintCells?.0 == index || game.hintCells?.1 == index
        let isDestroying = game.destroyingCells.contains(index)

        return ZStack {
            // Background
            Rectangle()
                .fill((index / 8 + index % 8).isMultiple(of: 2)
                    ? Color.white.opacity(0.08)
                    : Color.white.opacity(0.04))

            // Floor
            floorView(cell.floor, size: size)

            // Stone
            if cell.isStone {
                stoneView(size: size)
            }

            // Blocker
            blockerView(cell.blocker, size: size)

            // Candy
            if let candy = cell.candy, !cell.isBlocked {
                candyView(candy, size: size, isCurtained: cell.wrapper == .curtain)
            }

            // Wrapper overlay
            wrapperView(cell.wrapper, size: size)

            // Bomb timer
            if cell.bombTimer > 0 {
                Text("\(cell.bombTimer)")
                    .font(.system(size: size * 0.3, weight: .black))
                    .foregroundStyle(.red)
                    .offset(x: size * 0.25, y: -size * 0.25)
            }

            // Selection
            if isSelected {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(.white, lineWidth: 2.5)
                    .padding(2)
            }

            // Hint
            if isHint {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(.yellow.opacity(0.7), lineWidth: 2)
                    .padding(2)
            }

            // Score popup
            if let popup = game.scorePopup, popup.position == index {
                Text(popup.text)
                    .font(.caption.bold())
                    .foregroundStyle(.yellow)
                    .shadow(radius: 2)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(isDestroying ? 0.1 : 1.0)
        .opacity(isDestroying ? 0.3 : 1.0)
        .animation(.easeOut(duration: 0.25), value: isDestroying)
    }

    // MARK: - Floor Rendering

    private func floorView(_ floor: FloorType, size: CGFloat) -> some View {
        Group {
            switch floor {
            case .grass(let hp):
                Rectangle()
                    .fill(.green.opacity(hp == 2 ? 0.4 : 0.25))
                    .overlay {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: size * 0.2))
                            .foregroundStyle(.green.opacity(0.4))
                    }
            case .jelly(let hp):
                Rectangle()
                    .fill(.purple.opacity(hp == 2 ? 0.4 : 0.25))
                    .overlay {
                        Image(systemName: "drop.fill")
                            .font(.system(size: size * 0.2))
                            .foregroundStyle(.purple.opacity(0.4))
                    }
            case .none:
                EmptyView()
            }
        }
    }

    // MARK: - Stone

    private func stoneView(size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [.gray, Color(white: 0.4)], startPoint: .top, endPoint: .bottom))
                .padding(2)
            Image(systemName: "mountain.2.fill")
                .font(.system(size: size * 0.35))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: - Blocker

    private func blockerView(_ blocker: BlockerType, size: CGFloat) -> some View {
        Group {
            switch blocker {
            case .box(let hp):
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LinearGradient(
                            colors: hp >= 3 ? [.brown, Color(red: 0.4, green: 0.2, blue: 0.1)]
                                : hp == 2 ? [Color(red: 0.8, green: 0.6, blue: 0.3), .brown]
                                : [Color(red: 0.9, green: 0.75, blue: 0.5), Color(red: 0.7, green: 0.55, blue: 0.3)],
                            startPoint: .top, endPoint: .bottom))
                        .padding(2)
                    VStack(spacing: 0) {
                        Image(systemName: "shippingbox.fill")
                            .font(.system(size: size * 0.3))
                        if hp > 1 {
                            Text("×\(hp)")
                                .font(.system(size: size * 0.18, weight: .bold))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.8))
                }
            case .honey:
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))
                        .padding(2)
                    Image(systemName: "drop.halffull")
                        .font(.system(size: size * 0.35))
                        .foregroundStyle(.white.opacity(0.7))
                }
            case .lava:
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(LinearGradient(colors: [.red, Color(red: 0.6, green: 0.1, blue: 0.0)], startPoint: .top, endPoint: .bottom))
                        .padding(2)
                    Image(systemName: "flame.fill")
                        .font(.system(size: size * 0.35))
                        .foregroundStyle(.orange)
                }
            case .none:
                EmptyView()
            }
        }
    }

    // MARK: - Candy

    private func candyView(_ candy: Candy, size: CGFloat, isCurtained: Bool) -> some View {
        ZStack {
            if isCurtained {
                Circle()
                    .fill(.gray)
                    .frame(width: size * 0.7, height: size * 0.7)
                Image(systemName: "questionmark")
                    .font(.system(size: size * 0.3, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .fill(LinearGradient(colors: [candy.type.colors.0, candy.type.colors.1],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: size * 0.7, height: size * 0.7)
                    .shadow(color: candy.type.colors.0.opacity(0.4), radius: 3)

                Image(systemName: candy.type.symbol)
                    .font(.system(size: size * 0.28))
                    .foregroundStyle(.white)

                specialOverlay(candy.special, size: size)
            }
        }
    }

    private func specialOverlay(_ sp: SpecialType, size: CGFloat) -> some View {
        Group {
            switch sp {
            case .stripedH:
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle().fill(.white.opacity(0.6)).frame(width: size * 0.12, height: 2)
                    }
                }
            case .stripedV:
                VStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle().fill(.white.opacity(0.6)).frame(width: 2, height: size * 0.12)
                    }
                }
            case .wrapped:
                Circle()
                    .stroke(.white.opacity(0.7), lineWidth: 2)
                    .frame(width: size * 0.55, height: size * 0.55)
            case .colorBomb:
                Image(systemName: "sparkles")
                    .font(.system(size: size * 0.2))
                    .foregroundStyle(.white)
                    .offset(x: size * 0.15, y: -size * 0.15)
            case .none:
                EmptyView()
            }
        }
    }

    // MARK: - Wrapper

    private func wrapperView(_ wrapper: WrapperType, size: CGFloat) -> some View {
        Group {
            switch wrapper {
            case .ice(let hp):
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.cyan.opacity(hp >= 2 ? 0.8 : 0.5), lineWidth: hp >= 2 ? 3 : 2)
                    .padding(3)
                    .background(Color.cyan.opacity(hp >= 2 ? 0.2 : 0.1).clipShape(RoundedRectangle(cornerRadius: 6)).padding(3))
            case .chain:
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(.gray, lineWidth: 2)
                        .padding(2)
                    Image(systemName: "link")
                        .font(.system(size: size * 0.22))
                        .foregroundStyle(.gray)
                        .offset(x: size * 0.2, y: size * 0.2)
                }
            case .cage(let hp):
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color(white: 0.4), lineWidth: hp >= 2 ? 3 : 2)
                        .padding(2)
                    VStack(spacing: size * 0.12) {
                        ForEach(0..<3, id: \.self) { _ in
                            Rectangle().fill(Color(white: 0.4)).frame(height: 1.5)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            case .vine:
                ZStack {
                    Image(systemName: "leaf.arrow.circlepath")
                        .font(.system(size: size * 0.22))
                        .foregroundStyle(.green.opacity(0.7))
                        .offset(x: -size * 0.2, y: -size * 0.2)
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(.green.opacity(0.5), lineWidth: 2)
                        .padding(2)
                }
            case .bubble:
                Circle()
                    .stroke(.white.opacity(0.6), lineWidth: 1.5)
                    .frame(width: size * 0.8, height: size * 0.8)
                    .overlay {
                        Circle()
                            .fill(.white.opacity(0.1))
                            .frame(width: size * 0.3)
                            .offset(x: -size * 0.12, y: -size * 0.12)
                    }
            case .curtain:
                EmptyView()
            case .shield:
                Image(systemName: "shield.fill")
                    .font(.system(size: size * 0.2))
                    .foregroundStyle(.yellow.opacity(0.7))
                    .offset(x: size * 0.2, y: -size * 0.2)
            case .none:
                EmptyView()
            }
        }
    }

    // MARK: - Message

    private var messageText: some View {
        Text(game.message)
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(height: 30)
    }

    // MARK: - Result Overlay

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()

            VStack(spacing: 20) {
                if game.earnedStars > 0 {
                    Text("레벨 \(game.level.level) 클리어!")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)

                    HStack(spacing: 12) {
                        ForEach(0..<3) { i in
                            Image(systemName: i < game.earnedStars ? "star.fill" : "star")
                                .font(.system(size: 40))
                                .foregroundStyle(i < game.earnedStars ? .yellow : .white.opacity(0.3))
                        }
                    }

                    Text("\(game.score)점")
                        .font(.title2.bold())
                        .foregroundStyle(.yellow)
                } else {
                    Text("시간 초과!")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.red)
                    Text("레벨 \(game.level.level)")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.7))
                }

                VStack(spacing: 12) {
                    if game.earnedStars > 0 {
                        Button {
                            onComplete(game.earnedStars)
                        } label: {
                            HStack {
                                Image(systemName: "play.fill")
                                Text("다음 레벨")
                            }
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 200)
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing),
                                        in: RoundedRectangle(cornerRadius: 16))
                        }
                    }

                    Button {
                        game.startGame()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("다시 하기")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 200)
                        .padding(.vertical, 14)
                        .background(LinearGradient(colors: [.orange, .red], startPoint: .leading, endPoint: .trailing),
                                    in: RoundedRectangle(cornerRadius: 16))
                    }

                    Button {
                        onExit()
                    } label: {
                        Text("레벨 선택")
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 200)
                            .padding(.vertical, 14)
                            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }
}
