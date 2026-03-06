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
    
    @State private var errorMessage = ""
    @State private var showErrorMessage = false
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    @State private var isOverlayActive = false
    @State private var editingDay: DayOfWeek? = nil
    @State private var editingIndex: Int? = nil
    @State private var tempStart = Date()
    @State private var tempEnd = Date()
    
    private let minSlotGap: TimeInterval = 60
    private static let topID = "errorMessage"
    
    init(userSession: UserSession) {
        _editProfileVM = StateObject(wrappedValue: EditProfileVM(userSession: userSession))
    }
 
    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 24) {
                    errorSection
                        .id(Self.topID)
                    userInfoSection
                    favouriteSportsSection
                    availabilitiesSection
                }
            }
            .onChange(of: errorMessage) { _, _ in
                withAnimation {
                    reader.scrollTo(Self.topID, anchor: .top)
                }
            }
        }
        .onTapGesture { hideKeyboard() }
        .safeAreaInset(edge: .top) { customTopBar }
        .background(.customBackgroundSecond)
        .overlay(overlay)
        .toolbar { toolbarContent }
        .onAppear { editProfileVM.startEdition() }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task { await loadSelectedPhoto(from: newItem) }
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
        if showErrorMessage {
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
    }
    
    private var customTopBar: some View {
        HStack(alignment: .center, spacing: 0) {
            Button(action: { cancel() }) {
                Text("cancel".localizedFirstCapitalized)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fontWeight(.medium)
            
            Text("edit".localizedFirstCapitalized)
                .font(.headline)
            
            Button(action: { save() }) {
                Text("save".localizedFirstCapitalized)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .fontWeight(.medium)
        }
        .foregroundStyle(.primary)
        .frame(height: 40)
        .padding(.horizontal)
        .background(.customBackgroundComponent)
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
        
        return PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
            ProfilePictureDisplay(image: currentProfileImage, size: 96, overlayContent: {
                Image(systemName: "person.crop.circle.badge.plus")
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
        .tint(.secondary)
    }
    
    private var favouriteSportsSection: some View {
        VStack(alignment: .leading) {
            Text("change_your_favourite_sports".localizedFirstCapitalized)
                .font(.headline)
            
            HFlow {
                ForEach(Sport.allCases, id: \.self) { sport in
                    SportTag(sport: sport, viewModel: editProfileVM)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(.customBackgroundComponent)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.15), radius: 2)
        }
        .padding(.horizontal)
    }
    
    private var availabilitiesSection: some View {
        VStack(alignment: .leading) {
            Text("change_your_weekly_availabilities".localizedFirstCapitalized)
                .font(.headline)
            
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
            .shadow(color: .black.opacity(0.15), radius: 2)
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
            let result = await editProfileVM.saveEdition()
            
            switch result {
            case .success:
                dismiss()
            case .failure(let error):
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
