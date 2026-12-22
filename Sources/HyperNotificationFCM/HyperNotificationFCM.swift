import FirebaseCore
import FirebaseInstallations
import FirebaseMessaging
import Foundation
import HyperNotification
import os

/// FirebaseMessaging adapter for HyperNotification.
///
/// Uses FCM's installation ID mode: the sender targets the Firebase Installation ID (FID)
/// and no FCM registration token is created. The host's
/// Info.plist must set `FirebaseMessagingInstallationIdEnabled = YES` and
/// `FirebaseAppDelegateProxyEnabled = NO` (APNs callbacks are forwarded explicitly).
///
/// Host integration, in `application(_:didFinishLaunchingWithOptions:)` after
/// `HyperNotification.configure`:
/// - `HyperNotificationFCM.start()` then `UIApplication.shared.registerForRemoteNotifications()`
/// - forward `didRegisterForRemoteNotificationsWithDeviceToken` to `setAPNSToken(_:)`
/// - forward `didFailToRegisterForRemoteNotificationsWithError` to `apnsRegistrationFailed(_:)`
public final class HyperNotificationFCM: NSObject {
    private static let shared = HyperNotificationFCM()
    private static let log = Logger(subsystem: "in.juspay.HyperNotificationFCM", category: "push")
    private static let lock = NSLock()
    /// Advances on each confirmed registration, so a slower local lookup cannot replace a newer confirmed ID.
    private static var registrationRevision = 0
    private static var started = false
    /// Firebase is configured and the delegate set; APNs tokens are only forwarded after this.
    private static var ready = false

    /// Configures Firebase (if the host has not) and reads the FID. Registration with FCM
    /// follows once the APNs token arrives (`setAPNSToken`): FCM declines it without one.
    /// Idempotent.
    public static func start() {
        onMain {
            lock.lock()
            let first = !started
            started = true
            lock.unlock()
            guard first else { return }
            // `FirebaseApp.app()` logs a "not configured" warning when nil; `allApps` does not.
            if FirebaseApp.allApps?.isEmpty ?? true {
                // configure() raises an Objective-C exception without the plist; push is then unavailable instead.
                guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
                    log.error("GoogleService-Info.plist is missing from the app bundle; FCM registration skipped")
                    return
                }
                FirebaseApp.configure()
            }
            if !Messaging.messaging().isInstallationIdEnabled {
                log.error("FirebaseMessagingInstallationIdEnabled is not YES; FID registration is unavailable")
            }
            Messaging.messaging().delegate = shared
            ready = true
            lookUpInstallationId()
        }
    }

    /// Forward from `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)`.
    /// The APNs environment is detected from the provisioning profile.
    public static func setAPNSToken(_ deviceToken: Data) {
        onMain {
            guard ready else { return }
            Messaging.messaging().setAPNSToken(deviceToken, type: .unknown)
            // Called on every launch (iOS re-delivers the token), so registration is refreshed too.
            register()
        }
    }

    /// Forward from `application(_:didFailToRegisterForRemoteNotificationsWithError:)`.
    /// Usually a missing `aps-environment` entitlement or provisioning profile.
    public static func apnsRegistrationFailed(_ error: Error) {
        failure("apns_registration", error)
    }

    // MARK: - Internals

    private static func lookUpInstallationId() {
        lock.lock(); let revision = registrationRevision; lock.unlock()
        Installations.installations().installationID { id, error in
            if let error { failure("installation_id", error); return }
            guard let id else { return }
            lock.lock(); let current = registrationRevision == revision; lock.unlock()
            if current { HyperNotification.onNewIdentifier(id) }
        }
    }

    private static func register() {
        // Only the delegate's didReceiveRegistration confirms registration; completion does not.
        Messaging.messaging().register { error in
            if let error { failure("registration", error) }
        }
    }

    fileprivate static func registered(_ id: String) {
        lock.lock(); registrationRevision += 1; lock.unlock()
        HyperNotification.onRegistered(id)
    }

    private static func failure(_ operation: String, _ error: Error) {
        let nsError = error as NSError
        log.error("\(operation, privacy: .public) failed: \(nsError.domain, privacy: .public) \(nsError.code, privacy: .public)")
        HyperNotification.reportProviderFailure(operation, error: error)
    }

    private static func onMain(_ body: @escaping () -> Void) {
        Thread.isMainThread ? body() : DispatchQueue.main.async(execute: body)
    }
}

extension HyperNotificationFCM: MessagingDelegate {
    public func messaging(_ messaging: Messaging, didReceiveRegistration installationId: String?) {
        guard let installationId, !installationId.isEmpty else { return }
        Self.registered(installationId)
    }
}
