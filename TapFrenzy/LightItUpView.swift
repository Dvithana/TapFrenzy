import SwiftUI
import Combine

// MARK: - Model

struct Card: Identifiable {
    let id = UUID()
    var isLit = false
}

enum LightPhase {
    case idle, playing, over
}

struct LightItUpView: View {
    private let cardCount = 3
    private let litWindow = 1.2       // seconds a card stays lit
    private let tickInterval = 0.1    // game clock speed
    private let startingLives = 3
    private let accent: Color = .yellow

    @State private var phase: LightPhase = .idle
    @State private var cards: [Card] = (0..<3).map { _ in Card() }
    @State private var score = 0
    @State private var lives = 3
    @State private var elapsed: Double = 0
    @State private var litUntil: Double = 0
    @State private var nextLightAt: Double = 0
    @State private var flashID: UUID?
    @State private var flashIsGood = true
    @State private var scoreBump = false
    @State private var canRestart = false

    // One game clock drives everything: lighting cards and spotting misses
    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    private let tapHaptic = UIImpactFeedbackGenerator(style: .medium)

    // MARK: - Screen

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > geo.size.height

            ZStack {
                background

                Group {
                    if phase == .over {
                        gameOverView
                    } else if isWide {
                        // Landscape: info on the left, cards on the right
                        HStack(spacing: 24) {
                            VStack(spacing: 14) {
                                titleView
                                hud
                                statusView
                            }
                            .frame(width: 260)
                            grid
                        }
                    } else {
                        // Portrait: everything stacked
                        VStack(spacing: 16) {
                            titleView
                            hud
                            statusView
                            grid
                        }
                    }
                }
                .padding()
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(clock) { _ in gameTick() }
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.12, green: 0.02, blue: 0.28), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [accent.opacity(0.18), .clear],
                center: .top,
                startRadius: 0,
                endRadius: 500
            )
        }
        .ignoresSafeArea()
    }

    private var titleView: some View {
        Text("LIGHT IT UP")
            .font(.system(size: 38, weight: .black, design: .rounded))
            .foregroundStyle(
                LinearGradient(colors: [.yellow, .orange], startPoint: .leading, endPoint: .trailing)
            )
            .shadow(color: .orange, radius: 12)
    }

    // MARK: - HUD

    private var hud: some View {
        HStack(spacing: 10) {
            hudPanel("SCORE", colour: .white) {
                Text("\(score)")
                    .font(.system(size: 24, weight: .black, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .scaleEffect(scoreBump ? 1.25 : 1.0)
            }
            hudPanel("LIVES", colour: .red) {
                heartsView
            }
        }
    }

    private var heartsView: some View {
        HStack(spacing: 4) {
            ForEach(0..<startingLives, id: \.self) { i in
                Image(systemName: i < lives ? "heart.fill" : "heart")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(i < lives ? Color.red : Color.white.opacity(0.3))
            }
        }
    }

    private func hudPanel<Content: View>(_ title: String, colour: Color, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            content()
                .frame(height: 28)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 64)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(colour.opacity(0.7), lineWidth: 2))
    }

    private var statusView: some View {
        Text(statusText)
            .font(.system(size: 18, weight: .heavy, design: .rounded))
            .foregroundStyle(accent)
            .shadow(color: accent, radius: 6)
            .frame(height: 24)
    }

    private var statusText: String {
        switch phase {
        case .idle: return "TAP ANY CARD TO START"
        case .playing: return "HIT THE LIGHT!"
        case .over: return ""
        }
    }

    // MARK: - Card grid

    private var grid: some View {
        GeometryReader { geo in
            let size = geo.size
            let spacing: CGFloat = 14
            let columnCount = columns(for: size)
            let rowCount = Int(ceil(Double(cards.count) / Double(columnCount)))
            let side = max(40, min(
                140,
                (size.width - spacing * CGFloat(columnCount - 1)) / CGFloat(columnCount),
                (size.height - spacing * CGFloat(rowCount - 1)) / CGFloat(rowCount)
            ))

            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(side), spacing: spacing), count: columnCount),
                spacing: spacing
            ) {
                ForEach(cards) { card in
                    cardView(card)
                        .frame(width: side, height: side)
                }
            }
            .frame(width: size.width, height: size.height)
        }
    }

    // How many columns to use, based on card count and screen shape
    private func columns(for size: CGSize) -> Int {
        let isWide = size.width > size.height
        switch cards.count {
        case ...3: return max(cards.count, 1)
        case 4: return isWide ? 4 : 2
        case 5...6: return 3
        default: return isWide ? 5 : 3
        }
    }

    private func cardView(_ card: Card) -> some View {
        let isFlashing = flashID == card.id
        let fill: Color = isFlashing
            ? (flashIsGood ? .green : .red)
            : (card.isLit ? accent : Color.white.opacity(0.08))

        return RoundedRectangle(cornerRadius: 18)
            .fill(fill)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(card.isLit || isFlashing ? Color.white : accent.opacity(0.5), lineWidth: card.isLit ? 4 : 2)
            )
            .overlay(
                Image(systemName: card.isLit ? "lightbulb.fill" : "lightbulb")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(card.isLit ? Color.black : Color.white.opacity(0.25))
            )
            .shadow(color: card.isLit ? accent : .clear, radius: card.isLit ? 20 : 0)
            .scaleEffect(card.isLit ? 1.08 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: card.isLit)
            .onTapGesture { tapCard(card) }
    }

    // MARK: - Game over

    private var gameOverView: some View {
        VStack(spacing: 18) {
            Spacer()

            Text(lives <= 0 ? "OUT OF LIVES" : "ROUND OVER")
                .font(.system(size: 40, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing)
                )
                .shadow(color: .red, radius: 12)

            Text("FINAL SCORE")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))

            Text("\(score)")
                .font(.system(size: 90, weight: .black, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .shadow(color: accent, radius: 15)

            Button(action: resetRound) {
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

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Game logic

    private func gameTick() {
        guard phase == .playing else { return }
        elapsed += tickInterval

        if let i = cards.firstIndex(where: { $0.isLit }) {
            // Missed: the light went out before the player tapped it
            if elapsed >= litUntil {
                let missedID = cards[i].id
                withAnimation(.easeInOut(duration: 0.15)) {
                    cards[i].isLit = false
                }
                scheduleNextLight()
                loseLife(flashing: missedID)
            }
        } else if elapsed >= nextLightAt {
            lightRandomCard()
        }
    }

    private func lightRandomCard() {
        guard let i = cards.indices.randomElement() else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            cards[i].isLit = true
        }
        litUntil = elapsed + litWindow
    }

    // Short random gap before the next card lights up
    private func scheduleNextLight() {
        nextLightAt = elapsed + Double.random(in: 0.3...0.8)
    }

    private func tapCard(_ card: Card) {
        if phase == .idle {
            startRound()
            return
        }
        guard phase == .playing, let i = cards.firstIndex(where: { $0.id == card.id }) else { return }

        if cards[i].isLit {
            // Correct tap
            withAnimation(.easeInOut(duration: 0.15)) {
                cards[i].isLit = false
            }
            withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) {
                score += 1
                scoreBump = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) {
                    scoreBump = false
                }
            }
            flash(card.id, good: true)
            tapHaptic.impactOccurred()
            scheduleNextLight()
        } else {
            // Wrong card
            loseLife(flashing: card.id)
        }
    }

    private func loseLife(flashing id: UUID) {
        flash(id, good: false)
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        lives -= 1
        if lives <= 0 {
            endRound()
        }
    }

    // Brief green (correct) or red (wrong / missed) flash on a card
    private func flash(_ id: UUID, good: Bool) {
        withAnimation(.easeOut(duration: 0.1)) {
            flashID = id
            flashIsGood = good
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if flashID == id {
                withAnimation(.easeIn(duration: 0.2)) {
                    flashID = nil
                }
            }
        }
    }

    private func startRound() {
        score = 0
        lives = startingLives
        elapsed = 0
        cards = (0..<cardCount).map { _ in Card() }
        nextLightAt = 0.8
        phase = .playing
    }

    private func endRound() {
        for i in cards.indices {
            cards[i].isLit = false
        }
        phase = .over
        UINotificationFeedbackGenerator().notificationOccurred(.warning)

        // Stop a leftover tap from instantly pressing Play Again
        canRestart = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            canRestart = true
        }
    }

    private func resetRound() {
        score = 0
        lives = startingLives
        elapsed = 0
        cards = (0..<cardCount).map { _ in Card() }
        flashID = nil
        phase = .idle
    }
}

#Preview {
    LightItUpView()
}
