//
//  ImageMessageView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-13.
//

import SwiftUI
import NukeUI

struct ImageMessageView: View {
    let url: URL
    let alignment: BubbleSide
    let isGrouped: Bool
    let caption: String
    let onImageTapped: (UIImage) -> Void
    let reply: () -> Void
    
    @State private var shareableImage: ShareableImage?
    @State private var currentTempDirectory: URL?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LazyImage(url: url) { state in
                if let image = state.image {
                    image.resizable().scaledToFill().frame(width: 200)
                } else if state.error != nil {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                        .frame(width: 200, height: 200)
                        .background(.quaternary)
                } else {
                    ProgressView().frame(width: 200, height: 200)
                }
            }
            .onDisappear(nil)
            
            if !caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(caption)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(width: 200, alignment: .leading)
            }
        }
        .background(alignment == .left ? Color(.darkGray) : Color(.lightGray).opacity(0.7))
        .clipShape(
            isGrouped
            ? AnyShape(RoundedRectangle(cornerRadius: 10))
            : AnyShape(
                UnevenRoundedRectangle(
                    cornerRadii: alignment == .left
                    ? .init(topLeading: 10, bottomTrailing: 10, topTrailing: 10)
                    : .init(topLeading: 10, bottomLeading: 10, topTrailing: 10)
                )
            )
        )
        .onTapGesture {
            guard let image = shareableImage?.uiImage else { return }
            onImageTapped(image)
        }
        .contextMenu {
            Button {
                Task { await copyImageToPasteboard() }
            } label: {
                Label("copy".localizedFirstCapitalized, systemImage: "doc.on.doc")
            }
            
            if let shareableImage {
                ShareLink(
                    item: shareableImage,
                    preview: SharePreview(shareableImage.formattedFileSize, image: shareableImage.image)
                ) {
                    Label("share".localizedFirstCapitalized, systemImage: "square.and.arrow.up")
                }
            } else {
                ProgressView()
            }
            
            Button {
                reply()
            } label: {
                Label("reply".localizedFirstCapitalized, systemImage: "arrowshape.turn.up.left")
            }
        }
        .task(id: url) {
            await loadShareableImage(from: url)
        }
    }
    
    @MainActor
    private func copyImageToPasteboard() async {
        guard let fileURL = shareableImage?.fileURL,
              let data = try? Data(contentsOf: fileURL),
              let uiImage = UIImage(data: data) else { return }
        UIPasteboard.general.image = uiImage
    }
    
    @MainActor
    private func loadShareableImage(from url: URL) async {
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            let filename = response.suggestedFilename ?? url.lastPathComponent
            let fileURL = try writeShareableImage(data: data, filename: filename)
            guard let uiImage = UIImage(data: data) else {
                print("Downloaded data is not a valid image.")
                return
            }
            shareableImage = ShareableImage(fileURL: fileURL, filename: filename, byteCount: data.count, uiImage: uiImage)
        } catch {
            print("Failed to prepare image for sharing: \(error)")
        }
    }
    
    private func writeShareableImage(data: Data, filename: String) throws -> URL {
        if let old = currentTempDirectory {
            try? FileManager.default.removeItem(at: old)
        }
        
        let directory = FileManager
            .default
            .temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        currentTempDirectory = directory

        let fileURL = directory.appendingPathComponent(filename.isEmpty ? "image.jpg" : filename)
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }
}

private struct ShareableImage: Transferable {
    let fileURL: URL
    let filename: String
    let byteCount: Int
    let uiImage: UIImage
    
    var image: Image {
        Image(uiImage: uiImage)
    }

    var formattedFileSize: String {
        ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .image) { image in
            SentTransferredFile(image.fileURL, allowAccessingOriginalFile: true)
        }
    }
}
