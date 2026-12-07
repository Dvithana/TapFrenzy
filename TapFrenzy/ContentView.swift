import SwiftUI

struct ContentView: View {
    @AppStorage("highScore") private var tapFrenzyBest = 0
    @AppStorage("lightItUpHighScore") private var lightItUpBest = 0

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.12, green: 0.02, blue: 0.28), .black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 24) {
                    Spacer()

                    Text("ARCADE")
                        .font(.system(size: 56, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.cyan, .purple, .pink], startPoint: .leading, endPoint: .trailing)
                        )
                        .shadow(color: .purple, radius: 14)

                    Text("PICK YOUR GAME")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                        .padding(.bottom, 12)

                    NavigationLink {
                        TapFrenzyView()
                    } label: {
                        modeButton(
                            title: "TAP FRENZY",
                            subtitle: "Tap as fast as you can",
                            icon: "hand.tap.fill",
                            color: .cyan,
                            best: tapFrenzyBest
                        )
                    }
                    .buttonStyle(ArcadeButtonStyle())
                    NavigationLink {
                        LightItUpView()
                    } label: {
                    
                        modeButton(
                            title: "LIGHT IT UP",
                            subtitle: "Hit the glowing card",
                            icon: "lightbulb.fill",
                            color: .yellow,
                            best: lightItUpBest
                        )
                    }
                    .buttonStyle(ArcadeButtonStyle())

                    Spacer()
                    Spacer()
                }
                .padding()
            }
        }
        .tint(.cyan)
        .preferredColorScheme(.dark)
    }

    private func modeButton(title: String, subtitle: String, icon: String, color: Color, best: Int) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(color)
                .shadow(color: color, radius: 8)
                .frame(width: 60)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.7))
                Text("BEST: \(best)")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(color)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.white.opacity(0.06)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(color, lineWidth: 2))
        .shadow(color: color.opacity(0.6), radius: 12)
    }
}

#Preview {
    ContentView()
}
