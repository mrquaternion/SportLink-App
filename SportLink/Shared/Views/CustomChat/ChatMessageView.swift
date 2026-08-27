//
//  ChatMessageView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-13.
//

import SwiftUI
import CoreTransferable
import UniformTypeIdentifiers
import NukeUI

struct ChatMessageView: View {
    @Environment(\.openURL) var openURL
    
    let message: ChatMessage
    let renderModel: MessageRenderModel
    let participantLookup: [String: ParticipantInfo]
    var timestampRevealOffset: CGFloat = 0
    let onImageTapped: (UIImage) -> Void
    let onReply: (ChatMessage) -> Void

    @State private var replyBubbleSize: CGSize = .zero
    @State private var messageBubbleSize: CGSize = .zero

    private let replyBubbleWidth: CGFloat = 250

    private var isReplyToOwnMessage: Bool {
        message.replyingTo?.senderId == message.senderId
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            Text(message.timestamp.formatted(.dateTime.hour().minute()))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .opacity(timestampRevealOffset / 64)
                .accessibilityHidden(timestampRevealOffset == 0)
            
            messageRow
                .padding(.leading, timestampRevealOffset)
                .offset(x: -timestampRevealOffset)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var messageRow: some View {
        HStack(alignment: .bottom) {
            if !renderModel.isFromAuthUser { // if other user
                if renderModel.showAvatar {
                    ProfilePictureDisplay(
                        image: senderImage(message.senderId.value),
                        remoteURL: senderImageURL(message.senderId.value),
                        size: 28,
                        overlayContent: {
                            Text(senderInitials(message.senderId.value))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white, Color(.systemGray2))
                        }
                    )
                } else {
                    Color.clear
                        .frame(width: 28, height: 28)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    if let fullname = senderName(message.senderId.value), renderModel.showSenderName {
                        Text(fullname.0.capitalized)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    
                    if let reply = message.replyingTo {
                        messageReplyingTo(reply)
                    }
                    
                    HStack(spacing: 0) {
                        messageContent(side: .left, isGrouped: !renderModel.showTimestamp)

                        Spacer(minLength: 8)
                         
                        replyCurveConnector(isFromAuthUser: true)
                    }
                    .frame(width: replyBubbleWidth)
                }
                
                Spacer()
            } else { // if current user
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    if let reply = message.replyingTo {
                        messageReplyingTo(reply)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    HStack(spacing: 8) {
                        replyCurveConnector(isFromAuthUser: false)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        messageContent(side: .right, isGrouped: !renderModel.showTimestamp)
                    }
                }
            }
        }
    }
    
    private var leftoverWidth: CGFloat {
        guard message.replyingTo != nil else { return 0 }
        return max(replyBubbleSize.width - messageBubbleSize.width, 0)
    }

    private var connectorHeight: CGFloat {
        guard message.replyingTo != nil else { return 0 }
        return messageBubbleSize.height / 2
    }

    @ViewBuilder
    private func replyCurveConnector(isFromAuthUser: Bool) -> some View {
        if message.replyingTo != nil {
            ReplyCurveConnector(isFromAuthUser: isFromAuthUser)
                .frame(
                    width: max(leftoverWidth * 0.5, 0),
                    height: max(connectorHeight, 0)
                )
        }
    }
    
    @ViewBuilder
    private func messageContent(side: BubbleSide, isGrouped: Bool) -> some View {
        Group {
            if let raw = message.imageURL, let url = URL(string: raw), !raw.isEmpty { // if image
                ImageMessageView(
                    url: url,
                    alignment: side,
                    isGrouped: isGrouped,
                    caption: message.content,
                    onImageTapped: onImageTapped
                ) {
                    onReply(message)
                }
            } else { // if text
                TextMessageView(
                    message: message,
                    alignment: side,
                    isGrouped: isGrouped
                ) {
                    onReply(message)
                }
            }
        }
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { size in
            messageBubbleSize = size
        }
    }
    
    private func messageReplyingTo(_ reply: ReplyInfo) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: .zero) {
                if let fullname = senderName(reply.senderId.value), !renderModel.isReplyingToAuthUser {
                    Text(fullname.0.capitalized)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                
                if let content = reply.content?.trimmingCharacters(in: .whitespacesAndNewlines), !content.isEmpty {
                    Text(content)
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                
                if let imageURL = reply.imageURL {
                    LazyImage(url: URL(string: imageURL)) { state in
                        if let image = state.image {
                            image.resizable().scaledToFill()
                        } else if state.error != nil {
                            Image(systemName: "photo.badge.exclamationmark")
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(.quaternary)
                        } else {
                            ProgressView()
                        }
                    }
                    .onDisappear(nil)
                    .frame(width: 80, height: 80)
                    .clipShape(.rect(cornerRadius: 10))
                    .padding(.top, isReplyToOwnMessage ? 0 : 4)
                }
            }
            
            Spacer()
        }
        .padding(8)
        .frame(width: replyBubbleWidth)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.clear)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(renderModel.isReplyingToAuthUser ? .defaultColourPrimary : .gray, lineWidth: 2)
                }
        )
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { size in
            replyBubbleSize = size
        }
    }
    
    private func senderImage(_ senderId: String) -> UIImage? {
        guard let senderInfo = participantLookup[senderId] else { return nil }
        return senderInfo.image
    }

    private func senderImageURL(_ senderId: String) -> URL? {
        participantLookup[senderId]?.imageURL
    }

    private func senderName(_ senderId: String) -> (String, String)? {
        guard let senderInfo = participantLookup[senderId] else { return nil }
        return (senderInfo.firstname, senderInfo.lastname)
    }
    
    private func senderInitials(_ senderId: String) -> String {
        guard let senderName = senderName(senderId) else { return "?" }
        let initials = profilePictureInitials(firstname: senderName.0, lastname: senderName.1)
        return initials.isEmpty ? "?" : initials
    }
}

