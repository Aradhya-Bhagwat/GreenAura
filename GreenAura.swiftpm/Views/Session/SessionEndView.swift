import SwiftUI
import PhotosUI

// Displays the session results, resonance growth, and allows photo capture
@MainActor
struct SessionEndView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var isCompleted: Bool 
    let beforeImage: UIImage?
    var gender: String = "Prefer Not to Say"
    var practiceName: String = "Meditation"
    var sessionTitle: String = ""
    var startTime: String = ""
    
    @State private var afterImage: UIImage?
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showGallery = false
    
    @State private var progressValue: CGFloat = 0.0
    @State private var auraScale: CGFloat = 0.6
    @State private var auraBlur: CGFloat = 0.0
    @State private var showText = false
    @State private var showConfetti = false
    
    var startPercentage: Double = 0.0
    var endPercentage: Double = 1.0

    var body: some View {
        ZStack {
            Color(UIColor.systemBackground).ignoresSafeArea()
            
            if showConfetti { ConfettiView().transition(.opacity) }

            VStack(spacing: 30) {
                Spacer()
                
                // Aura Visuals: Glowing circles reflecting progress
                ZStack {
                    let glow = Double(progressValue)
                    Circle()
                        .fill(RadialGradient(colors: [.green.opacity(0.4 * glow), .clear], center: .center, startRadius: 0, endRadius: 150))
                        .frame(width: 300).scaleEffect(auraScale).blur(radius: 30)
                    
                    Circle()
                        .fill(Color.green.opacity(0.15 + (glow * 0.3)))
                        .frame(width: 220).blur(radius: 20 + (CGFloat(glow) * 20)).scaleEffect(auraScale)
                    
                    Image(gender == "Female" ? "female" : "male") 
                        .resizable().scaledToFit().frame(width: 140).scaleEffect(auraScale)
                        .shadow(color: .green.opacity(0.5 * glow), radius: 15, x: 0, y: 0)
                }
                
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        // Progress Bar showing resonance level growth
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.gray.opacity(0.1)).frame(width: 300, height: 16)
                            Capsule()
                                .fill(LinearGradient(colors: [.green, .mint, .green.opacity(0.8)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(16, 300 * progressValue), height: 16)
                        }
                        
                        Text("\(Int(progressValue * 100))% Resonance Level")
                            .font(.system(.subheadline, design: .rounded).bold()).foregroundColor(.green)
                    }
                    
                    if showText {
                        VStack(spacing: 20) {
                            Text(motivationFor(progress: Double(progressValue)))
                                .font(.headline.bold()).foregroundColor(.primary).multilineTextAlignment(.center).padding(.horizontal)
                            
                            // Photo Capture Section: Trigger camera or gallery
                            Button(action: { showPhotoOptions = true }) {
                                VStack(spacing: 8) {
                                    if let img = afterImage {
                                        Image(uiImage: img).resizable().scaledToFill().frame(width: 100, height: 100).clipShape(RoundedRectangle(cornerRadius: 15))
                                    } else {
                                        Label("Capture Your After Glow", systemImage: "camera.fill")
                                            .font(.subheadline.bold()).padding().background(Color.green.opacity(0.1)).cornerRadius(10)
                                    }
                                }
                            }
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                
                Spacer()
                
                // Finalize session and navigate to Moments
                Button(action: {
                    let moment = Moment(sessionTitle: practiceName, date: Date(), startTime: startTime, endTime: Date().format("h:mm a"), image: nil, beforeImage: beforeImage, afterImage: afterImage)
                    MomentManager.shared.addMoment(moment)
                    AppNavigationManager.shared.selectedTab = 1
                    withAnimation { isCompleted = true }
                    dismiss()
                }) {
                    Text("Check out Moments").font(.headline.bold()).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color(red: 0.1, green: 0.4, blue: 0.2)).cornerRadius(25)
                }
                .padding(.horizontal, 40).padding(.bottom, 30)
            }
        }
        .confirmationDialog("Choose Photo Source", isPresented: $showPhotoOptions, titleVisibility: .visible) {
            Button("Camera") { showCamera = true }
            Button("Photo Library") { showGallery = true }
            Button("Cancel", role: .cancel) { }
        }
        .sheet(isPresented: $showCamera) { ImagePicker(image: $afterImage, sourceType: .camera) }
        .sheet(isPresented: $showGallery) { ImagePicker(image: $afterImage, sourceType: .photoLibrary) }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            // Judge Session forces 0% to 100% animation; others show weekly growth
            progressValue = sessionTitle == "Judge Session" ? 0.0 : CGFloat(startPercentage)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.easeInOut(duration: 2.5)) { progressValue = CGFloat(endPercentage) }
                withAnimation(.easeOut(duration: 2.5)) { auraScale = 1.15; auraBlur = 25.0 }
            }
            withAnimation(.spring().delay(1.5)) { showText = true }
            if endPercentage >= startPercentage {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation { showConfetti = true }
                }
            }
        }
    }
    
    // Returns a motivational quote based on the resonance percentage
    private func motivationFor(progress: Double) -> String {
        if progress >= 1.0 { return "✨ Transcendent Harmony ✨\nYou are now one with the Earth." }
        if progress >= 0.8 { return "🌟 Luminous Spirit 🌟\nYour aura is shining incredibly bright." }
        if progress >= 0.6 { return "🌊 Flowing Vitality 🌊\nThe energy of the wild flows through you." }
        if progress >= 0.4 { return "🪵 Deepening Roots 🪵\nYou have found your steady, peaceful ground." }
        return "🌱 Gentle Awakening 🌱\nYour spirit is starting to stir and grow."
    }
}
