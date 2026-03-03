import SwiftUI

@MainActor
struct PracticeDetailView: View {
    let practice: Practice
    @Environment(\.dismiss) var dismiss
    @State private var showOnboard = false
    
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Practice visual header
                    Image(practice.imageName)
                        .resizable().aspectRatio(contentMode: .fill).frame(height: isPad ? 650 : 420).frame(maxWidth: .infinity).clipped()
                    
                    VStack(alignment: .leading, spacing: 25) {
                        // Category tag
                        Text(practice.category.uppercased()).font(.caption.bold()).tracking(2).padding(.horizontal, 12).padding(.vertical, 6).background(Color.green.opacity(0.1)).foregroundColor(.green).cornerRadius(8)
                        
                        // Practice name
                        Text(practice.name).font(isPad ? .system(size: 48, weight: .bold) : .system(size: 36, weight: .bold))
                        
                        // Essence description
                        VStack(alignment: .leading, spacing: 12) {
                            Label("The Essence", systemImage: "leaf.fill").font(.headline).foregroundColor(.secondary)
                            Text(parseImportance(practice.importance).description).font(isPad ? .title3 : .body).lineSpacing(8).foregroundColor(.primary.opacity(0.8))
                        }
                        
                        Divider().padding(.vertical, 10)
                        
                        // Practice steps card
                        VStack(alignment: .leading, spacing: 12) {
                            Label("The Practice", systemImage: "person.fill.checkmark").font(.headline).foregroundColor(.secondary)
                            Text(parseImportance(practice.importance).steps).font(isPad ? .title3 : .body).lineSpacing(8).padding().frame(maxWidth: .infinity, alignment: .leading).background(Color.green.opacity(0.03)).cornerRadius(15).overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.green.opacity(0.1), lineWidth: 1))
                        }
                        
                        Spacer(minLength: 120)
                    }.padding(isPad ? 50 : 30).background(Color.white).cornerRadius(30, corners: [.topLeft, .topRight]).offset(y: -30)
                }
            }.ignoresSafeArea(edges: .top)
        }.background(Color.white).navigationBarTitleDisplayMode(.inline)
    }
    
    // Splits the importance text into description and steps
    private func parseImportance(_ text: String) -> (description: String, steps: String) {
        let parts = text.components(separatedBy: "\n\nHow to Practice:\n")
        return parts.count > 1 ? (parts[0], parts[1]) : (text, "")
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
