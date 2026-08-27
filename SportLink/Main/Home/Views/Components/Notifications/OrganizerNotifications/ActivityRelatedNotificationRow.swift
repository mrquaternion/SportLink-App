//
//  OrganizerConfirmationRow.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2026-01-02.
//

import SwiftUI

struct ActivityRelatedNotificationRow: View {
    @EnvironmentObject var session: UserSession
    @EnvironmentObject var activitiesVM: ActivityDetailsVM
    
    let notification: AppNotification
    let activity: Activity
    
    private var parkName: String {
        return activity.location.parkName
    }
    
    private var greetingTitle: String {
        let name = (session.user?.firstname ?? "unknown").capitalized
        return notification.title.localizedFirstCapitalized + ", " + name + "!"
    }

    private var sportAndParkText: String {
        return "\(activity.sport.capitalized) \(Sport(rawValue: activity.sport)?.emoji ?? "🏅") – \(parkName)"
    }
    
    var body: some View {
        HStack(spacing: .zero) {
            HStack(spacing: 10) {
                Text("●")
                    .opacity(notification.status == .unread ? 1.0 : 0.0)
                    .font(.caption)
                    .foregroundStyle(.blue)
                 
                VStack(alignment: .leading, spacing: 6) {
                    Text(greetingTitle)
                        .font(.subheadline)
                        .fontWeight(.bold)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(sportAndParkText)
                        Text(formattedDateExtended (notification.createdAt, style: .withoutDayOfMonth))
                            .foregroundStyle(.secondary)
                    }
                    .font(.footnote)
                    .fontWeight(.light)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal)
    }
}

#Preview {
    ActivityRelatedNotificationRow(notification: AppNotification.mockSample, activity: Activity.mockSamples[0])
        .withPreviewDependencies([.userSession, .activityDetailsVM])
}
