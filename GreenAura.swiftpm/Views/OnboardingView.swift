import SwiftUI

struct OnboardingView: View {
    @State private var currentPage = 0
    var startAction: () -> Void 
    
    var body: some View {
        VStack {
            
            HStack {
                Spacer()
                Button("Skip") {
                    startAction() 
                }
                .foregroundColor(.gray)
                .padding(.trailing, 25)
                .padding(.top, 10)
            }
            
            TabView(selection: $currentPage) {
                
                OnboardingPageView(
                    imageName: "start_1", 
                    title: "The GreenAura",
                    description: "A natural energy that grows when you slow down, breathe, and reconnect with nature."
                ).tag(0)
                
                
                OnboardingPageView(
                    imageName: "start_2", 
                    title: "The Blend",
                    description: "Where mindful sessions come together to support your daily rhythm."
                ).tag(1)
                
                
                OnboardingPageView(
                    imageName: "start_3", 
                    title: "Moments",
                    description: "Each pause with nature leaves a trace. Here, your journey quietly unfolds."
                ).tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            
            .indexViewStyle(.page(backgroundDisplayMode: .never)) 
            
            
            Button(action: {
                if currentPage < 2 {
                    withAnimation { currentPage += 1 }
                } else {
                    startAction()
                }
            }) {
                Text(currentPage == 2 ? "Begin Your Journey" : "Next")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(red: 0.2, green: 0.5, blue: 0.3)) 
                    .cornerRadius(25)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 50)
        }
    }
}

struct OnboardingPageView: View {
    let imageName: String
    let title: String
    let description: String
    
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(imageName) 
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 300)
            Text(title)
                .font(.title2.bold())
            
            Text(description)
                .multilineTextAlignment(.center)
                .font(.body)
                .foregroundColor(.secondary)
                .padding(.horizontal, 40)
            
            Spacer()
        }
    }
}
