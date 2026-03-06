//
//  NotificationLoadingRow.swift
//  SportLink
//
//  Created by Mathias on 2026-01-03.
//

import SwiftUI

struct NotificationLoadingRow: View {
    let notification: AppNotification

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)

            VStack(alignment: .leading, spacing: 4) {
                Text(notification.title)
                    .font(.headline)
                    .redacted(reason: .placeholder)

                Text("loading".localizedFirstCapitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
    }
}

#Preview("NotificationLoadingRow") {
    NotificationLoadingRow(notification: .mockSample)
        .padding()
}
