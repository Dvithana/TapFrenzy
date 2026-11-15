import SwiftUI
import Combine

enum GamePhase {
    case idle, playing, over
}

struct ContentView: View {
    private let roundLength = 10
    private let comboWindow: TimeInterval = 0.4
    private let frenzySeconds = 3

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var timeRemaining = 10
    @State private var combo = 0
    @State private var lastTap: Date?
    @State private var scoreBump = false
    @State private var isNewBest = false
    @State private var canRestart = false

    @AppStorage("highScore") private var highScore = 0
    @AppStorage("gamesPlayed") private var gamesPlayed = 0

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    // C1 Combo: x2 after 5 quick taps, x3 after 10
    private var multiplier: Int {
        if combo >= 10 { return 3 }
        if combo >= 5 { return 2 }
        return 1
    }

    // Frenzy Finale: last 3 seconds are worth double
    private var isFrenzy: Bool {
        phase == .playing && timeRemaining <= frenzySeconds
    }

    // C4 Shrinking button: 200 down to 120 as time runs out
    private var buttonSize: CGFloat {
        guard phase == .playing else { return 200 }
        return 120 + 80 * CGFloat(timeRemaining) / CGFloat(roundLength)
    }

    // Timer colour shift: green → orange → red
    private var timerColour: Color {
        let fraction = Double(timeRemaining) / Double(roundLength)
        if fraction > 0.5 { return .green }
        if fraction > 0.3 { return .orange }
        return .red
    }

    var body: some View {
        ZStack {
            (isFrenzy ? Color.red.opacity(0.15) : Color.clear)
                .ignoresSafeArea()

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
        }
        .animation(.easeInOut(duration: 0.3), value: isFrenzy)
        .onReceive(timer) { _ in tick() }
    }

    private var gameView: some View {
        VStack(spacing: 20) {
            Text("SCORE")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy, design: .rounded))
                .scaleEffect(scoreBump ? 1.2 : 1.0)

            ProgressView(value: Double(timeRemaining), total: Double(roundLength))
                .tint(timerColour)

            Text(phase == .idle ? "tap to start" : "\(timeRemaining)s")
                .font(.headline.monospacedDigit())
                .foregroundStyle(phase == .idle ? Color.secondary : timerColour)

            HStack(spacing: 12) {
                if multiplier > 1 {
                    Text("COMBO x\(multiplier)")
                        .font(.headline.bold())
                        .foregroundStyle(.orange)
                }
                if isFrenzy {
                    Text("FRENZY 2x")
                        .font(.headline.bold())
                        .foregroundStyle(.red)
                }
            }
            .frame(height: 24)

            Spacer()

            Button(action: tap) {
                Text("TAP")
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: buttonSize, height: buttonSize)
                    .background(Circle().fill(isFrenzy ? Color.red : Color.green))
            }
            .buttonStyle(.plain)
            .animation(.easeInOut(duration: 0.3), value: buttonSize)
            .frame(height: 200)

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
                .disabled(!canRestart)
            Spacer()
        }
    }

    private func tap() {
        if phase == .idle { phase = .playing }
        guard phase == .playing else { return }

        let now = Date()
        if let lastTap, now.timeIntervalSince(lastTap) <= comboWindow {
            combo += 1
        } else {
            combo = 1
        }
        lastTap = now

        let points = multiplier * (isFrenzy ? 2 : 1)
        withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) {
            score += points
            scoreBump = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) {
                scoreBump = false
            }
        }
        haptic.impactOccurred()
    }

    private func tick() {
        guard phase == .playing else { return }

        if let lastTap, Date().timeIntervalSince(lastTap) > comboWindow {
            combo = 0
        }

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
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        // Stop a leftover tap from instantly pressing Play Again
        canRestart = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            canRestart = true
        }
    }

    private func resetGame() {
        score = 0
        timeRemaining = roundLength
        combo = 0
        lastTap = nil
        isNewBest = false
        phase = .idle
    }
}

#Preview {
    ContentView()
}
