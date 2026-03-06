//
//  NotificationSheetSkeleton.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-02-10.
//

import SwiftUI

struct NotificationSheetSkeleton<Content: View>: View {
    let notif: AppNotification
    @Binding var page: Int
    
    let content: (Int) -> Content
    let onFinish: (() -> Void)?
    
    var body: some View {
        VStack(spacing: 20) {
            
            /// Carousel view: passes the `pageIndex` to the content
            CarouselView(pageCount: notif.type.totalPages, currentIndex: $page) {
                ForEach(0..<notif.type.totalPages, id: \.self) { pageIndex in
                    content(pageIndex)
                }
            }
            .mask { Rectangle() }
            
            /// Carousel controllers
            HStack(spacing: 22) {
                Button {
                    page = max(page - 1, 0)
                } label: {
                    Text("back".localizedFirstCapitalized)
                }
                .roundedGrayButton()
                .disabled(page == 0)
                
                Spacer()
                
                Button {
                    if page == notif.type.totalPages - 1 {
                        onFinish?()
                    } else {
                        page = min(page + 1, notif.type.totalPages - 1)
                    }
                } label: {
                    Text(
                        page == notif.type.totalPages - 1
                        ? "confirm".localizedFirstCapitalized
                        : "next".localizedFirstCapitalized
                    )
                }
                .roundedGrayButton(isLastPage: page == notif.type.totalPages - 1)
            }
            
        }
        .frame(width: 350)
        .offset(y: 20)
    }
}
