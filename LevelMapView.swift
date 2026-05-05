import SwiftUI

struct LevelMapView: View {
    var appState: AppState
    @State private var section = 0

    private let sectionsCount = 20
    private let levelsPerSection = 50

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.1, green: 0.08, blue: 0.35), Color(red: 0.2, green: 0.1, blue: 0.45)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                sectionPicker
                levelGrid
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Sweet Crush")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("⭐ \(appState.totalStars)  |  레벨 \(appState.maxUnlockedLevel)")
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var sectionPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<sectionsCount, id: \.self) { s in
                    let start = s * levelsPerSection + 1
                    let end = (s + 1) * levelsPerSection
                    let isUnlocked = appState.maxUnlockedLevel >= start

                    Button {
                        if isUnlocked { section = s }
                    } label: {
                        Text("\(start)-\(end)")
                            .font(.caption.bold())
                            .foregroundStyle(section == s ? .white : (isUnlocked ? .white.opacity(0.7) : .gray))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                section == s ? AnyShapeStyle(.orange) : (isUnlocked ? AnyShapeStyle(.white.opacity(0.15)) : AnyShapeStyle(.white.opacity(0.05))),
                                in: Capsule()
                            )
                    }
                    .disabled(!isUnlocked)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
    }

    private var levelGrid: some View {
        let startLevel = section * levelsPerSection + 1
        let endLevel = (section + 1) * levelsPerSection

        return ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                ForEach(startLevel...endLevel, id: \.self) { level in
                    LevelButton(
                        level: level,
                        stars: appState.levelStars[level] ?? 0,
                        isUnlocked: level <= appState.maxUnlockedLevel,
                        isCurrent: level == appState.maxUnlockedLevel
                    ) {
                        appState.startLevel(level)
                    }
                }
            }
            .padding(16)
        }
    }
}

struct LevelButton: View {
    let level: Int
    let stars: Int
    let isUnlocked: Bool
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(bgGradient)
                        .frame(width: 48, height: 48)
                        .shadow(color: isCurrent ? .yellow.opacity(0.5) : .clear, radius: 6)

                    if isUnlocked {
                        Text("\(level)")
                            .font(.callout.bold())
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }

                if isUnlocked {
                    HStack(spacing: 1) {
                        ForEach(0..<3) { i in
                            Image(systemName: i < stars ? "star.fill" : "star")
                                .font(.system(size: 8))
                                .foregroundStyle(i < stars ? .yellow : .white.opacity(0.2))
                        }
                    }
                }
            }
        }
        .disabled(!isUnlocked)
    }

    private var bgGradient: LinearGradient {
        if isCurrent {
            return LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
        } else if stars == 3 {
            return LinearGradient(colors: [.green, .mint], startPoint: .top, endPoint: .bottom)
        } else if isUnlocked {
            return LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom)
        } else {
            return LinearGradient(colors: [.gray.opacity(0.3), .gray.opacity(0.2)], startPoint: .top, endPoint: .bottom)
        }
    }
}
