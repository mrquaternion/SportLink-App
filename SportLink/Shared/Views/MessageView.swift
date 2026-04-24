//
//  MessageView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-22.
//

import SwiftUI

struct MessageRenderModel {
    let isFromAuthUser: Bool
    let isFirstMessageInList: Bool
    let dateHeader: Date?
    let showSenderName: Bool
    let showAvatar: Bool
    let showTimestamp: Bool
}

struct MessageView: View {
    let message: ChatMessage
    let renderModel: MessageRenderModel
    let participants: [ParticipantInfo]
    let contentWidth: CGFloat
    
    var body: some View {
        VStack {
            if let date = renderModel.dateHeader {
                Text(date.formatted(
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
                .background(.secondary, in: .capsule)
            }
            
            HStack(alignment: .bottom) {
                /// If other user
                if !renderModel.isFromAuthUser {
                    ZStack {
                        if renderModel.showAvatar {
                            ProfilePictureDisplay(image: getSenderImage(message.senderId.value), size: 28, overlayContent: {
                                Text(getSenderInitials(message.senderId.value))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white, Color(.systemGray2))
                            })
                        }
                    }
                    .frame(width: 28)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        /// If should display username
                        if let fullname = getSenderName(message.senderId.value), renderModel.showSenderName {
                            Text(fullname.0.capitalized)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.primary)
                        }
                        
                        /// If should display timestamp
                        if renderModel.showTimestamp {
                            VStack(alignment: .leading, spacing: 2) {
                                messageContent(side: .left, isGrouped: !renderModel.showTimestamp)
                                
                                Text(message.timestamp.formatted(.dateTime.hour().minute()))
                                    .font(.caption)
                            }
                        } else {
                            messageContent(side: .left, isGrouped: !renderModel.showTimestamp)
                        }
                    }
                    
                    Spacer()
                    
                    /// If it's you
                } else {
                    Spacer()
                    
                    /// If should display timestamp
                    if renderModel.showTimestamp {
                        VStack(alignment: .trailing) {
                            messageContent(side: .right, isGrouped: !renderModel.showTimestamp)
                            
                            Text(message.timestamp.formatted(.dateTime.hour().minute()))
                                .font(.caption)
                        }
                    } else {
                        messageContent(side: .right, isGrouped: !renderModel.showTimestamp)
                    }
                }
            }
        }
        // .padding(.top, renderModel.isFirstMessageInList ? 42 : 0)
    }
    
    private enum BubbleSide { case left, right }
    
    @ViewBuilder
    private func messageContent(side: BubbleSide, isGrouped: Bool) -> some View {
        Group {
            if let raw = message.imageURL, let url = URL(string: raw), !raw.isEmpty {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty: ProgressView().frame(width: 180, height: 180)
                    case .success(let image):
                        image.resizable().scaledToFill().frame(width: 180, height: 180).clipped()
                    case .failure:
                        EmptyView()
                    @unknown default: EmptyView()
                    }
                }
                .clipShape(
                    isGrouped
                    ? AnyShape(RoundedRectangle(cornerRadius: 10))
                    : AnyShape(
                        UnevenRoundedRectangle(
                            cornerRadii: side == .left
                            ? .init(topLeading: 10, bottomTrailing: 10, topTrailing: 10)
                            : .init(topLeading: 10, bottomLeading: 10, topTrailing: 10)
                        )
                    )
                )
            } else {
                Text(message.content)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .fixedSize(horizontal: false, vertical: true)
                    .background(
                        side == .left ? Color(.darkGray) : .defaultColourSecondary,
                        in: isGrouped
                        ? AnyShape(RoundedRectangle(cornerRadius: 10))
                        : AnyShape(
                            UnevenRoundedRectangle(
                                cornerRadii: side == .left
                                ? .init(topLeading: 10, bottomTrailing: 10, topTrailing: 10)
                                : .init(topLeading: 10, bottomLeading: 10, topTrailing: 10)
                            )
                        )
                    )
                    .frame(
                        maxWidth: contentWidth * 0.5,
                        alignment: side == .left ? .leading : .trailing
                    )
                    
            }
        }
    }
    
    private func getSenderImage(_ senderId: String) -> UIImage? {
        guard let senderInfo = participants.first(where: { $0.id == senderId }) else {
            return nil
        }
        return senderInfo.image
    }
    
    private func getSenderName(_ senderId: String) -> (String, String)? {
        guard let senderInfo = participants.first(where: { $0.id == senderId }) else {
            return nil
        }
        return (senderInfo.firstname, senderInfo.lastname)
    }

    private func getSenderInitials(_ senderId: String) -> String {
        guard let senderName = getSenderName(senderId) else {
            return "?"
        }

        let initials = profilePictureInitials(
            firstname: senderName.0,
            lastname: senderName.1
        )
            
        return initials.isEmpty ? "?" : initials
    }
}

#Preview {
    GeometryReader { geometry in
        MessageView(
            message: ChatMessage(
                senderId: UserID(value: "123"),
                content: "Hello preview message",
                timestamp: .now,
                imageURL: nil
            ),
            renderModel: MessageRenderModel(
                isFromAuthUser: false,
                isFirstMessageInList: true,
                dateHeader: Date(),
                showSenderName: true,
                showAvatar: true,
                showTimestamp: true
            ),
            participants: [],
            contentWidth: 200
        )
    }
}
