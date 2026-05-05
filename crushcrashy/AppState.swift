import SwiftUI

@Observable
class AppState {
    enum Screen {
        case levelMap
        case playing(level: Int)
        case levelComplete(level: Int, stars: Int)
    }

    var currentScreen: Screen = .levelMap
    var maxUnlockedLevel = 1
    var levelStars: [Int: Int] = [:]

    var totalStars: Int {
        levelStars.values.reduce(0, +)
    }

    func startLevel(_ level: Int) {
        currentScreen = .playing(level: level)
    }

    func completeLevel(_ level: Int, stars: Int) {
        let prev = levelStars[level] ?? 0
        if stars > prev { levelStars[level] = stars }
        if level >= maxUnlockedLevel { maxUnlockedLevel = level + 1 }
        currentScreen = .levelComplete(level: level, stars: stars)
    }

    func goToLevelMap() {
        currentScreen = .levelMap
    }

    func nextLevel(after level: Int) {
        let next = level + 1
        if next <= 1000 {
            startLevel(next)
        } else {
            goToLevelMap()
        }
    }
}
