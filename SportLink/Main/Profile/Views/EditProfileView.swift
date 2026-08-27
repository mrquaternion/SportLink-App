    //
//  EditProfileView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-20.
//

import SwiftUI
import PhotosUI
import Flow

@MainActor struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    
    @StateObject var editProfileVM: EditProfileVM
    @StateObject private var cameraManager = CameraManager(rotateCapturedImage: false)
    
    @State private var errorMessage = ""
    @State private var showErrorMessage = false
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showPhotoSourceDialog = false
    @State private var showPhotoLibraryPicker = false
    @State private var showCameraCapture = false
    
    @State private var isOverlayActive = false
    @State private var editingDay: DayOfWeek? = nil
    @State private var editingIndex: Int? = nil
    @State private var tempStart = Date()
    @State private var tempEnd = Date()
    
    @State private var isSaving = false
    
    private let minSlotGap: TimeInterval = 60
    private static let topID = "errorMessage"
    
    init(userSession: UserSession) {
        _editProfileVM = StateObject(wrappedValue: EditProfileVM(userSession: userSession))
    }
 
    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 24) {
                    Group {
                        if showErrorMessage {
                            errorSection
                        }
                    }
                    .id(Self.topID)
                    
                    VStack(spacing: 36) {
                        userInfoSection
                        favouriteSportsSection
                        availabilitiesSection
                    }
                }
                .padding(.top, 24)
            }
            .onChange(of: errorMessage) { _, _ in
                withAnimation {
                    reader.scrollTo(Self.topID, anchor: .top)
                }
            }
        }
        .onTapGesture { hideKeyboard() }
        .safeAreaBar(edge: .top) { customTopBar }
        .background(.customBackgroundSecond)
        .overlay(overlay)
        .toolbar { toolbarContent }
        .onAppear { editProfileVM.startEdition() }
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
            
            if editProfileVM.tempUserProfilePicture != nil {
                Button("remove".localizedFirstCapitalized, role: .destructive) {
                    selectedPhotoItem = nil
                    editProfileVM.tempUserProfilePicture = nil
                }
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
                editProfileVM.tempUserProfilePicture = capturedImage
                selectedPhotoItem = nil
            }
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
            }
        }
    }
    
    @ViewBuilder
    private var errorSection: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(.white, .red)
            
            Text(errorMessage)
                .foregroundStyle(.black)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical)
        .padding(.horizontal, 24)
        .background(.yellow)
    }
    
    private var customTopBar: some View {
        ZStack {
            Text("edit".localizedFirstCapitalized)
                .font(.headline)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 200)
            
            HStack {
                Button(action: { cancel() }) {
                    Text("cancel".localizedFirstCapitalized)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .glassEffect(.clear.interactive(), in: .capsule)
                }
                .fontWeight(.medium)
                .foregroundStyle(.blue)
                
                Spacer()
                
                Group {
                    if isSaving {
                        ProgressView()
                    } else {
                        Button(action: { save() }) {
                            Text("save".localizedFirstCapitalized)
                        }
                        .fontWeight(.medium)
                        .foregroundStyle(showErrorMessage ? .gray : .red)
                        .disabled(showErrorMessage)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .glassEffect(.clear.interactive(), in: .capsule)
            }
        }
        .frame(height: 44)
        .padding(.horizontal)
        .padding(.bottom, 4)
    }
    
    private var userInfoSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // avatar + fullname + city (optional)
            HStack(spacing: 24) {
                // avatar
                avatarSection
                
                VStack(alignment: .leading, spacing: 8) {
                    // fullname
                    HStack(spacing: 4) {
                        TextField("first".localizedFirstCapitalized, text: $editProfileVM.tempUserFirstname)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.done)
                            .textInputAutocapitalization(.sentences)
                        
                        TextField("last".localizedFirstCapitalized, text: $editProfileVM.tempUserLastname)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.done)
                            .textInputAutocapitalization(.sentences)
                    }
                    .onChange(of: editProfileVM.tempUserFirstname) { _, newValue in
                        editProfileVM.tempUserFirstname = newValue
                            .localizedCapitalized
                    }
                    .onChange(of: editProfileVM.tempUserLastname) { _, newValue in
                        editProfileVM.tempUserLastname = newValue
                            .localizedCapitalized
                    }
                
                    // city
                    TextField(
                        "city".localizedFirstCapitalized,
                        text: Binding(
                            get: { editProfileVM.tempUserCity ?? "" },
                            set: { editProfileVM.tempUserCity = $0.nilIfEmpty }
                        )
                    )
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.done)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            // bio
            TextField(
                "bio".localizedCapitalized,
                text: Binding(
                    get: { editProfileVM.tempUserBio ?? "" },
                    set: { editProfileVM.tempUserBio = $0.nilIfEmpty }
                )
            )
            .textFieldStyle(.roundedBorder)
            .submitLabel(.done)
        }
        .padding(.horizontal)
    }
    
    private var avatarSection: some View {
        let currentProfileImage = editProfileVM.tempUserProfilePicture
        let initials = profilePictureInitials(
            firstname: editProfileVM.tempUserFirstname,
            lastname: editProfileVM.tempUserLastname
        )

        return Button {
            showPhotoSourceDialog = true
        } label: {
            ProfilePictureDisplay(image: currentProfileImage, size: 96, overlayContent: {
                Text(initials)
                    .foregroundStyle(.secondary)
                    .font(.system(size: 42))
            })
            .overlay(alignment: .bottomTrailing) {
                Circle()
                    .fill(.defaultColourSecondary)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Image(systemName: "pencil")
                            .foregroundStyle(.white)
                    }
            }
            .frame(width: 96, height: 96)
        }
        .buttonStyle(.plain)
    }
    
    private var favouriteSportsSection: some View {
        VStack(alignment: .leading) {
            Text("change_your_favourite_sports".localizedFirstCapitalized)
                .font(.headline)
                .padding(.leading, 12)
            
            HFlow {
                ForEach(Sport.allCases, id: \.self) { sport in
                    SportTag(sport: sport, viewModel: editProfileVM)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(.customBackgroundComponent)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .padding(.horizontal)
    }
    
    private var availabilitiesSection: some View {
        VStack(alignment: .leading) {
            Text("change_your_weekly_availabilities".localizedFirstCapitalized)
                .font(.headline)
                .padding(.leading, 12)
            
            AvailabilityDaysList(
                availabilities: $editProfileVM.tempUserAvailabilities,
                isOverlayActive: $isOverlayActive,
                editingDay: $editingDay,
                editingIndex: $editingIndex,
                tempStart: $tempStart,
                tempEnd: $tempEnd,
                minSlotGap: minSlotGap
            )
            .padding()
            .background(.customBackgroundComponent)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .padding(.horizontal)
    }
    
    private var overlay: some View {
        Group {
            if isOverlayActive, let jour = editingDay, let index = editingIndex {

                let (minT, maxT, maxStart) =
                    AvailabilityTimeHelper.dayBounds(minSlotGap: minSlotGap)

                TimeRangePickerOverlay(
                    isPresented: $isOverlayActive,
                    start: $tempStart,
                    end: $tempEnd,
                    minSlotGap: minSlotGap,
                    minTime: minT,
                    maxTime: maxT,
                    maxStart: maxStart
                ) { start, end in
                    var slot = editProfileVM.tempUserAvailabilities[jour]![index]
                    slot.start = start
                    slot.end = end
                    editProfileVM.tempUserAvailabilities[jour]![index] = slot
                }
            }
        }
    }
    
    private func cancel() {
        editProfileVM.resetEdition()
        dismiss()
    }
    
    private func save() {
        Task {
            isSaving = true
            let result = await editProfileVM.saveEdition()
            
            switch result {
            case .success:
                isSaving = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    dismiss()
                }
            case .failure(let error):
                isSaving = false
                if let error = error as? ProfileValidationError {
                    errorMessage = error.message.localizedFirstCapitalized
                } else {
                    errorMessage = "your_changes_could_not".localizedFirstCapitalized
                }
                showErrorMessage = true
            }
        }
    }
    
    private func loadSelectedPhoto(from item: PhotosPickerItem?) async {
        guard let item else { return }
        
        if let data = try? await item.loadTransferable(type: Data.self),
           let pickedImage = UIImage(data: data) {
            await MainActor.run {
                editProfileVM.tempUserProfilePicture = pickedImage
            }
        }
    }
}

struct SportTag: View {
    let sport: Sport
    @ObservedObject var viewModel: EditProfileVM
    
    private var isSelected: Bool {
        viewModel.tempUserFavouriteSports.contains(sport.id)
    }
    
    var body: some View {
        Label(sport.displayName.capitalized, systemImage: sport.icon)
            .font(.callout)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? .defaultColourPrimary : Color.gray.opacity(0.3))
            )
            .foregroundColor(isSelected ? Color.white : Color.primary)
            .scaleEffect(isSelected ? 0.95 : 1.0)
            .animation(.spring(), value: viewModel.tempUserFavouriteSports)
            .onTapGesture { viewModel.toggleSelection(isSelected, for: sport) }
    }
}

#Preview {
    EditProfileView(userSession: PreviewDependencies.userSession)
}
