//
//  SportLinkApp.swift
//  SportLink
//
//  Created by Mathias La Rochelle on 2025-06-01.
//

import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseMessaging
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, MessagingDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        
        Messaging.messaging().delegate = self
        UNUserNotificationCenter.current().delegate = self
        
        return true
    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
        print("APNs token registered")
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("Failed to register for remote notifications: \(error.localizedDescription)")
    }
    
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken else {
            print("Received empty FCM token")
            return
        }
        print("FCM registration token refreshed: \(fcmToken)")
        
        guard let userId = Auth.auth().currentUser?.uid else {
            print("Impossible to get authenticated user ID for back-end FCMToken association")
            return
        }
        
        Firestore.firestore().collection("users").document(userId).setData([
            "fcmToken": fcmToken
        ], merge: true)
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions
    ) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }
}

@main
struct SportLinkApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @StateObject private var appData = AppData()
    @StateObject private var activityService = ActivityService()
    @StateObject private var notificationService = NotificationService()
    
    var body: some Scene {
        WindowGroup {
            LaunchView()
                .environmentObject(appData)
                .environmentObject(activityService)
                .environmentObject(notificationService)
                .onOpenURL { url in
                    let string = url.absoluteString
                    
                    if string.contains("events/") {
                        let requestedActivityId = string.replacingOccurrences(of: "sportlink://events/", with: "")
                        
                        // always open in the default route
                        appData.selectedTab = .discover
                        appData.selectedDiscoverMode = .list
                        appData.pendingActivivtyDeepLinkID = requestedActivityId
                    }
                }
        }
    }
}
