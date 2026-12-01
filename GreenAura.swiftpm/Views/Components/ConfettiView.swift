import SwiftUI

struct ConfettiView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let colors: [Color] = [AuraTheme.primaryGreen, .mint, .yellow, .white, .orange]

    var body: some View {
        if !reduceMotion {
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<48, id: \.self) { _ in
                        ConfettiPiece(color: colors.randomElement() ?? AuraTheme.primaryGreen, size: geo.size)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

private struct ConfettiPiece: View {
    let color: Color
    let size: CGSize
    @State private var position: CGPoint
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0.0

    init(color: Color, size: CGSize) {
        self.color = color
        self.size = size
        _position = State(initialValue: CGPoint(x: size.width / 2, y: size.height + 20))
    }

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(width: 8, height: 8)
            .rotationEffect(.degrees(rotation))
            .position(position)
            .opacity(opacity)
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(Double.random(in: 0...0.45))) {
                    position = CGPoint(
                        x: CGFloat.random(in: 0...max(1, size.width)),
                        y: CGFloat.random(in: 0...max(1, size.height * 0.5))
                    )
                    rotation = Double.random(in: 0...360)
                }

                withAnimation(.easeIn(duration: 1.0).delay(1.4)) {
                    position.y += 280
                    opacity = 0
                }
            }
    }
}
