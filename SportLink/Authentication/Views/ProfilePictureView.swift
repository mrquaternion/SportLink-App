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

    @State private var image: UIImage?
    @State private var selectedPhotoItem: PhotosPickerItem?

    var body: some View {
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
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        ProfilePictureDisplay(image: image, size: 180, overlayContent: {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .font(.system(size: 72))
                                
                        })
                    }
                    .tint(.secondary)

                    Text("tap_to_choose_a".localizedFirstCapitalized)
                        .foregroundColor(.secondary)
                        .font(.headline.weight(.medium))
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity)
            
            RoundedFilledButton(fill: .defaultColourPrimary) {
                // Enregistrer photo dans authVM ou passer à l'étape finale
                vm.picture = image
                steps.append(.completion)
            } label: {
                Text("continue".localizedFirstCapitalized)
            }
        }
        .padding(.horizontal)
        .navigationBarBackButtonHidden(true)
        .background(.customBackground)
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task { await loadSelectedPhoto(from: newItem) }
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
