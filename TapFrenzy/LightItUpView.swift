import SwiftUI

struct LightItUpView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.12, green: 0.02, blue: 0.28), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                Text("LIGHT IT UP")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundStyle(.yellow)
                    .shadow(color: .yellow, radius: 12)
                Text("Coming soon")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.7))
            }
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    LightItUpView()
}
