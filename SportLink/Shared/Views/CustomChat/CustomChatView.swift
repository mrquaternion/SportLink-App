//
//  ChatView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-16.
//

import SwiftUI
import PhotosUI
import ZoomImageViewer
import FrameUp

struct MessageRenderModel {
    let isFromAuthUser: Bool
    let isReplyingToAuthUser: Bool
    let isFirstMessageInList: Bool
    let dateHeader: Date?
    let showSenderName: Bool
    let showAvatar: Bool
    let showTimestamp: Bool
}

struct CustomChatView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var vm: ChatLogVM
    
    @State private var tappedImage: UIImage?
    @State private var openPhotosPicker = false
    @State private var showParticipants = false
    @State private var replyingTo: ReplyInfo?
    @State private var timestampRevealOffset: CGFloat = 0
    
    fileprivate let activity: Activity
    @Binding var participants: [ParticipantInfo]
    private let organizerInfo: ParticipantInfo?
    
    init(activity: Activity, organizerInfo: ParticipantInfo?, participants: Binding<[ParticipantInfo]>) {
        self.activity = activity
        self.organizerInfo = organizerInfo
        _participants = participants
    }
    
    private var displayParticipants: [ParticipantInfo] {
        if let organizerInfo { return [organizerInfo] + participants}
        else { return participants }
    }
    
    private var participantLookup: [String: ParticipantInfo] {
        Dictionary(uniqueKeysWithValues: displayParticipants.map { ($0.id, $0) })
    }
    
    private let keyboardWillShow = NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
    private let chatBottomAnchorID = "chat-bottom-anchor"
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                ChatMessagesListView(
                    messages: vm.chatMessages,
                    participantLookup: participantLookup,
                    timestampRevealOffset: timestampRevealOffset,
                    bottomAnchorID: chatBottomAnchorID,
                    renderModel: buildMessageRenderModel,
                    onImageTapped: { uiImage in
                        closeKeyboardAndPhotosPicker(proxy: proxy)
                        tappedImage = uiImage
                    }
                ) { reply in
                    guard let messageID = reply.id else { return }
                    replyingTo = ReplyInfo(
                        messageId: messageID,
                        senderId: reply.senderId,
                        content: reply.content,
                        imageURL: reply.imageURL
                    )
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            .onChange(of: vm.scrollToBottom) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(chatBottomAnchorID, anchor: .bottom)
                }
            }
            .onChange(of: vm.chatMessages.count) { oldCount, newCount in
                guard newCount > oldCount else { return }
                
                Task { @MainActor in
                    await Task.yield()
                    
                    withAnimation(.easeOut(duration: 0.2)) {
                        proxy.scrollTo(chatBottomAnchorID, anchor: .bottom)
                    }
                }
            }
            .onChange(of: openPhotosPicker) { _, isOpen in
                if isOpen {
                    hideKeyboardInChat(proxy: proxy, for: chatBottomAnchorID)
                }
            }
            .onReceive(keyboardWillShow) { _ in
                openPhotosPicker = false
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(chatBottomAnchorID, anchor: .bottom)
                }
            }
            .onTapGesture {
                closeKeyboardAndPhotosPicker(proxy: proxy)
            }
            .contentShape(Rectangle())
            .simultaneousGesture(timestampRevealGesture)
        }
        .scrollEdgeEffectStyle(.soft, for: .bottom)
        .safeAreaInset(edge: .top) { navigationBar }
        .safeAreaBar(edge: .bottom) { chatBar }
        .animation(.easeOut(duration: 0.2), value: openPhotosPicker)
        .ignoresSafeArea(openPhotosPicker ? .container : [], edges: .bottom)
        .navigationBarBackButtonHidden()
        .background {
            Image("test-whatsapp-background")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showParticipants) {
            NavigationStack {
                List(displayParticipants) { p in
                    UserRow(image: p.image, firstname: p.firstname, lastname: p.lastname)
                }
                .navigationTitle("participants".localizedFirstCapitalized)
                .navigationBarBackButtonHidden()
                .navigationBarTitleDisplayMode(.inline)
                .presentationDetents([.medium])
            }
        }
        .overlay {
            AutoRotatingView {
                ZoomImageView(uiImage: $tappedImage, closeButtonPosition: .topTrailing)
            }
        }
        .onAppear {
            if let activityID = activity.id {
                ActiveChatTracker.shared.setActiveChat(activityID)
            }
            
            Task { @MainActor in
                await Task.yield()
                vm.scrollToBottom += 1
                await vm.hasReadMessages(for: activity.id)
            }
        }
        .onDisappear {
            if let activityID = activity.id {
                ActiveChatTracker.shared.clearActiveChat(ifMatching: activityID)
            }
            vm.draft = ""
            vm.selection = []
            vm.attachments = []
        }
    }
    
    private func closeKeyboardAndPhotosPicker(proxy: ScrollViewProxy) {
        hideKeyboardInChat(proxy: proxy, for: chatBottomAnchorID)
        openPhotosPicker = false
    }

    private func closeChat() {
        if let activityID = activity.id {
            ActiveChatTracker.shared.clearActiveChat(ifMatching: activityID)
        }
        dismiss()
    }
    
    private var timestampRevealGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { value in
                let isMostlyHorizontal = abs(value.translation.width) > abs(value.translation.height)
                
                guard isMostlyHorizontal else { return }
                
                timestampRevealOffset = min(max(-value.translation.width, 0), 64)
            }
            .onEnded { _ in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    timestampRevealOffset = 0
                }
            }
    }
    
    private func buildMessageRenderModel(for index: Int) -> MessageRenderModel {
        let message = vm.chatMessages[index]
        let previousMessage = index > vm.chatMessages.startIndex
        ? vm.chatMessages[index - 1]
        : nil
        let nextMessage = vm.chatMessages.indices.contains(index + 1)
        ? vm.chatMessages[index + 1]
        : nil
        
        let user = try? AuthenticationManager.shared.getAuthenticatedUserResult()
        let isFromAuthUser = user?.uid == message.senderId.value
        let isFirstMessageInList = index == vm.chatMessages.startIndex
        
        let messageDay = Calendar.current.startOfDay(for: message.timestamp)
        let previousDay = previousMessage.map { Calendar.current.startOfDay(for: $0.timestamp) }
        let nextDay = nextMessage.map { Calendar.current.startOfDay(for: $0.timestamp) }
        let dateHeader = (previousDay == nil || previousDay != messageDay) ? messageDay : nil
        
        let startsContinuousSenderGroup = previousMessage == nil ||
        previousMessage?.senderId != message.senderId ||
        previousDay != messageDay
        
        let endsContinuousSenderGroup = nextMessage == nil ||
        nextMessage?.senderId != message.senderId ||
        nextDay != messageDay
        
        return MessageRenderModel(
            isFromAuthUser: isFromAuthUser,
            isReplyingToAuthUser: message.replyingTo?.senderId.value == user?.uid,
            isFirstMessageInList: isFirstMessageInList,
            dateHeader: dateHeader,
            showSenderName: !isFromAuthUser && startsContinuousSenderGroup,
            showAvatar: !isFromAuthUser && endsContinuousSenderGroup,
            showTimestamp: endsContinuousSenderGroup
        )
    }
    
    private var navigationBar: some View {
        HStack(alignment: .center, spacing: 16) {
            Button(action: closeChat) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .regular))
                    .frame(width: 44, height: 44)
                    .glassEffect(.clear.interactive(), in: .circle)
            }
            .foregroundStyle(.primary)
            
            HStack(spacing: 12) {
                navBarPPStack()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(activity.title)".localizedFirstCapitalized)
                        .font(.system(size: 17).weight(.semibold))
                        .foregroundColor(.primary)
                    Text(String(format: NSLocalizedString("players_count_format", comment: ""), participants.count + 1))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .onTapGesture {
                showParticipants = true
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial)
    }
    
    private var chatBar: some View {
        VStack(spacing: 0) {
            CustomChatBar(
                activityID: activity.id,
                replyingTo: $replyingTo,
                openPhotosPicker: $openPhotosPicker,
                participants: displayParticipants
            )
            
            if openPhotosPicker {
                PhotosPicker(
                    "",
                    selection: $vm.selection,
                    selectionBehavior: .continuousAndOrdered,
                    matching: .images,
                    preferredItemEncoding: .current,
                    photoLibrary: .shared()
                )
                .photosPickerStyle(.inline)
                .photosPickerAccessoryVisibility(.hidden, edges: .bottom)
                .photosPickerDisabledCapabilities(.selectionActions)
                .frame(height: 300)
                .transition(.move(edge: .bottom))
            }
        }
    }
    
    @ViewBuilder
    private func navBarPPStack() -> some View {
        let participants = displayParticipants
        
        if participants.isEmpty {
            ProfilePictureDisplay(image: nil, size: 32, overlayContent: {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color(.systemGray2))
            })
        } else if participants.count == 1 {
            ProfilePictureDisplay(image: participants[0].image, remoteURL: participants[0].imageURL, size: 32, overlayContent: {
                Text(profilePictureInitials(firstname: participants[0].firstname, lastname: participants[0].lastname))
                    .foregroundStyle(.white, Color(.systemGray2))
            })
        } else {
            ZStack {
                // back avatar
                ProfilePictureDisplay(
                    image: participants[1].image,
                    remoteURL: participants[1].imageURL,
                    size: 32
                ) {
                    Text(profilePictureInitials(
                        firstname: participants[1].firstname,
                        lastname: participants[1].lastname
                    ))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                
                // remove a 34-point circle from back avatar.
                Circle()
                    .frame(width: 34, height: 34)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomLeading
                    )
                    .blendMode(.destinationOut)
                
                // front avatar
                ProfilePictureDisplay(
                    image: participants[0].image,
                    remoteURL: participants[0].imageURL,
                    size: 32
                ) {
                    Text(profilePictureInitials(
                        firstname: participants[0].firstname,
                        lastname: participants[0].lastname
                    ))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .frame(width: 40, height: 40)
            .compositingGroup()
        }
    }
}

extension View {
    func hideKeyboardInChat(proxy: ScrollViewProxy, for bottomAnchor: String) {
        let resign = #selector(UIResponder.resignFirstResponder)
        UIApplication.shared.sendAction(resign, to: nil, from: nil, for: nil)
        
        DispatchQueue.main.asyncAfter(deadline: .now()) {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(bottomAnchor, anchor: .bottom)
            }
        }
    }
    
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content
    ) -> some View {
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}

#Preview {
    let activity = Activity.mockSamples[0]
    
    let participants = ParticipantInfo.mockSamples
    
    CustomChatView(activity: activity, organizerInfo: participants[0], participants: .constant([participants[1]]))
        .environmentObject(ChatLogVM(activityID: "1"))
}

#Preview {
    CustomChatView(activity: Activity.mockSamples[0], organizerInfo: ParticipantInfo.mockSamples[0], participants: .constant([]))
        .environmentObject(ChatLogVM(activityID: "1"))
}
