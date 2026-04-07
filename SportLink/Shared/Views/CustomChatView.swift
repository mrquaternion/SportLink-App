//
//  ChatView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-16.
//

import SwiftUI
import PhotosUI

struct CustomChatView: View {
    @Environment(\.dismiss) var dismiss
    
    @EnvironmentObject var vm: ChatLogVM
    @State private var openPhotosPicker = false
    
    fileprivate let activity: Activity
    @Binding var participants: [ParticipantInfo]
    private let organizerInfo: ParticipantInfo?
    
    init(activity: Activity, organizerInfo: ParticipantInfo?, participants: Binding<[ParticipantInfo]>) {
        self.activity = activity
        self.organizerInfo = organizerInfo
        _participants = participants
    }
    
    private var displayParticipants: [ParticipantInfo] {
        if let organizerInfo {
            return [organizerInfo] + participants
        } else {
            return participants
        }
    }
    
    private let keyboardWillShow = NotificationCenter.default.publisher(
        for: UIResponder.keyboardWillShowNotification
    )
    private let chatBottomAnchorID = "chat-bottom-anchor"
    private let senderGroupingThreshold: TimeInterval = 300

    var body: some View {
        ScrollViewReader { proxy in
            GeometryReader { scrollGeo in
                ScrollView {
                    LazyVStack(alignment: .trailing, spacing: 6) {
                        ForEach(vm.chatMessages.indices, id: \.self) { idx in
                            let message = vm.chatMessages[idx]
                            let renderModel = buildRenderModel(for: idx)
                            
                            MessageView(
                                message: message,
                                renderModel: renderModel,
                                participants: displayParticipants,
                                contentWidth: scrollGeo.size.width
                            )
                            .id(message.id)
                        }
                        
                        Color.clear
                            .frame(height: 1)
                            .id(chatBottomAnchorID)
                    }
                    .padding(.horizontal)
                }
            }
            .background(.customBackgroundSecond)
            .onChange(of: vm.scrollToBottom) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(chatBottomAnchorID, anchor: .bottom)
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
                hideKeyboardInChat(proxy: proxy, for: chatBottomAnchorID)
                openPhotosPicker = false
            }
        }
        .safeAreaInset(edge: .top) { navigationBar }
        .safeAreaInset(edge: .bottom) { chatBar }
        .animation(.easeOut(duration: 0.2), value: openPhotosPicker)
        .navigationBarBackButtonHidden()
        .onAppear {
            Task { @MainActor in
                await Task.yield()
                vm.scrollToBottom += 1
                await vm.hasReadMessages(for: activity.id)
            }
        }
        .onDisappear {
            vm.draft = ""
            vm.selection = []
            vm.attachments = []
        }
    }

    private func buildRenderModel(for index: Int) -> MessageRenderModel {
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
        let dateHeader = (previousDay == nil || previousDay != messageDay) ? messageDay : nil

        let startsContinuousSenderGroup = previousMessage == nil ||
            previousMessage?.senderId != message.senderId ||
            !(previousMessage.map { isCloseInTime(message, $0) } ?? false)

        let endsContinuousSenderGroup = nextMessage == nil ||
            nextMessage?.senderId != message.senderId ||
            !(nextMessage.map { isCloseInTime(message, $0) } ?? false)

        return MessageRenderModel(
            isFromAuthUser: isFromAuthUser,
            isFirstMessageInList: isFirstMessageInList,
            dateHeader: dateHeader,
            showSenderName: !isFromAuthUser && startsContinuousSenderGroup,
            showAvatar: !isFromAuthUser && endsContinuousSenderGroup,
            showTimestamp: endsContinuousSenderGroup
        )
    }

    private func isCloseInTime(_ lhs: ChatMessage, _ rhs: ChatMessage) -> Bool {
        abs(lhs.timestamp.timeIntervalSince(rhs.timestamp)) < senderGroupingThreshold
    }
    
    private var navigationBar: some View {
        HStack(alignment: .center, spacing: 16) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
            }
            .foregroundStyle(.primary)
            
            
            HStack(spacing: 12) {
                navBarPPStack()
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(activity.title)".localizedFirstCapitalized)
                        .font(.system(size: 17).weight(.semibold))
                        .foregroundColor(.primary)
                    Text(String(format: NSLocalizedString("players_count_format", comment: ""), participants.count + 1))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            Color.customBackgroundComponent
                .ignoresSafeArea()
                .shadow(color: .black.opacity(0.15), radius: 5)
        )
    }
    
    private var chatBar: some View {
        VStack(spacing: 0) {
            CustomChatBar(
                activityID: activity.id,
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
        .frame(maxWidth: .infinity)
        .background(
            Color.customBackgroundSecond
                .ignoresSafeArea(edges: .bottom)
        )
    }
    
    @ViewBuilder
    private func navBarPPStack() -> some View {
        let participants = displayParticipants
        
        if participants.isEmpty {
            ProfilePictureDisplay(image: nil, size: 28, overlayContent: {
                Image(systemName: "person.crop.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color(.systemGray2))
            })
        } else if participants.count == 1 {
            ProfilePictureDisplay(image: participants[0].image, size: 28, overlayContent: {
                Text(profilePictureInitials(from: participants[0].name))
                    .foregroundStyle(.white, Color(.systemGray2))
            })
        } else {
            ZStack {
                // bottom left
                VStack {
                    Spacer()
                    HStack {
                        ProfilePictureDisplay(image: participants[0].image, size: 28, overlayContent: {
                            Text(profilePictureInitials(from: participants[0].name))
                                .foregroundStyle(.white, Color(.systemGray2))
                        })
                        .overlay(
                            Circle()
                                .stroke(.customBackgroundComponent, lineWidth: 2)
                        )
                        Spacer()
                    }
                }
                .zIndex(1)
                
                // top right
                VStack {
                    HStack {
                        Spacer()
                        ProfilePictureDisplay(image: participants[1].image, size: 28, overlayContent: {
                            Text(profilePictureInitials(from: participants[1].name))
                                .foregroundStyle(.white, Color(.systemGray))
                        })
                    }
                    Spacer()
                }
            }
            .frame(width: 40, height: 40)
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
    
    let participants = [
        ParticipantInfo(id: UUID().uuidString, name: "Alexandre", image: UIImage(named: "Alexandre")),
        ParticipantInfo(id: UUID().uuidString, name: "Josh", image: UIImage(named: "Josh"))
    ]
    
    CustomChatView(activity: activity, organizerInfo: participants[0], participants: .constant([participants[1]]))
        .environmentObject(ChatLogVM(activityID: "1"))
}

#Preview {
    let participant = ParticipantInfo(id: UUID().uuidString, name: "Alexandre", image: UIImage(named: "Alexandre"))
    
    CustomChatView(activity: Activity.mockSamples[0], organizerInfo: participant, participants: .constant([]))
        .environmentObject(ChatLogVM(activityID: "1"))
}
