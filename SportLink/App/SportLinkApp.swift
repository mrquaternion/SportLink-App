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

final class ActiveChatTracker: @unchecked Sendable {
    static let shared = ActiveChatTracker()
    
    private let lock = NSLock()
    private var activityID: String?
    
    private init() { }
    
    func setActiveChat(_ activityID: String) {
        lock.lock()
        defer { lock.unlock() }
        self.activityID = activityID
    }
    
    func clearActiveChat(ifMatching activityID: String) {
        lock.lock()
        defer { lock.unlock() }
        if self.activityID == activityID {
            self.activityID = nil
        }
    }
    
    func isActiveChat(_ activityID: String) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return self.activityID == activityID
    }
}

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
        let userInfo = notification.request.content.userInfo
        let notificationType = userInfo["type"] as? String
        let activityID = userInfo["activityId"] as? String
        
        if notificationType == "CHAT_MESSAGE",
           let activityID,
           ActiveChatTracker.shared.isActiveChat(activityID) {
            completionHandler([])
            return
        }
        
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
                    guard let route = DeepLinksHelper.route(from: url) else { return }
                    
                    switch route {
                    case .activity(let id):
                        appData.openActivityFromDeepLink(id)
                    case .discoverMap:
                        appData.openMapFromDeepLink()
                    }
                }
        }
    }
}

fileprivate enum DeepLinkRouteType {
    case activity(id: String)
    case discoverMap
}

final class DeepLinksHelper {
    fileprivate static func route(from url: URL) -> DeepLinkRouteType? {
        if let activityID = extractActivityID(from: url) {
            return .activity(id: activityID)
        }
        
        if isDiscoverMapDeepLink(url) {
            return .discoverMap
        }
        
        return nil
    }
    
    static func extractActivityID(from url: URL) -> String? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased() else {
            return nil
        }
        
        if scheme == "sportlink", components.host?.lowercased() == "events" {
            return cleanActivityID(components.path)
        }
        
        guard scheme == "https" else { return nil }
        
        guard let host = components.host?.lowercased(),
              host == "sportlinkapp.ca" || host == "www.sportlinkapp.ca" else {
            return nil
        }
        
        guard components.path.hasPrefix("/events") else { return nil }
        
        if let idFromQuery = components.queryItems?.first(where: { $0.name.lowercased() == "id" })?.value {
            return cleanActivityID(idFromQuery)
        }
        
        let segments = components.path.split(separator: "/").map(String.init)
        if segments.count >= 2, segments[0].lowercased() == "events" {
            return cleanActivityID(segments[1])
        }
        
        return nil
    }
    
    private static func cleanActivityID(_ rawValue: String?) -> String? {
        guard let rawValue else { return nil }
        
        let decoded = rawValue.removingPercentEncoding ?? rawValue
        let trimmed = decoded
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        
        return trimmed.isEmpty ? nil : trimmed
    }
    
    private static func isDiscoverMapDeepLink(_ url: URL) -> Bool {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = components.scheme?.lowercased() else {
            return false
        }
        
        if scheme == "sportlink" {
            return components.host?.lowercased() == "discover"
                && components.path == "/map"
        }
        
        return false
    }
}
