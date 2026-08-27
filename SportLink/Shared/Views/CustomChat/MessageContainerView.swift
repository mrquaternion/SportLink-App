//
//  ChatMessageContainerView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-22.
//

import SwiftUI

enum BubbleSide { case left, right }

struct ChatMessageContainerView: View {
    
    let message: ChatMessage
    let renderModel: MessageRenderModel
    let participantLookup: [String: ParticipantInfo]
    var timestampRevealOffset: CGFloat = 0
    let onImageTapped: (UIImage) -> Void
    let onReply: (ChatMessage) -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            if let date = renderModel.dateHeader {
                dateCapsule(date)
            }
            
            ChatMessageView(
                message: message,
                renderModel: renderModel,
                participantLookup: participantLookup,
                timestampRevealOffset: timestampRevealOffset,
                onImageTapped: onImageTapped,
                onReply: onReply
            )
        }
    }
    
    @ViewBuilder
    private func dateCapsule(_ date: Date) -> some View {
        Text(
            date.formatted(
                Date.FormatStyle()
                    .month(.abbreviated)
                    .day()
            )
            .capitalized
        )
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.defaultColourPrimary, in: .capsule)
    }
}

#Preview {
    GeometryReader { geometry in
        ChatMessageContainerView(
            message: ChatMessage(
                senderId: UserID(value: "123"),
                content: "Hello preview message",
                timestamp: .now,
                imageURL: nil,
                replyingTo: nil
            ),
            renderModel: MessageRenderModel(
                isFromAuthUser: false,
                isReplyingToAuthUser: false,
                isFirstMessageInList: true,
                dateHeader: Date(),
                showSenderName: true,
                showAvatar: true,
                showTimestamp: true
            ),
            participantLookup: [:],
            onImageTapped: { _ in },
            onReply: { _ in }
        )
        .environmentObject(AppData())
    }
}
