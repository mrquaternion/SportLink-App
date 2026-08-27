//
//  CustomChatBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-24.
//

import SwiftUI
import NukeUI

struct CustomChatBar: View {
    @EnvironmentObject var vm: ChatLogVM
    
    let activityID: String?
    @Binding var replyingTo: ReplyInfo?
    @Binding var openPhotosPicker: Bool
    let participants: [ParticipantInfo]
    
    @FocusState private var isTyping: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            if let replyingTo {
                replyPreview(replyingTo)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(alignment: .bottom) {
                // load image button
                loadImageButton()
                
                // text & images field
                ZStack(alignment: .bottom) {
                    VStack(spacing: 12) {
                        // images attachments
                        if !vm.attachments.isEmpty {
                            ImageAttachmentsView()
                        }
                        
                        // text
                        TextField("", text: $vm.draft, axis: .vertical)
                            .focused($isTyping)
                            .placeholder(when: vm.draft.isEmpty) {
                                Text("write_a_message".localizedFirstCapitalized)
                                    .foregroundStyle(.secondary)
                            }
                            .lineLimit(isTyping ? (1...7) : (1...1))
                            .tint(.defaultColourPrimary)
                            .padding(.trailing, 16 + 8 + 16)
                    }
                    .padding(.leading, 12)
                    .padding(.vertical, 10)
                    .glassEffect(.clear, in: .rect(cornerRadius: 20))
                    
                    // send button
                    HStack {
                        Spacer()

                        if !vm.isDraftPending { sendButton() }
                        else { ProgressView() }
                    }
                    .padding(8)
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 60)
        .animation(.easeOut(duration: 0.2), value: replyingTo?.messageId)
        .onChange(of: replyingTo?.messageId) { _, replyID in
            guard replyID != nil else { return }
            
            openPhotosPicker = false
            isTyping = true
        }
    }

    @ViewBuilder
    private func replyPreview(_ reply: ReplyInfo) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 1)
                .fill(.defaultColourPrimary)
                .frame(width: 3, height: 40)

            if let imageURL = reply.imageURL, let url = URL(string: imageURL) {
                LazyImage(url: url) { state in
                    if let image = state.image {
                        image
                            .resizable()
                            .scaledToFill()
                    } else if state.error != nil {
                        Image(systemName: "photo.badge.exclamationmark")
                            .foregroundStyle(.secondary)
                    } else {
                        ProgressView()
                    }
                }
                .onDisappear(nil)
                .frame(width: 40, height: 40)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(senderName(for: reply.senderId))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.defaultColourPrimary)

                Label(replyPreviewText(for: reply), systemImage: reply.imageURL == nil ? "text.alignleft" : "photo")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            Button {
                replyingTo = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 32, height: 32)
            }
            .foregroundStyle(.primary)
            .accessibilityLabel("cancel".localizedFirstCapitalized)
        }
        .padding(.leading, 10)
        .padding(.vertical, 7)
        .padding(.trailing, 4)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func senderName(for senderID: UserID) -> String {
        guard let participant = participants.first(where: { $0.id == senderID.value }) else {
            return "replying_to".localizedFirstCapitalized
        }

        return [participant.firstname, participant.lastname]
            .joined(separator: " ")
    }

    private func replyPreviewText(for reply: ReplyInfo) -> String {
        if reply.imageURL != nil {
            return "photo".localizedFirstCapitalized
        }

        let content = reply.content?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return content.isEmpty ? "message".localizedFirstCapitalized : content
    }
    
    @ViewBuilder
    private func loadImageButton() -> some View {
        Button {
            isTyping = false
            DispatchQueue.main.async {
                withAnimation(.none) {
                    openPhotosPicker.toggle()
                }
            }
        } label: {
            Image(systemName: "photo.on.rectangle")
                .font(.title3)
                .padding(10)
                .clipShape(.buttonBorder)
                .glassEffect(.clear.interactive())
        }
        .tint(.primary)
    }
    
    @ViewBuilder
    private func sendButton() -> some View {
        Button {
            Task {
                let result = await vm.sendDraft(
                    activityID: activityID,
                    participants: participants.map({ $0.id }),
                    replyingTo: replyingTo
                )
                
                if case .success = result {
                    replyingTo = nil
                }
            }
        } label: {
            Image(systemName: "arrow.up")
                .font(.callout.weight(.semibold))
        }
        .tint(.white)
        .padding(6)
        .background(.defaultColourPrimary, in: .circle)
        .opacity(canSendMessage() ? 1 : 0)
        .allowsHitTesting(canSendMessage())
    }
    
    private func canSendMessage() -> Bool {
        let hasText = !vm.draft
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .isEmpty
        
        let hasSendableAttachment = vm.attachments.contains {
            if case .finished = $0.imageStatus {
                return true
            }
            return false
        }
        
        return hasText || hasSendableAttachment
    }
}

fileprivate struct ImageAttachmentsView: View {
    @EnvironmentObject var vm: ChatLogVM
    
    var body: some View {
        VStack {
            ScrollView(.horizontal) {
                LazyHStack {
                    ForEach(Array(vm.attachments.enumerated()), id: \.offset) { pair in
                        let idx = pair.offset
                        imageAttachment(at: idx)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .frame(maxHeight: 100)
            
            Rectangle()
                .fill(.tertiary)
                .frame(height: 1)
        }
        .padding(.trailing, 12)
    }
    
    private func imageAttachment(at index: Int) -> some View {
        let attachment = vm.attachments[index]
        
        return Group {
            switch attachment.imageStatus {
            case .finished(let uiImage):
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    
                    Image(systemName: "xmark")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 8)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(.gray, in: .circle)
                        .padding([.top, .trailing], 4)
                        .contentShape(.circle)
                        .onTapGesture {
                            vm.attachments.remove(at: index)
                            vm.selection.remove(at: index)
                        }
                }
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
            default:
                ProgressView()
            }
        }
        .task {
            await attachment.loadImage()
        }
    }
}

#Preview {
    @Previewable @State var openPhotosPicker = false
    
    CustomChatBar(
        activityID: "1",
        replyingTo: .constant(nil),
        openPhotosPicker: $openPhotosPicker,
        participants: []
    )
    .environmentObject(ChatLogVM(activityID: "1"))
}
