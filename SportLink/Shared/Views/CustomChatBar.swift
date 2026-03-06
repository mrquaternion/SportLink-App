//
//  CustomChatBar.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-24.
//

import SwiftUI

struct CustomChatBar: View {
    @EnvironmentObject var vm: ChatLogVM
    
    let activityID: String?
    @Binding var openPhotosPicker: Bool
    let participants: [ParticipantInfo]
    
    @FocusState private var isTyping: Bool
    
    var body: some View {
        VStack {
            HStack(alignment: .bottom) {
                /// Load image button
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
                        .background {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(Color.white.opacity(0.18)) // tint
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(
                                            Color.white.opacity(0.25),
                                            lineWidth: 1
                                        )
                                }
                                .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 6)
                        }
                }
                .tint(.primary)
                
                /// Text && images field
                ZStack(alignment: .bottom) {
                    VStack(spacing: 12) {
                        /// Images attachments
                        if !vm.attachments.isEmpty {
                            ImageAttachmentsView()
                        }
                        
                        /// Text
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
                    .background {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .overlay {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white.opacity(0.18)) // tint
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(
                                        Color.white.opacity(0.25),
                                        lineWidth: 1
                                    )
                            }
                            .shadow(color: .black.opacity(0.10), radius: 10, x: 0, y: 0)
                    }
                    
                    HStack {
                        Spacer()
                        
                        /// Send button
                        if !vm.isDraftPending {
                            Button {
                                Task { await vm.sendDraft(activityID: activityID, participants: participants.map { $0.id }) }
                            } label: {
                                Image(systemName: "arrow.up")
                                    .font(.callout.weight(.semibold))
                            }
                            .tint(.white)
                            .padding(6)
                            .background(.defaultColourPrimary, in: .circle)
                            .opacity(canSendMessage() ? 1 : 0)
                            .allowsHitTesting(canSendMessage())
                        } else {
                            ProgressView()
                        }
                    }
                    .padding(8)
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 60)
        .background(.customBackgroundSecond)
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

struct ImageAttachmentsView: View {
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
        openPhotosPicker: $openPhotosPicker,
        participants: []
    )
    .environmentObject(ChatLogVM(activityID: "1"))
}