#Preview("Reply to another participant") {
    let currentUserID = "current-user"
    let otherUserID = "other-user"

    ChatMessageView(
        message: ChatMessage(
            senderId: currentUserID.toUserID,
            content: "Je suis partant.",
            timestamp: .now,
            imageURL: nil,
            replyingTo: ReplyInfo(
                messageId: "original-message",
                senderId: otherUserID.toUserID,
                content: "On joue samedi matin?",
                imageURL: nil
            )
        ),
        renderModel: MessageRenderModel(
            isFromAuthUser: true,
            isReplyingToAuthUser: false,
            isFirstMessageInList: true,
            dateHeader: nil,
            showSenderName: false,
            showAvatar: false,
            showTimestamp: true
        ),
        participantLookup: [
            currentUserID: ParticipantInfo(id: currentUserID, firstname: "Mathias", lastname: "La Rochelle", image: nil),
            otherUserID: ParticipantInfo(id: otherUserID, firstname: "Alexandre", lastname: "Tremblay", image: nil)
        ],
        onImageTapped: { _ in },
        onReply: { _ in }
    )
    .padding()
    .background(.customBackgroundSecond)
}

#Preview("Reply to image") {
    let currentUserID = "current-user"
    let otherUserID = "other-user"

    ChatMessageView(
        message: ChatMessage(
            senderId: currentUserID.toUserID,
            content: "Belle photo!",
            timestamp: .now,
            imageURL: nil,
            replyingTo: ReplyInfo(
                messageId: "original-image",
                senderId: otherUserID.toUserID,
                content: nil,
                imageURL: "https://picsum.photos/160"
            )
        ),
        renderModel: MessageRenderModel(
            isFromAuthUser: true,
            isReplyingToAuthUser: false,
            isFirstMessageInList: true,
            dateHeader: nil,
            showSenderName: false,
            showAvatar: false,
            showTimestamp: true
        ),
        participantLookup: [
            currentUserID: ParticipantInfo(id: currentUserID, firstname: "Mathias", lastname: "La Rochelle", image: nil),
            otherUserID: ParticipantInfo(id: otherUserID, firstname: "Alexandre", lastname: "Tremblay", image: nil)
        ],
        onImageTapped: { _ in },
        onReply: { _ in }
    )
    .padding()
    .background(.customBackgroundSecond)
}

#Preview("Reply to own image") {
    let currentUserID = "current-user"

    ChatMessageView(
        message: ChatMessage(
            senderId: currentUserID.toUserID,
            content: "Je l'avais prise hier. C'était vraiment beau.",
            timestamp: .now,
            imageURL: nil,
            replyingTo: ReplyInfo(
                messageId: "own-image",
                senderId: currentUserID.toUserID,
                content: nil,
                imageURL: "https://picsum.photos/160"
            )
        ),
        renderModel: MessageRenderModel(
            isFromAuthUser: true,
            isReplyingToAuthUser: true,
            isFirstMessageInList: true,
            dateHeader: nil,
            showSenderName: false,
            showAvatar: false,
            showTimestamp: true
        ),
        participantLookup: [
            currentUserID: ParticipantInfo(id: currentUserID, firstname: "Mathias", lastname: "La Rochelle", image: nil)
        ],
        onImageTapped: { _ in },
        onReply: { _ in }
    )
    .padding()
    .background(.customBackgroundSecond)
}

#Preview("Other user replies to my image") {
    let currentUserID = "current-user"
    let otherUserID = "other-user"

    ChatMessageView(
        message: ChatMessage(
            senderId: otherUserID.toUserID,
            content: "Très belle prise!",
            timestamp: .now,
            imageURL: nil,
            replyingTo: ReplyInfo(
                messageId: "my-image",
                senderId: currentUserID.toUserID,
                content: "",
                imageURL: "https://picsum.photos/160"
            )
        ),
        renderModel: MessageRenderModel(
            isFromAuthUser: false,
            isReplyingToAuthUser: true,
            isFirstMessageInList: true,
            dateHeader: nil,
            showSenderName: true,
            showAvatar: true,
            showTimestamp: true
        ),
        participantLookup: [
            currentUserID: ParticipantInfo(id: currentUserID, firstname: "Mathias", lastname: "La Rochelle", image: nil),
            otherUserID: ParticipantInfo(id: otherUserID, firstname: "Alexandre", lastname: "Tremblay", image: nil)
        ],
        onImageTapped: { _ in },
        onReply: { _ in }
    )
    .padding()
    .background(.customBackgroundSecond)
}

struct ReplyCurveShape: Shape {
    var isFromAuthUser: Bool
    var curveRadius: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()

        if isFromAuthUser {
            // curve hooks from the right (bubble side) toward the left
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - curveRadius))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - curveRadius, y: rect.maxY),
                control: CGPoint(x: rect.maxX, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            // curve hooks from the left (bubble side) toward the right
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - curveRadius))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX + curveRadius, y: rect.maxY),
                control: CGPoint(x: rect.minX, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }

        return path
    }
}

struct ReplyCurveConnector: View {
    var isFromAuthUser: Bool
    var color: Color = .secondary
    var lineWidth: CGFloat = 1.5
    var curveRadius: CGFloat = 10

    var body: some View {
        ReplyCurveShape(isFromAuthUser: isFromAuthUser, curveRadius: curveRadius)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
    }
}
