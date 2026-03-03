import SwiftUI
import PhotosUI

@MainActor
struct SessionOnboardView: View {
    @Environment(\.dismiss) var dismiss
    @Binding var isCompleted: Bool 
    var onDismiss: (() -> Void)? = nil
    var gender: String = "Prefer Not to Say"
    var sessionTitle: String = ""
    
    var startPercentage: Double = 0.0
    var endPercentage: Double = 1.0
    
    @State private var selectedPractice: Practice? = Practice.find(byName: suggestedPractices.first ?? "")
    @State private var durationIndex: Double = 0 
    @State private var addPhotos: Bool = false
    @State private var showSessionStart = false
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showGallery = false
    @State private var beforeImage: UIImage?
    
    let durations = [0.5, 5.0, 10.0, 15.0, 30.0]
    
    var body: some View {
        VStack(spacing: 30) {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left").padding(12).background(Color.gray.opacity(0.1)).clipShape(Circle())
                }.foregroundColor(.black)
                Spacer()
            }.padding(.horizontal)
            
            Text("Session Settings").font(.title2.bold())
            
            VStack(spacing: 20) {
                // Practice Selection
                HStack {
                    Text("Select Practice").font(.headline)
                    Spacer()
                    Picker("", selection: $selectedPractice) {
                        ForEach(suggestedPractices, id: \.self) { name in
                            if let p = Practice.find(byName: name) { Text(p.name).tag(p as Practice?) }
                        }
                    }.pickerStyle(.menu)
                }
                .padding().background(Color.gray.opacity(0.05)).cornerRadius(15)
                
                // Duration Selection
                VStack(alignment: .leading, spacing: 15) {
                    HStack {
                        Text("Duration").font(.headline)
                        Spacer()
                        Text(durations[Int(durationIndex)] == 0.5 ? "30 Sec (Demo)" : "\(Int(durations[Int(durationIndex)])) Mins")
                            .font(.subheadline.bold()).foregroundColor(.green)
                    }
                    Slider(value: $durationIndex, in: 0...4, step: 1).accentColor(.green)
                }
                .padding().background(Color.gray.opacity(0.05)).cornerRadius(15)
                
                // Photo Option
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Capture Moments", isOn: $addPhotos).font(.headline)
                    if addPhotos {
                        Button(action: { showPhotoOptions = true }) {
                            HStack {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text(beforeImage == nil ? "Select 'Before' Photo" : "Photo Selected ✅")
                            }.font(.subheadline).foregroundColor(.green)
                        }
                    }
                }
                .padding().background(Color.gray.opacity(0.05)).cornerRadius(15)
            }.padding(.horizontal)
            
            Spacer()
            
            Button(action: { showSessionStart = true }) {
                Text("Start Session").font(.headline.bold()).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding().background(Color.green).cornerRadius(25)
            }.padding(.horizontal, 40).padding(.bottom)
        }
        .confirmationDialog("Choose Photo Source", isPresented: $showPhotoOptions, titleVisibility: .visible) {
            Button("Camera") { showCamera = true }
            Button("Photo Library") { showGallery = true }
            Button("Cancel", role: .cancel) { }
        }
        .sheet(isPresented: $showCamera) { ImagePicker(image: $beforeImage, sourceType: .camera) }
        .sheet(isPresented: $showGallery) { ImagePicker(image: $beforeImage, sourceType: .photoLibrary) }
        .fullScreenCover(isPresented: $showSessionStart) {
            if let practice = selectedPractice {
                SessionStartView(practice: practice, duration: durations[Int(durationIndex)], beforeImage: beforeImage, isCompleted: $isCompleted, onDismiss: { onDismiss?(); dismiss() }, gender: gender, sessionTitle: sessionTitle, startPercentage: startPercentage, endPercentage: endPercentage)
            }
        }
    }
}
