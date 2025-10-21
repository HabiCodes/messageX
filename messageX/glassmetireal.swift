import SwiftUI

// Custom colors
extension Color {
    static let premiumBackground = Color.black // or use from Assets
    static let premiumPurple = Color(red: 108/255, green: 92/255, blue: 231/255)
    static let goldAccent = Color(red: 241/255, green: 196/255, blue: 15/255)
    static let softGray = Color(red: 189/255, green: 195/255, blue: 199/255)
}

struct LiquidGlassView: View {
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [Color.premiumPurple, Color.premiumBackground, Color.goldAccent /*,Color.softGray*/
                ]),
                startPoint: .bottomLeading,
                endPoint: .topTrailing
                
            )

            // Rotated decorative image
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 300, height: 200)
                .padding()
                .offset(x: 0, y: -50)
                .foregroundColor(.premiumPurple)
                .background(
                    .clear
                )
                

            // Glass-style card (without blur)
            RoundedRectangle(cornerRadius: 54)
                .fill(Color.gray) // translucent fill
                .padding(0.0)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(Color.white.opacity(0.03))
                )
                .frame(width: 800, height: 900)
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: Color.orange, radius: 20, x: 0, y: 10)
        }
        .background(
            LinearGradient(
                gradient: Gradient(colors: [.premiumPurple, .goldAccent]),
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

#Preview {
    LiquidGlassView()
}
