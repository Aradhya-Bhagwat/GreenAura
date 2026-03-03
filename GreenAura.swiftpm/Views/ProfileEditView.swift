import SwiftUI
import PhotosUI

@MainActor
struct ProfileEditView: View {
    @Binding var isPresented: Bool
    @Binding var profileName: String
    @Binding var profileEmail: String
    @Binding var profileGender: String
    @Binding var profilePhoto: Image
    
    @State private var inputImage: UIImage?
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showGallery = false
    
    let genderOptions = ["Male", "Female", "Prefer Not to Say"]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 30) {
                    // Profile Photo Selection
                    Button(action: { showPhotoOptions = true }) {
                        VStack {
                            profilePhoto
                                .resizable().scaledToFill().frame(width: 140, height: 140)
                                .clipShape(Circle()).overlay(Circle().stroke(Color.black.opacity(0.1), lineWidth: 2))
                                .overlay(
                                    Image(systemName: "photo.badge.plus")
                                        .foregroundColor(.green).padding(8).background(Circle().fill(.ultraThinMaterial)).offset(x: 55, y: 55)
                                )
                            Text("Tap to Change Photo").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 20) {
                        LabeledContent("Name") { TextField("Enter Name", text: $profileName).multilineTextAlignment(.trailing) }
                        LabeledContent("Email") { TextField("Enter Email", text: $profileEmail).multilineTextAlignment(.trailing) }
                        LabeledContent("Gender") {
                            Picker("Select Gender", selection: $profileGender) {
                                ForEach(genderOptions, id: \.self) { Text($0) }
                            }.pickerStyle(.menu)
                        }
                    }
                    .padding().background(.ultraThinMaterial).cornerRadius(15).padding(.horizontal)
                }
            }
            .navigationTitle("Your Profile").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented = false }.fontWeight(.bold).foregroundColor(.green)
                }
            }
        }
        .confirmationDialog("Choose Photo Source", isPresented: $showPhotoOptions, titleVisibility: .visible) {
            Button("Camera") { showCamera = true }
            Button("Photo Library") { showGallery = true }
            Button("Cancel", role: .cancel) { }
        }
        .sheet(isPresented: $showCamera) { ImagePicker(image: $inputImage, sourceType: .camera) }
        .sheet(isPresented: $showGallery) { ImagePicker(image: $inputImage, sourceType: .photoLibrary) }
        .onChange(of: inputImage) { oldValue, newValue in
            if let uiImage = newValue { profilePhoto = Image(uiImage: uiImage) }
        }
    }
}
