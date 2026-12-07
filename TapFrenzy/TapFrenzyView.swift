import SwiftUI
import Combine

enum GamePhase {
    case idle, countdown, playing, over
}

// MARK: - Floating "+2" text that flies up and fades out
struct ScorePopup: Identifiable {
    let id = UUID()
    let text: String
    let color: Color
    let xOffset: CGFloat
}

struct FloatingText: View {
    let text: String
    let color: Color
    @State private var animate = false

    var body: some View {
        Text(text)
            .font(.system(size: 34, weight: .black, design: .rounded))
            .foregroundStyle(color)
            .shadow(color: color, radius: 8)
            .scaleEffect(animate ? 1.3 : 0.7)
            .offset(y: animate ? -150 : -40)
            .opacity(animate ? 0 : 1)
            .onAppear {
                withAnimation(.easeOut(duration: 0.7)) {
                    animate = true
                }
            }
    }
}

// MARK: - Button squishes when pressed
struct ArcadeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.15, dampingFraction: 0.5), value: configuration.isPressed)
    }
}

// MARK: - Gentle "breathing" pulse
struct PulseEffect: ViewModifier {
    let active: Bool
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(active && pulse ? 1.08 : 1.0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}

struct TapFrenzyView: View {
    private let roundLength = 10
    private let comboWindow: TimeInterval = 0.4
    private let frenzySeconds = 3

    @State private var phase: GamePhase = .idle
    @State private var score = 0
    @State private var timeRemaining = 10
    @State private var countdown = 3
    @State private var combo = 0
    @State private var lastTap: Date?
    @State private var scoreBump = false
    @State private var isNewBest = false
    @State private var canRestart = false
    @State private var popups: [ScorePopup] = []
    @State private var shake: CGFloat = 0
    @State private var showGo = false

    @AppStorage("highScore") private var highScore = 0
    @AppStorage("gamesPlayed") private var gamesPlayed = 0

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let haptic = UIImpactFeedbackGenerator(style: .medium)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    // MARK: - Game rules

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

    // C4 Shrinking button: 220 down to 130 as time runs out
    private var buttonSize: CGFloat {
        guard phase == .playing else { return 220 }
        return 130 + 90 * CGFloat(timeRemaining) / CGFloat(roundLength)
    }

    // MARK: - Colours

    private var timerColour: Color {
        let fraction = Double(timeRemaining) / Double(roundLength)
        if fraction > 0.5 { return .green }
        if fraction > 0.3 { return .orange }
        return .red
    }

    private var buttonColour: Color {
        if phase == .idle { return .green }
        if isFrenzy { return .red }
        if multiplier == 3 { return .orange }
        if multiplier == 2 { return .yellow }
        return .cyan
    }

    private var statusText: String {
        switch phase {
        case .idle:
            return "PRESS START"
        case .countdown:
            return "GET READY..."
        case .playing:
            if isFrenzy { return "🔥 FRENZY x\(multiplier * 2) 🔥" }
            if multiplier > 1 { return "COMBO x\(multiplier)!" }
            return "TAP TAP TAP!"
        case .over:
            return ""
        }
    }

    private var statusColour: Color {
        if isFrenzy { return .red }
        if multiplier > 1 { return .orange }
        return .cyan
    }

    private var rank: String {
        switch score {
        case ..<20: return "🐢 ROOKIE"
        case ..<40: return "👆 TAPPER"
        case ..<70: return "⚡️ SPEED DEMON"
        case ..<100: return "🔥 FRENZY MASTER"
        default: return "👑 TAP GOD"
        }
    }

    // MARK: - Main screen

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.12, green: 0.02, blue: 0.28), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Color.red
                .opacity(isFrenzy ? 0.25 : 0)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                titleView

