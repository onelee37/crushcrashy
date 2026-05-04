//
//  ContentView.swift
//  crushcrashy
//
//  Created by One Jea Lee on 5/4/26.
//

import SwiftUI

struct ContentView: View {
    @State private var game = GameModel()

    private let tileSpacing: CGFloat = 4

    var body: some View {
        GeometryReader { geo in
            let boardSize = min(geo.size.width - 32, geo.size.height * 0.48)

            ZStack {
                backgroundView

                VStack(spacing: 10) {
                    Spacer(minLength: 4)
                    titleSection
                    statsBar
                    progressBar
                    gameBoard(size: boardSize)
                    messageBar
                    Spacer(minLength: 4)
                }
                .padding(.horizontal, 16)

                if game.showResult {
                    resultOverlay
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Background

    private var backgroundView: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.04, blue: 0.18),
                    Color(red: 0.15, green: 0.06, blue: 0.30),
                    Color(red: 0.08, green: 0.04, blue: 0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color.purple.opacity(0.08))
                .frame(width: 500, height: 500)
                .offset(x: -100, y: -200)
                .blur(radius: 80)

            Circle()
                .fill(Color.blue.opacity(0.06))
                .frame(width: 400, height: 400)
                .offset(x: 120, y: 300)
                .blur(radius: 60)
        }
    }

    // MARK: - Title

    private var titleSection: some View {
        VStack(spacing: 2) {
            Text("CRUSH")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1, green: 0.85, blue: 0.4), Color(red: 1, green: 0.6, blue: 0.2)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .shadow(color: .orange.opacity(0.5), radius: 8, y: 2)
            Text("CRASHY")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .tracking(6)
        }
    }

    // MARK: - Stats

    private var statsBar: some View {
        HStack(spacing: 0) {
            statItem(icon: "flame.fill", iconColor: .orange, label: "점수", value: "\(game.score)")
            Spacer()
            levelBadge
            Spacer()
            statItem(icon: "arrow.up.arrow.down", iconColor: .cyan, label: "이동", value: "\(game.movesLeft)")
        }
    }

