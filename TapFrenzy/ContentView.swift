import SwiftUI
import Combine

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    private let roundLength = 10

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var timeRemaining = 10
    @State private var isNewBest = false

    @AppStorage("highScore") private var highScore = 0
    @AppStorage("gamesPlayed") private var gamesPlayed = 0

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 24) {
            Text("Tap Frenzy")
                .font(.largeTitle.bold())

            switch phase {
            case .idle, .playing:
                gameView
            case .over:
                gameOverView
            }
        }
        .padding()
        .onReceive(timer) { _ in tick() }
    }

    private var gameView: some View {
        VStack(spacing: 20) {
            Text("SCORE")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy, design: .rounded))

            ProgressView(value: Double(timeRemaining), total: Double(roundLength))
                .tint(.green)

            Text(phase == .idle ? "tap to start" : "\(timeRemaining)s")
                .font(.headline.monospacedDigit())

            Spacer()

            Button(action: tap) {
                Text("TAP")
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 200, height: 200)
                    .background(Circle().fill(Color.green))
            }
            .buttonStyle(.plain)

            Spacer()
        }
    }

    private var gameOverView: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("TIME'S UP")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("\(score)")
                .font(.system(size: 80, weight: .heavy, design: .rounded))
            if isNewBest {
                Text("🏆 NEW BEST!")
                    .font(.title2.bold())
                    .foregroundStyle(.orange)
            }
            Text("Best: \(highScore)")
                .font(.title3)
            Text("Games played: \(gamesPlayed)")
                .foregroundStyle(.secondary)
            Button("Play Again", action: resetGame)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.green)
                .padding(.top)
            Spacer()
        }
    }

    private func tap() {
        if phase == .idle { phase = .playing }
        guard phase == .playing else { return }
        score += 1
    }

    private func tick() {
        guard phase == .playing else { return }
        if timeRemaining > 0 {
            timeRemaining -= 1
        }
        if timeRemaining == 0 {
            endGame()
        }
    }

    private func endGame() {
        phase = .over
        gamesPlayed += 1
        if score > highScore {
            highScore = score
            isNewBest = true
        }
    }

    private func resetGame() {
        score = 0
        timeRemaining = roundLength
        isNewBest = false
        phase = .idle
    }
}

#Preview {
    ContentView()
}
