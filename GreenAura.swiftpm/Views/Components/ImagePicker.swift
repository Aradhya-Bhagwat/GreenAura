import PhotosUI
import SwiftUI
import UIKit

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    @Environment(\.dismiss) private var dismiss

    static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        if sourceType == .camera && !Self.isCameraAvailable {
            picker.sourceType = .photoLibrary
        } else {
            picker.sourceType = sourceType
        }
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.image = uiImage
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

/// Shared photo-source confirmation + camera/PhotosPicker presentation to avoid duplicated picker logic.
private struct PhotoSourcePickerModifier: ViewModifier {
    @Binding var isPresented: Bool
    @Binding var selectedImage: UIImage?

    @State private var showCamera = false
    @State private var showPhotoLibrary = false
    @State private var photosItem: PhotosPickerItem?
    @State private var showCameraUnavailableAlert = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Choose Photo Source", isPresented: $isPresented, titleVisibility: .visible) {
                Button("Camera") {
                    if ImagePicker.isCameraAvailable {
                        showCamera = true
                    } else {
                        showCameraUnavailableAlert = true
                    }
                }
                Button("Photo Library") {
                    showPhotoLibrary = true
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showCamera) {
                ImagePicker(image: $selectedImage, sourceType: .camera)
            }
            .photosPicker(isPresented: $showPhotoLibrary, selection: $photosItem, matching: .images)
            .onChange(of: photosItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        await MainActor.run {
                            selectedImage = uiImage
                        }
                    }
                }
            }
            .alert("Camera Unavailable", isPresented: $showCameraUnavailableAlert) {
                Button("Choose from Photo Library") {
                    showPhotoLibrary = true
                }
                Button("OK", role: .cancel) {}
            } message: {
                Text("This device does not have an accessible camera. You can select a photo from your library instead.")
            }
    }
}

extension View {
    func photoSourcePicker(isPresented: Binding<Bool>, image: Binding<UIImage?>) -> some View {
        modifier(PhotoSourcePickerModifier(isPresented: isPresented, selectedImage: image))
    }
}
