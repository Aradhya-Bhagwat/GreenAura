import SwiftUI

@MainActor
struct MomentsView: View {
    @ObservedObject var momentManager = MomentManager.shared
    
    var body: some View {
        NavigationStack {
            ScrollView {
                ZStack {
                    // Aesthetic wooden branch background connecting memories
                    BranchPath().stroke(Color(red: 0.35, green: 0.25, blue: 0.15), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)).opacity(0.6).frame(height: CGFloat(max(momentManager.moments.count, 1) * 250)).padding(.top, 150)

                    VStack(spacing: 60) {
                        VStack(alignment: .leading) {
                            Text("Moments").font(.system(size: 34, weight: .bold))
                            Text("Your Growth Story").foregroundColor(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal).padding(.top, 20)

                        // Display staggered cards for each captured moment
                        ForEach(Array(momentManager.moments.enumerated()), id: \.element.id) { index, moment in
                            MemoryCard(moment: moment).offset(x: index % 2 == 0 ? -40 : 40).rotationEffect(.degrees(index % 2 == 0 ? -3 : 3))
                        }
                    }
                }.padding(.bottom, 100)
            }.background(Color(red: 0.98, green: 0.99, blue: 0.98))
        }
    }
}

@MainActor
struct MemoryCard: View {
    let moment: Moment
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Displays before/after collage or single session photo
            HStack(spacing: 0) {
                if let before = moment.beforeImage, let after = moment.afterImage {
                    Image(uiImage: before).resizable().scaledToFill().frame(width: 110, height: 180).clipped()
                    Image(uiImage: after).resizable().scaledToFill().frame(width: 110, height: 180).clipped().overlay(Text("AFTER").font(.caption2.bold()).foregroundColor(.white).padding(4).background(Color.black.opacity(0.5)).cornerRadius(4).padding(5), alignment: .bottomTrailing)
                } else if let before = moment.beforeImage {
                    Image(uiImage: before).resizable().scaledToFill().frame(width: 220, height: 180).clipped()
                } else if let after = moment.afterImage {
                    Image(uiImage: after).resizable().scaledToFill().frame(width: 220, height: 180).clipped()
                } else {
                    Rectangle().fill(Color.gray.opacity(0.2)).frame(width: 220, height: 180).overlay(VStack { Image(systemName: "leaf.fill").font(.largeTitle).foregroundColor(.green.opacity(0.3)); Text("A Moment of Peace").font(.caption2).foregroundColor(.gray) })
                }
            }.frame(width: 220, height: 180).clipped()
            
            VStack(alignment: .leading, spacing: 4) {
                Text(moment.sessionTitle).font(.headline).bold()
                Label(moment.date.format("dd MMMM yyyy"), systemImage: "calendar")
                Label("\(moment.startTime) - \(moment.endTime)", systemImage: "clock")
            }.font(.caption).foregroundColor(.primary.opacity(0.7)).padding([.horizontal, .bottom])
        }.background(Color.white).cornerRadius(12).shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

// Custom shape for the organic wooden branch visual
struct BranchPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(); let w = rect.width; let h = rect.height
        path.move(to: CGPoint(x: w * 0.5, y: 0))
        path.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.35), control1: CGPoint(x: w * 0.8, y: h * 0.1), control2: CGPoint(x: w * 0.2, y: h * 0.25))
        path.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.65), control1: CGPoint(x: w * 0.8, y: h * 0.45), control2: CGPoint(x: w * 0.2, y: h * 0.55))
        path.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w * 0.8, y: h * 0.8), control2: CGPoint(x: w * 0.2, y: h * 0.9))
        return path
    }
}
