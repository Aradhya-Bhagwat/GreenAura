import SwiftUI

struct ConfettiView: View {
    @State private var animate = false
    let colors: [Color] = [.green, .mint, .yellow, .white, .orange]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<60) { i in
                    ConfettiPiece(color: colors.randomElement() ?? .green, size: geo.size)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct ConfettiPiece: View {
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
                withAnimation(.spring(response: 0.6, dampingFraction: 0.5).delay(Double.random(in: 0...0.5))) {
                    
                    position = CGPoint(
                        x: CGFloat.random(in: 0...size.width),
                        y: CGFloat.random(in: 0...size.height * 0.5)
                    )
                    rotation = Double.random(in: 0...360)
                }
                
                withAnimation(.easeIn(duration: 1.0).delay(1.5)) {
                    
                    position.y += 300
                    opacity = 0
                }
            }
    }
}
