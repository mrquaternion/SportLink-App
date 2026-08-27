//
//  ProfilePictureView..swift
//  SportLink
//
//  Created by Michel Lamothe on 2025-07-25.
//

import SwiftUI
import PhotosUI

struct ProfilePictureView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var vm: SignupVM
    @Binding var steps: [SignUpStep]

    @StateObject private var cameraManager = CameraManager(rotateCapturedImage: false)
    @State private var image: UIImage?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showPhotoSourceDialog = false
    @State private var showPhotoLibraryPicker = false
    @State private var showCameraCapture = false

    var body: some View {
        let initials = profilePictureInitials(
            firstname: vm.firstname,
            lastname: vm.lastname
        )

        VStack(spacing: 60) {
            VStack {
                /// Back button
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "arrow.left")
                            .font(.title2)
                            .tint(.primary)
                    }
                    .frame(height: 30)
                    .padding(.vertical)
                    
                    Spacer()
                }
                
                VStack(alignment: .leading, spacing: 16) {
                    /// Title
                    VStack(alignment: .leading, spacing: 6) {
                        Text("add_a_profile_picture".localizedFirstCapitalized)
                            .font(.title.weight(.bold))
                        
                        Rectangle()
                            .frame(width: 150, height: 2)
                            .foregroundStyle(.defaultColourPrimary)
                    }
                    
                    /// Message
                    Text(
                        "select_a_photo_for".localizedFirstCapitalized +
                        "you_can_also_choose".localizedFirstCapitalized
                    )
                    .foregroundStyle(.secondary)
                    .font(.headline.weight(.medium))
                }
            }

            /// Preview circle
            ScrollView {
                VStack(spacing: 24) {
                    Button {
                        showPhotoSourceDialog = true
                    } label: {
                        ProfilePictureDisplay(image: image, size: 180, overlayContent: {
                            Text(initials)
                                .foregroundStyle(.secondary)
                                .font(.system(size: 72))
                        })
                    }
                    .buttonStyle(.plain)

                    if image != nil {
                        /// Remove photo button
                        Button {
                            image = nil
                            selectedPhotoItem = nil
                        } label: {
                            Label("remove_photo".localizedFirstCapitalized, systemImage: "trash")
                                .foregroundStyle(.red)
                                .font(.headline.weight(.medium))
                        }
                    } else {
                        Text("tap_to_add_a".localizedFirstCapitalized)
                            .foregroundColor(.secondary)
                            .font(.headline.weight(.medium))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity)
            
            RoundedFilledButton(fill: .defaultColourPrimary) {
                vm.picture = image
                steps.append(.completion)
            } label: {
                Text(image != nil ? "continue".localizedFirstCapitalized : "skip_for_now".localizedFirstCapitalized)
            }
        }
        .padding(.horizontal)
        .navigationBarBackButtonHidden(true)
        .background(.customBackground)
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task { await loadSelectedPhoto(from: newItem) }
        }
        .confirmationDialog(
            "",
            isPresented: $showPhotoSourceDialog,
            titleVisibility: .hidden
        ) {
            Button("take_picture".localizedFirstCapitalized) {
                showCameraCapture = true
            }

            Button("choose_existing".localizedFirstCapitalized) {
                showPhotoLibraryPicker = true
            }

            Button("Cancel", role: .cancel) { }
        }
        .photosPicker(
            isPresented: $showPhotoLibraryPicker,
            selection: $selectedPhotoItem,
            matching: .images
        )
        .fullScreenCover(isPresented: $showCameraCapture) {
            ProfilePictureCameraCaptureView(cameraManager: cameraManager) { capturedImage in
                image = capturedImage
                selectedPhotoItem = nil
            }
        }
    }
    
    private func loadSelectedPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        
        if let data = try? await item.loadTransferable(type: Data.self),
           let pickedImage = UIImage(data: data) {
            await MainActor.run {
                image = pickedImage
            }
        }
    }
}

struct ProfilePictureView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ProfilePictureView(vm: SignupVM(), steps: .constant([.profilePicture]))
                .preferredColorScheme(.light)
            
            ProfilePictureView(vm: SignupVM(), steps: .constant([.profilePicture]))
                .preferredColorScheme(.dark)
        }
    }
}