                switch phase {
                case .idle, .countdown, .playing:
                    gameView
                case .over:
                    gameOverView
                }
            }
            .padding()
            .offset(x: shake)

            // Big 3-2-1 countdown
            if phase == .countdown {
                Text("\(countdown)")
                    .font(.system(size: 160, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .cyan, radius: 25)
                    .id(countdown)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }

            // GO! flash
            if showGo {
                Text("GO!")
                    .font(.system(size: 130, weight: .black, design: .rounded))
                    .foregroundStyle(.green)
                    .shadow(color: .green, radius: 25)
                    .transition(.scale.combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.3), value: isFrenzy)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: countdown)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: showGo)
        .onReceive(timer) { _ in tick() }
    }

    private var titleView: some View {
        Text("TAP FRENZY")
            .font(.system(size: 42, weight: .black, design: .rounded))
            .foregroundStyle(
                LinearGradient(colors: [.cyan, .purple, .pink], startPoint: .leading, endPoint: .trailing)
            )
            .shadow(color: .purple, radius: 12)
    }

    // MARK: - Playing screen

    private var gameView: some View {
        VStack(spacing: 18) {
            HStack {
                statPanel(title: "BEST", value: "\(highScore)", color: .yellow)
                Spacer()
                statPanel(title: "TIME", value: "\(timeRemaining)", color: timerColour)
            }

            Text("\(score)")
                .font(.system(size: 100, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .shadow(color: buttonColour, radius: 15)
                .scaleEffect(scoreBump ? 1.25 : 1.0)

            timeBar

            Text(statusText)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(statusColour)
                .shadow(color: statusColour, radius: 8)
                .frame(height: 30)

            Spacer()

            ZStack {
                Button(action: tap) {
                    buttonFace
                }
                .buttonStyle(ArcadeButtonStyle())
                .modifier(PulseEffect(active: phase == .idle))
                .animation(.easeInOut(duration: 0.3), value: buttonSize)

                ForEach(popups) { popup in
                    FloatingText(text: popup.text, color: popup.color)
                        .offset(x: popup.xOffset)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 250)

            Spacer()
        }
    }

    private var buttonFace: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [buttonColour, buttonColour.opacity(0.35)],
                        center: .center,
                        startRadius: 5,
                        endRadius: buttonSize / 2
                    )
                )
            Circle()
                .stroke(Color.white.opacity(0.9), lineWidth: 5)
            Text(phase == .idle ? "START" : "TAP")
                .font(.system(size: phase == .idle ? 36 : 46, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 4)
        }
        .frame(width: buttonSize, height: buttonSize)
        .shadow(color: buttonColour, radius: 30)
    }

    private var timeBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.1))
                Capsule()
                    .fill(timerColour)
                    .frame(width: geo.size.width * CGFloat(timeRemaining) / CGFloat(roundLength))
                    .shadow(color: timerColour, radius: 8)
            }
        }
        .frame(height: 14)
        .animation(.linear(duration: 1), value: timeRemaining)
    }

    private func statPanel(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(color)
        }
        .frame(width: 90, height: 64)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(color.opacity(0.7), lineWidth: 2))
    }

    // MARK: - Game over screen

    private var gameOverView: some View {
        VStack(spacing: 18) {
            Spacer()

            Text("GAME OVER")
                .font(.system(size: 46, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing)
                )
                .shadow(color: .red, radius: 12)

            Text("\(score)")
                .font(.system(size: 110, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .shadow(color: .cyan, radius: 15)

            Text(rank)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(Capsule().fill(Color.yellow))
                .shadow(color: .yellow, radius: 10)

            if isNewBest {
                Text("🏆 NEW HIGH SCORE! 🏆")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.yellow)
                    .shadow(color: .orange, radius: 10)
                    .modifier(PulseEffect(active: true))
            }

            HStack(spacing: 16) {
                statPanel(title: "BEST", value: "\(highScore)", color: .yellow)
                statPanel(title: "GAMES", value: "\(gamesPlayed)", color: .cyan)
            }

            Button(action: resetGame) {
                Text("PLAY AGAIN")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)
                    .background(Capsule().fill(Color.green))
                    .shadow(color: .green, radius: 15)
            }
            .buttonStyle(ArcadeButtonStyle())
            .disabled(!canRestart)
            .opacity(canRestart ? 1 : 0.4)
            .padding(.top, 8)

            Spacer()
        }
    }

    // MARK: - Game logic

    private func tap() {
        if phase == .idle {
            startCountdown()
            return
        }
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

        addPopup("+\(points)")

        if isFrenzy {
            shakeScreen()
            heavyHaptic.impactOccurred()
        } else {
            haptic.impactOccurred()
        }
    }

    private func addPopup(_ text: String) {
        let popup = ScorePopup(text: text, color: buttonColour, xOffset: CGFloat.random(in: -70...70))
        popups.append(popup)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            popups.removeAll { $0.id == popup.id }
        }
    }

    private func shakeScreen() {
        withAnimation(.linear(duration: 0.05)) {
            shake = CGFloat.random(in: -8...8)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(.linear(duration: 0.05)) {
                shake = 0
            }
        }
    }

    private func startCountdown() {
        countdown = 3
        phase = .countdown
        heavyHaptic.impactOccurred()

        for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i)) {
                if i < 3 {
                    countdown = 3 - i
                    heavyHaptic.impactOccurred()
                } else {
                    beginPlaying()
                }
            }
        }
    }

    private func beginPlaying() {
        timeRemaining = roundLength
        phase = .playing
        showGo = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            showGo = false
        }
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
        popups = []
        phase = .idle
    }
}

#Preview {
    TapFrenzyView()
}
