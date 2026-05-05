import SwiftUI

struct LevelCompleteView: View {
    var appState: AppState
    let level: Int
    let stars: Int
    @State private var animatedStars = 0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.08, blue: 0.3), Color(red: 0.15, green: 0.08, blue: 0.35)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                Text("레벨 \(level) 클리어!")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                HStack(spacing: 12) {
                    ForEach(0..<3) { i in
                        Image(systemName: i < animatedStars ? "star.fill" : "star")
                            .font(.system(size: 48))
                            .foregroundStyle(i < animatedStars ? .yellow : .white.opacity(0.3))
                            .scaleEffect(i < animatedStars ? 1.0 : 0.8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.5).delay(Double(i) * 0.3), value: animatedStars)
                    }
                }

                // Next level obstacle preview
                if level < 1000 {
                    let nextConfig = LevelGenerator.generate(level: level + 1)
                    VStack(spacing: 4) {
                        Text("다음 레벨 \(level + 1)")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.6))
                        Text(nextConfig.objectiveText)
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text("제한 시간: \(nextConfig.timeLimit)초")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }

                Spacer()

                VStack(spacing: 12) {
                    if level < 1000 {
                        Button {
                            appState.nextLevel(after: level)
                        } label: {
                            HStack {
                                Image(systemName: "play.fill")
                                Text("다음 레벨")
                                    .fontWeight(.semibold)
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 16)
                            )
                        }
                    }

                    Button {
                        appState.goToLevelMap()
                    } label: {
                        Text("레벨 선택으로")
                            .foregroundStyle(.white.opacity(0.8))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                animatedStars = stars
            }
        }
    }
}
