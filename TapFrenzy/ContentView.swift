import SwiftUI

struct ContentView: View {
    @State private var score = 0

    var body: some View {
        VStack(spacing: 24) {
            Text("Tap Frenzy")
                .font(.largeTitle.bold())

            Text("SCORE")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("\(score)")
                .font(.system(size: 80, weight: .heavy, design: .rounded))

            Text("10s")
                .font(.headline.monospacedDigit())

            Spacer()

            Button {
                score += 1
            } label: {
                Text("TAP")
                    .font(.system(size: 36, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 200, height: 200)
                    .background(Circle().fill(Color.green))
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
