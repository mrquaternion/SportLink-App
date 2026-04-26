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
    @EnvironmentObject var appData: AppData
    @Environment(\.openURL) var openURL
    
    let message: ChatMessage
    let renderModel: MessageRenderModel
    let participants: [ParticipantInfo]
    let contentWidth: CGFloat
    
    var body: some View {
        VStack(spacing: 12) {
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
                .background(.defaultColourSecondary, in: .capsule)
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
                } else { /// If it's you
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
                        image.resizable().scaledToFill().frame(width: 180)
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
                .contextMenu {
                    Button {
                        Task {
                            await copyImageToPasteboard(from: url)
                        }
                    } label: {
                        Label("copy".localizedFirstCapitalized, systemImage: "doc.on.doc")
                    }
                }
            } else {
                Group {
                    let segments = parseSegments(message.content)
                    let content = buildAttributedString(from: segments)
                    
                    Text(content)
                        .foregroundStyle(.white)
                        .environment(\.openURL, OpenURLAction { url in
                            guard let requestedActivityId = DeepLinksHelper.extractActivityID(from: url) else {
                                print("Invalid deep link or universal link.")
                                return .systemAction
                            }
                                
                            print("Is a deep link or universal link of this app.")
                            appData.openActivityFromDeepLink(requestedActivityId)
                            
                            return .handled
                        })
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .fixedSize(horizontal: false, vertical: true)
                .background(
                    side == .left ? Color(.darkGray) : Color(.lightGray).opacity(0.7),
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
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = message.content
                    } label: {
                        Label("copy".localizedFirstCapitalized, systemImage: "doc.on.doc")
                    }
                    
                    ShareLink("share".localizedFirstCapitalized, item: message.content, preview: SharePreview("", image: Image("app-icon")))
                }
            }
        }
    }
    
    private func getSenderImage(_ senderId: String) -> UIImage? {
        guard let senderInfo = participants.first(where: { $0.id == senderId }) else {
            return nil
        }
        return senderInfo.image
    }
    
    @MainActor
    private func copyImageToPasteboard(from url: URL) async {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let uiImage = UIImage(data: data) {
                UIPasteboard.general.image = uiImage
                return
            }
        } catch {
            print("Failed to copy image from URL: \(error)")
        }
    }
    
    private enum MessageSegment {
        case text(String)
        case url(URL)
        case address(String, components: [NSTextCheckingKey: String])
    }
    
    // source: https://nshipster.com/nsdatadetector/
    private func parseSegments(_ string: String) -> [MessageSegment] {
        guard let detector = try? NSDataDetector(types: (NSTextCheckingResult.CheckingType.link.rawValue | NSTextCheckingResult.CheckingType.address.rawValue)) else {
            return [.text(string)]
        }
        
        let range = NSRange(string.startIndex..<string.endIndex, in: string)
        let matches = detector.matches(in: string, options: [], range: range)
        
        var segments: [MessageSegment] = []
        var lastIndex = string.startIndex
        
        for match in matches {
            guard let matchRange = Range(match.range, in: string) else { continue }
            
            // text before this match
            if lastIndex < matchRange.lowerBound {
                segments.append(.text(String(string[lastIndex..<matchRange.lowerBound])))
            }
            
            switch match.resultType {
            case .link:
                if let url = match.url {
                    segments.append(.url(url))
                }
            case .address:
                let raw = String(string[matchRange])
                let components = match.components ?? [:]
                segments.append(.address(raw, components: components))
            default:
                segments.append(.text(String(string[matchRange])))
            }
            
            lastIndex = matchRange.upperBound
        }
        
        // remaining text after last match
        if lastIndex < string.endIndex {
            segments.append(.text(String(string[lastIndex...])))
        }
        
        return segments.isEmpty ? [.text(string)] : segments
    }
    
    private func buildAttributedString(from segments: [MessageSegment]) -> AttributedString {
        var result = AttributedString()
        
        for segment in segments {
            switch segment {
            case .text(let t):
                result += AttributedString(t)
                
            case .url(let url):
                var part = AttributedString(url.absoluteString)
                part.link = url
                part.underlineStyle = .single
                part.foregroundColor = .white
                result += part
                
            case .address(let raw, _):
                var part = AttributedString(raw)
                let encoded = raw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let mapURL = URL(string: "maps://?q=\(encoded)") {
                    part.link = mapURL
                    part.underlineStyle = .single
                    part.foregroundColor = .white
                    
                }
                result += part
            }
        }
        
        return result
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
        .environmentObject(AppData())
    }
}