    private func statItem(icon: String, iconColor: Color, label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(iconColor)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial).environment(\.colorScheme, .dark))
    }

    private var levelBadge: some View {
        VStack(spacing: 2) {
            Text("LEVEL")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(0.5))
                .tracking(2)
            Text("\(game.level.level)")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(Capsule().fill(.ultraThinMaterial).environment(\.colorScheme, .dark))
        .overlay(Capsule().stroke(LinearGradient(colors: [.yellow.opacity(0.4), .orange.opacity(0.2)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
    }

    // MARK: - Progress

    private var progressBar: some View {
        let progress = min(Double(game.score) / Double(game.level.targetScore), 1.0)

        return VStack(spacing: 4) {
            HStack {
                Text("목표: \(game.level.targetScore)점")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                HStack(spacing: 3) {
                    starIcon(filled: game.score >= game.level.targetScore)
                    starIcon(filled: game.score >= game.level.star2Score)
                    starIcon(filled: game.score >= game.level.star3Score)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(
                            colors: progress >= 1.0 ? [.yellow, .orange] : [Color(red: 0.4, green: 0.3, blue: 1.0), Color(red: 0.6, green: 0.2, blue: 0.9)],
                            startPoint: .leading, endPoint: .trailing
                        ))
                        .frame(width: geo.size.width * progress)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 10)
        }
    }

    private func starIcon(filled: Bool) -> some View {
        Image(systemName: filled ? "star.fill" : "star")
            .font(.system(size: 12))
            .foregroundStyle(filled ? .yellow : .white.opacity(0.3))
    }

    // MARK: - Board

    private func gameBoard(size: CGFloat) -> some View {
        let tileSize = (size - 16 - tileSpacing * CGFloat(game.size - 1)) / CGFloat(game.size)

        return VStack(spacing: tileSpacing) {
            ForEach(0..<game.size, id: \.self) { row in
                HStack(spacing: tileSpacing) {
                    ForEach(0..<game.size, id: \.self) { col in
                        let cellIndex = game.index(row, col)
                        let isSelected = game.selectedCell == cellIndex
                        let isHinted = game.hintCells?.0 == cellIndex || game.hintCells?.1 == cellIndex
                        let candy = game.grid.indices.contains(cellIndex) ? game.grid[cellIndex] : nil

                        GemTile(candy: candy, isSelected: isSelected, isHinted: isHinted)
                            .frame(width: tileSize, height: tileSize)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.spring(duration: 0.2)) {
                                    game.cellTapped(cellIndex)
                                }
                            }
                    }
                }
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(
                    colors: [Color(red: 0.28, green: 0.18, blue: 0.08), Color(red: 0.45, green: 0.30, blue: 0.12), Color(red: 0.28, green: 0.18, blue: 0.08)],
                    startPoint: .top, endPoint: .bottom
                ))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(LinearGradient(
                    colors: [Color(red: 0.75, green: 0.60, blue: 0.25), Color(red: 0.55, green: 0.40, blue: 0.15), Color(red: 0.75, green: 0.60, blue: 0.25)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ), lineWidth: 3)
        )
        .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
    }

    // MARK: - Message

    private var messageBar: some View {
        Text(game.message)
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.8))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Capsule().fill(.ultraThinMaterial).environment(\.colorScheme, .dark))
    }

    // MARK: - Result

    private var resultOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea().onTapGesture {}

            VStack(spacing: 16) {
                if game.earnedStars > 0 {
                    Text("레벨 클리어!")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))

                    HStack(spacing: 8) {
                        ForEach(1...3, id: \.self) { i in
                            Image(systemName: i <= game.earnedStars ? "star.fill" : "star")
                                .font(.system(size: 36))
                                .foregroundStyle(i <= game.earnedStars ? .yellow : .white.opacity(0.3))
                                .shadow(color: i <= game.earnedStars ? .yellow.opacity(0.5) : .clear, radius: 8)
                        }
                    }
                } else {
                    Text("아쉬워요!")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }

                Text("점수: \(game.score)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))

                VStack(spacing: 10) {
                    if game.earnedStars > 0 {
                        Button { withAnimation { game.nextLevel() } } label: {
                            Text("다음 레벨")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing))
                                .foregroundStyle(.black)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button { withAnimation { game.startGame() } } label: {
                        Text("다시 하기")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.ultraThinMaterial)
                            .environment(\.colorScheme, .dark)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
            }
            .padding(30)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(red: 0.12, green: 0.08, blue: 0.22))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.1), lineWidth: 1))
            )
            .padding(.horizontal, 40)
        }
    }
}

// MARK: - Gem Tile

struct GemTile: View {
    let candy: Candy?
    let isSelected: Bool
    let isHinted: Bool

    var body: some View {
        ZStack {
            if let candy {
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        candy.special == .colorBomb
                            ? LinearGradient(colors: [.red, .orange, .yellow, .green, .blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [candy.type.colors.0, candy.type.colors.1], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .shadow(color: candy.type.colors.1.opacity(0.5), radius: isSelected ? 6 : 2, y: 2)

                RoundedRectangle(cornerRadius: 8)
                    .fill(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center))

                specialOverlay(candy)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    isSelected ? Color.white : (isHinted ? Color.yellow.opacity(0.8) : Color.clear),
                    lineWidth: isSelected ? 2.5 : (isHinted ? 2 : 0)
                )
        )
        .scaleEffect(isSelected ? 0.85 : 1.0)
    }

    @ViewBuilder
    private func specialOverlay(_ candy: Candy) -> some View {
        switch candy.special {
        case .stripedH:
            VStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule().fill(.white.opacity(0.5)).frame(height: 2)
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
        case .stripedV:
            HStack(spacing: 3) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule().fill(.white.opacity(0.5)).frame(width: 2)
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
        case .wrapped:
            RoundedRectangle(cornerRadius: 6)
                .stroke(.white.opacity(0.7), lineWidth: 2)
                .padding(3)
            Image(systemName: candy.type.symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
        case .colorBomb:
            Image(systemName: "sparkle")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .white.opacity(0.6), radius: 4)
        case .none:
            Image(systemName: candy.type.symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
        }
    }
}

#Preview {
    ContentView()
        .previewDevice("iPhone 16 Pro")
}
