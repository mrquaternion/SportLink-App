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
        let (_, parcOpt) = activitiesVM.infrastructureAndPark(for: activity.infrastructureID)
        guard let parc = parcOpt, let name = parc.name, !name.isEmpty else { return "Unknown park" }
        return name
    }
    
    private var greetingTitle: String {
        let name = (session.user?.firstname ?? "unknown").capitalized
        return notification.title.localizedFirstCapitalized + ", " + name + "!"
    }

    private var sportAndParkText: String {
        let sportName = activity.sport.capitalized
        return sportName + "  —  " + parkName
    }
    
    var body: some View {
        HStack(spacing: 20) {
            HStack(spacing: 10) {
                // Unread/read badge
                Text("●")
                    .opacity(notification.status == .unread ? 1.0 : 0.0)
                    .font(.caption)
                    .foregroundStyle(.blue)
                 
                VStack(alignment: .leading, spacing: 4) {
                    Text(greetingTitle)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    HStack(spacing: 6) {
                        Text(Sport(rawValue: activity.sport)?.emoji ?? "🏅")
                        Text(sportAndParkText)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Text(formattedDate(activity.date.start, style: .withoutDayOfMonth))
                .font(.footnote)
                .foregroundStyle(.gray)
        }
        .padding()
    }
}

#Preview {
    ActivityRelatedNotificationRow(notification: AppNotification.mockSample, activity: Activity.mockSamples[0])
        .withPreviewDependencies([.userSession, .activityDetailsVM])
}
