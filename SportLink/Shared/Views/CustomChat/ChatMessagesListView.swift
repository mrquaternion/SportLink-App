//
//  ChatMessagesListView.swift
//  SportLink
//
//  Created by Codex on 2026-08-14.
//

import SwiftUI

struct ChatMessagesListView: View {
    private let messageSpacing: CGFloat = 6

    let messages: [ChatMessage]
    let participantLookup: [String: ParticipantInfo]
    let timestampRevealOffset: CGFloat
    let bottomAnchorID: String
    let renderModel: (Int) -> MessageRenderModel
    let onImageTapped: (UIImage) -> Void
    let onReply: (ChatMessage) -> Void
    
    var body: some View {
        LazyVStack(alignment: .trailing, spacing: messageSpacing) {
            ForEach(messages.indices, id: \.self) { index in
                let message = messages[index]
                let hasDifferentPreviousSender = index > messages.startIndex
                    && messages[index - 1].senderId != message.senderId
                
                ChatMessageContainerView(
                    message: message,
                    renderModel: renderModel(index),
                    participantLookup: participantLookup,
                    timestampRevealOffset: timestampRevealOffset,
                    onImageTapped: onImageTapped,
                    onReply: onReply
                )
                .padding(.top, hasDifferentPreviousSender ? messageSpacing : 0)
                .id(message.id ?? String(index))
            }
            
            Color.clear
                .frame(height: 1)
                .id(bottomAnchorID)
        }
    }
}

#Preview("Liste de messages") {
    let currentUserID = "current-user"
    let otherUserID = "other-user"
    let start = Date.now.addingTimeInterval(-300)
    let messages = [
        ChatMessage(
            senderId: otherUserID.toUserID,
            content: "Salut! Est-ce qu'on joue toujours ce soir?",
            timestamp: start,
            imageURL: nil,
            replyingTo: nil
        ),
        ChatMessage(
            senderId: otherUserID.toUserID,
            content: "La météo a l'air parfaite.",
            timestamp: start.addingTimeInterval(35),
            imageURL: nil,
            replyingTo: nil
        ),
        ChatMessage(
            senderId: currentUserID.toUserID,
            content: "Oui, absolument!",
            timestamp: start.addingTimeInterval(90),
            imageURL: nil,
            replyingTo: nil
        ),
        ChatMessage(
            senderId: currentUserID.toUserID,
            content: "Je vais être là vers 18 h 45.",
            timestamp: start.addingTimeInterval(125),
            imageURL: nil,
            replyingTo: nil
        ),
        ChatMessage(
            senderId: otherUserID.toUserID,
            content: "Parfait, à tantôt!",
            timestamp: start.addingTimeInterval(180),
            imageURL: nil,
            replyingTo: nil
        ),
    ]
    let participants = [
        otherUserID: ParticipantInfo(
            id: otherUserID,
            firstname: "Alexandre",
            lastname: "Tremblay",
            image: nil
        ),
    ]
    
    ScrollView {
        ChatMessagesListView(
            messages: messages,
            participantLookup: participants,
            timestampRevealOffset: 0,
            bottomAnchorID: "preview-bottom"
        ) { index in
            let message = messages[index]
            let previous = index > messages.startIndex ? messages[index - 1] : nil
            let next = messages.indices.contains(index + 1) ? messages[index + 1] : nil
            let isFromCurrentUser = message.senderId.value == currentUserID
            let startsGroup = previous?.senderId != message.senderId
            let endsGroup = next?.senderId != message.senderId
            
            return MessageRenderModel(
                isFromAuthUser: isFromCurrentUser,
                isReplyingToAuthUser: false,
                isFirstMessageInList: index == messages.startIndex,
                dateHeader: index == messages.startIndex ? message.timestamp : nil,
                showSenderName: !isFromCurrentUser && startsGroup,
                showAvatar: !isFromCurrentUser && endsGroup,
                showTimestamp: endsGroup
            )
        } onImageTapped: { _ in
        } onReply: { _ in }
        .padding(.horizontal)
    }
    .scrollIndicators(.hidden)
    .background(.customBackgroundSecond)
    .environmentObject(AppData())
}
