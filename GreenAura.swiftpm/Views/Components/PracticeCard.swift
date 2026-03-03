import SwiftUI

struct PracticeCard: View {
    let practice: Practice
    
    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(practice.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: isPad ? 200 : 140, height: isPad ? 260 : 180)
                .cornerRadius(15)
                .clipped()
            
            VStack(alignment: .leading, spacing: 2) {
                Text(practice.name)
                    .font(isPad ? .headline.bold() : .subheadline.bold())
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(practice.category)
                    .font(isPad ? .subheadline : .caption)
                    .foregroundColor(.green)
            }
        }
        .frame(width: isPad ? 200 : 140)
    }
}
