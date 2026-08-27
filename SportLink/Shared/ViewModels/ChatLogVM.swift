//
//  ChatLogVM.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-17.
//

import PhotosUI
import SwiftUI
import FirebaseFirestore
import FirebaseStorage

@MainActor
final class ChatLogVM: ObservableObject {
    
    // MARK: from Apple's official demo
    @MainActor final class ImageAttachment: ObservableObject, Identifiable {
        enum Status {
            case loading
            case finished(UIImage)
            case failed(Error)
            var isFailed: Bool {
                return switch self {
                case .failed: true
                default: false
                }
            }
        }
        
        enum LoadingError: Error {
            case contentTypeNotSupported
        }
        
        private let pickerItem: PhotosPickerItem
        
        @Published var imageStatus: Status?
        
        @Published var imageDescription: String = ""
        
        nonisolated var id: String {
            pickerItem.identifier
        }
        
        init(_ pickerItem: PhotosPickerItem) {
            self.pickerItem = pickerItem
        }
        
        func loadImage() async {
            guard imageStatus == nil || imageStatus?.isFailed == true else {
                return
            }
            
            imageStatus = .loading
            
            do {
                if let data = try await pickerItem.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    imageStatus = .finished(uiImage)
                } else {
                    throw LoadingError.contentTypeNotSupported
                }
            } catch {
                imageStatus = .failed(error)
            }
        }
    }
    
    @Published var selection = [PhotosPickerItem]() {
        didSet {
            let newAttachments = selection.map { item in
                attachmentByIdentifier[item.identifier] ?? ImageAttachment(item)
            }
            
            let newAttachmentByIdentifier = newAttachments.reduce(into: [:]) { partialResult, attachment in
                partialResult[attachment.id] = attachment
            }
            
            attachments = newAttachments
            attachmentByIdentifier = newAttachmentByIdentifier
        }
    }
    
    @Published var attachments = [ImageAttachment]()
    
    private var attachmentByIdentifier = [String: ImageAttachment]()
    
    @Published var draft: String = ""
    @Published var scrollToBottom = 0
    
    @Published var chatMessages = [ChatMessage]()
    
    @Published var unreadCount: Int = 0
    @Published var lastMessageText: String = ""
    @Published var lastMessageAt: Date?
    
    @Published var isDraftPending = false
    
    private var messagesListener: ListenerRegistration?
    private var userMessagesInfoListener: ListenerRegistration?
    private var activityListener: ListenerRegistration?
    
    init(activityID: String) {
        fetchMessagesContent(activityID)
    }
    
    deinit {
        messagesListener?.remove()
        userMessagesInfoListener?.remove()
    }
    
    private func fetchMessagesContent(_ aid: String) {
        do {
            let uid = try AuthenticationManager.shared.getAuthenticatedUserResult().uid
            
            addMessagesListener(aid: aid)
            addUserMessagesInfoListener(aid: aid, uid: uid)
            addActivityListener(aid: aid)
        } catch {
            print(error)
        }
    }
    
    private func addMessagesListener(aid: String) {
        let messagesRef = Firestore.firestore()
            .collection("activities").document(aid)
            .collection("messages")
            .order(by: "timestamp")
        
        messagesListener = messagesRef.addSnapshotListener { [weak self] snapshot, error in
            guard let self = self else { return }
            
            if let error {
                print("Fetch messages error: \(error)")
                return
            }
            
            guard let snapshot = snapshot else { return }
            
            for change in snapshot.documentChanges {
                do {
                    let message = try change.document.data(as: ChatMessage.self)
                    
                    switch change.type {
                    case .added:
                        self.chatMessages.insert(message, at: Int(change.newIndex))
                    case .modified:
                        self.chatMessages[Int(change.oldIndex)] = message
                    case .removed:
                        self.chatMessages.remove(at: Int(change.oldIndex))
                    }
                } catch {
                    print("Decoding of Firestore messages failed: \(error)")
                }
            }
        }
    }
    
    private func addUserMessagesInfoListener(aid: String, uid: String) {
        let userRef = Firestore.firestore()
            .collection("activities").document(aid)
            .collection("participants").document(uid)
        
        userMessagesInfoListener = userRef.addSnapshotListener { [weak self] snap, err in
            guard let self else { return }
            if let err { print(err); return }
            let data = snap?.data() ?? [:]
            self.unreadCount = data["unreadCount"] as? Int ?? 0
        }
    }
    
    private func addActivityListener(aid: String) {
        let ref = Firestore.firestore().collection("activities").document(aid)
        activityListener = ref.addSnapshotListener { [weak self] snap, err in
            guard let self else { return }
            if let err { print(err); return }
            let data = snap?.data() ?? [:]
            self.lastMessageText = data["lastMessageText"] as? String ?? ""
            self.lastMessageAt = (data["lastMessageAt"] as? Timestamp)?.dateValue()
        }
    }
    
    private func resetDraftAndAttachments() {
        self.draft = ""
        self.attachments = []
        self.selection = []
        self.attachmentByIdentifier = [:]
    }
    
    func sendDraft(activityID: String?, participants: [String], replyingTo: ReplyInfo?) async -> Result<Void, Error> {
        let textContent = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !textContent.isEmpty || !attachments.isEmpty else {
            // no message to send
            return .failure(MessageError.emptyDraft)
        }
        guard let activityID = activityID else {
            // require a valid activity ID
            return .failure(MessageError.noActivityID)
        }
        
        do {
            isDraftPending = true
            defer {
                isDraftPending = false
                resetDraftAndAttachments()
                self.scrollToBottom += 1
            }
            
            await Task.yield()
            
            let userID = try AuthenticationManager.shared.getAuthenticatedUserResult().uid
            
            var totalMessages = 0
            if attachments.isEmpty {
                try addMessageDocument(activityID, userID: userID, content: textContent, replyingTo: replyingTo)
                totalMessages = 1
            } else {
                totalMessages = try await addImageAttachments(
                    activityID: activityID,
                    userID: userID,
                    content: textContent,
                    replyingTo: replyingTo
                )
                
                if totalMessages == 0 {
                    if textContent.isEmpty {
                        throw MessageError.invalidAttachment
                    }
                    try addMessageDocument(activityID, userID: userID, content: textContent, replyingTo: replyingTo)
                    totalMessages = 1
                }
            }
            
            let latestPreview = textContent.isEmpty ? "Someone sent an attachment" : textContent
            
            try await updateActivityInfo(for: activityID, preview: latestPreview)
            
            let participantsWithoutAuthUser = participants.filter({ $0 != userID })
            try await updateUnreadCount(activityID, participants: participantsWithoutAuthUser, count: totalMessages)
            
            return .success(())
        } catch {
            print("Failed to send message: \(error)")
            return .failure(error)
        }
    }
    
    private func addMessageDocument(_ activityID: String, userID: String, content: String, replyingTo: ReplyInfo?) throws {
        let messagesRef = Firestore.firestore()
            .collection("activities").document(activityID)
            .collection("messages")
        
        let newMessageRef = messagesRef.document()
        
        let message = ChatMessage(
            senderId: userID.toUserID,
            content: content,
            timestamp: .now,
            imageURL: nil,
            replyingTo: replyingTo
        )
        
        try newMessageRef.setData(from: message)
    }
    
    private func addImageAttachments(
        activityID: String,
        userID: String,
        content: String,
        replyingTo: ReplyInfo?
    ) async throws -> Int {
        let db = Firestore.firestore()
        let storage = Storage.storage()
        var sentMessageCount = 0
        
        for attachment in self.attachments {
            guard case .finished(let uiImage) = attachment.imageStatus,
                  let data = uiImage.jpegData(compressionQuality: 0.8) else { continue }
            
            let fileID = UUID().uuidString
            let path = "activities/\(activityID)/messages/\(fileID).jpg"
            let ref = storage.reference(withPath: path)
            
            let meta = StorageMetadata()
            meta.contentType = "image/jpeg"
            
            _ = try await ref.putDataAsync(data, metadata: meta)
            let downloadURL = try await ref.downloadURL()
            
            let messageRef = db
                .collection("activities").document(activityID)
                .collection("messages").document()
            
            let msg = ChatMessage(
                senderId: userID.toUserID,
                content: sentMessageCount == 0 ? content : "",
                timestamp: .now,
                imageURL: downloadURL.absoluteString,
                replyingTo: sentMessageCount == 0 ? replyingTo : nil
            )
            
            try messageRef.setData(from: msg)
            sentMessageCount += 1
        }
        
        return sentMessageCount
    }
    
    private func updateUnreadCount(_ activityID: String, participants: [String], count: Int) async throws {
        let db = Firestore.firestore()
        let batch = db.batch()
        
        for userID in participants {
            let participantRef = db
                .collection("activities").document(activityID)
                .collection("participants").document(userID)
            
            batch.setData([
                "userId": userID,
                "unreadCount": FieldValue.increment(Int64(count)),
                "lastReadAt": FieldValue.serverTimestamp()
            ], forDocument: participantRef, merge: true)
        }
        
        try await batch.commit()
    }
    
    func hasReadMessages(for activityID: String?) async {
        guard let activityID = activityID else { return } // require a valid activity ID
        
        do {
            let userID = try AuthenticationManager.shared.getAuthenticatedUserResult().uid
            
            try await Firestore.firestore()
                .collection("activities").document(activityID)
                .collection("participants").document(userID)
                .setData([
                    "userId": userID,
                    "unreadCount": 0,
                    "lastReadAt": FieldValue.serverTimestamp()
                ], merge: true)
        } catch {
            print("Unable to update uesr's read count: \(error)")
        }
    }
    
    private func updateActivityInfo(for activityID: String, preview: String) async throws {
        try await Firestore.firestore()
            .collection("activities")
            .document(activityID)
            .updateData([
                "lastMessageText": preview,
                "lastMessageAt": FieldValue.serverTimestamp()
            ])
    }
}

enum MessageError: Error {
    case noActivityID
    case emptyDraft
    case invalidAttachment
}

private extension PhotosPickerItem {
    var identifier: String {
        guard let identifier = itemIdentifier else {
            fatalError("The photos picker lacks a photo library.")
        }
        return identifier
    }
}
