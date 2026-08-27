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
    let canAdvance: (Int) -> Bool
    let content: (Int) -> Content
    let onFinish: (() -> Void)?

    init(
        notif: AppNotification,
        page: Binding<Int>,
        canAdvance: @escaping (Int) -> Bool = { _ in true },
        @ViewBuilder content: @escaping (Int) -> Content,
        onFinish: (() -> Void)? = nil
    ) {
        self.notif = notif
        self._page = page
        self.canAdvance = canAdvance
        self.content = content
        self.onFinish = onFinish
    }
    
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
                .disabled(!canAdvance(page))
            }
            
        }
        .frame(width: 350)
        .offset(y: 20)
    }
}
