import SwiftUI

struct LaunchScreenView: View {

    @State private var glow = false

    var body: some View {

        ZStack {

            Color.black
                .ignoresSafeArea()

            VStack(spacing: 20) {

                Image("appicon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 140, height: 140)
                    .shadow(color: .pink.opacity(glow ? 0.8 : 0.3),
                            radius: glow ? 25 : 10)

                Text("PairPulse")
                    .font(.largeTitle)
                    .bold()
                    .foregroundColor(.white)

                Text("for us ❤️")
                    .foregroundColor(.gray)
            }
        }
        .onAppear {

            withAnimation(
                .easeInOut(duration: 1.5)
                .repeatForever(autoreverses: true)
            ) {
                glow.toggle()
            }
        }
    }
}

#Preview {
    LaunchScreenView()
}
