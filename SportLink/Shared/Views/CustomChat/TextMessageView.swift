//
//  TextMessageView.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-08-13.
//

import SwiftUI

struct TextMessageView: View {
    @EnvironmentObject var appData: AppData
    
    let message: ChatMessage
    let alignment: BubbleSide
    let isGrouped: Bool
    let reply: () -> Void
    
    private enum MessageSegment {
        case text(String)
        case url(URL)
        case address(String, components: [NSTextCheckingKey: String])
    }
    
    var body: some View {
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
        .background(
            alignment == .left ? Color(.darkGray) : Color(.lightGray).opacity(0.7),
            in: isGrouped
            ? AnyShape(RoundedRectangle(cornerRadius: 10))
            : AnyShape(
                UnevenRoundedRectangle(
                    cornerRadii: alignment == .left
                    ? .init(topLeading: 10, bottomTrailing: 10, topTrailing: 10)
                    : .init(topLeading: 10, bottomLeading: 10, topTrailing: 10)
                )
            )
        )
        .frame(alignment: alignment == .left ? .leading : .trailing)
        .contextMenu {
            Button {
                UIPasteboard.general.string = message.content
            } label: {
                Label("copy".localizedFirstCapitalized, systemImage: "doc.on.doc")
            }
            
            Button {
                reply()
            } label: {
                Label("reply".localizedFirstCapitalized, systemImage: "arrowshape.turn.up.left")
            }
        }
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
}
