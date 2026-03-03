import SwiftUI
import PhotosUI 

@MainActor
struct SessionStartView: View {
    let practice: Practice
    let duration: Double
    let beforeImage: UIImage? 
    @Binding var isCompleted: Bool 
    var onDismiss: (() -> Void)? = nil 
    var gender: String = "Prefer Not to Say"
    var sessionTitle: String = ""
    
    var startPercentage: Double = 0.0
    var endPercentage: Double = 1.0
    
    @StateObject private var audioManager = AudioManager()
    @Environment(\.dismiss) var dismiss
    @State private var isAnimating = false
    @State private var showEndScreen = false
    @State private var timeRemaining: Double = 0
    @State private var sessionStartTime: String = ""
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 50) {
                Spacer()
                // Main breathing visualizer
                BreathingAnimation(isAnimating: isAnimating)
                
                // Countdown timer display
                Text("Time Remaining: \(timeString(from: timeRemaining))").font(.system(.title3, design: .monospaced)).foregroundColor(.white.opacity(0.8))
                Spacer()
            }
            
            VStack {
                Spacer()
                Text("Double Tap to Dismiss").font(.caption.bold()).foregroundColor(.white.opacity(0.3)).padding(.bottom, 40)
            }
        }
        .contentShape(Rectangle()).onTapGesture(count: 2) {
            Task { @MainActor in
                audioManager.stopSound()
                onDismiss?() 
                dismiss()
            }
        }
        .onAppear {
            sessionStartTime = Date().format("h:mm a")
            timeRemaining = duration == 0.5 ? 30 : duration * 60
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { isAnimating = true }
            audioManager.playSound(fileName: "homecoming-tranquilium")
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            
            // Swift 6 safe countdown task
            Task { @MainActor in
                while timeRemaining > 0 {
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    if Task.isCancelled { break }
                    timeRemaining -= 1
                }
                if !Task.isCancelled {
                    audioManager.stopSound()
                    showEndScreen = true
                }
            }
        }
        .fullScreenCover(isPresented: $showEndScreen, onDismiss: { if isCompleted { onDismiss?(); dismiss() } }) {
            SessionEndView(isCompleted: $isCompleted, beforeImage: beforeImage, gender: gender, practiceName: practice.name, sessionTitle: sessionTitle, startTime: sessionStartTime, startPercentage: startPercentage, endPercentage: endPercentage)
        }
    }

    // Formats seconds into MM:SS format
    private func timeString(from totalSeconds: Double) -> String {
        let minutes = Int(totalSeconds) / 60
        let seconds = Int(totalSeconds) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

// Aesthetic breathing rings with glow effects
struct BreathingAnimation: View {
    var isAnimating: Bool
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [.green.opacity(0.3), .clear], center: .center, startRadius: 5, endRadius: 150)).frame(width: 300, height: 300).scaleEffect(isAnimating ? 1.4 : 0.8).blur(radius: isAnimating ? 40 : 20)
            
            ForEach(0..<3) { i in
                Circle().stroke(LinearGradient(colors: [.green.opacity(0.6), .mint.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2).frame(width: CGFloat(150 + (i * 40))).scaleEffect(isAnimating ? 1.2 : 0.9).rotationEffect(.degrees(isAnimating ? Double(i * 30) : 0)).opacity(0.5)
            }
            
            Circle().fill(LinearGradient(colors: [.green.opacity(0.5), .mint.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)).frame(width: 140).scaleEffect(isAnimating ? 1.1 : 0.85).overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 0.5)).shadow(color: .green.opacity(0.3), radius: 20, x: 0, y: 0)
        }.animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: isAnimating)
    }
}
