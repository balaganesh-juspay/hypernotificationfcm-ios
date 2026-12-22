# HyperNotificationFCM

Firebase Cloud Messaging adapter for [HyperNotification](https://github.com/juspay/hypernotification-ios).

HyperNotificationFCM registers the app with FCM in installation ID mode: the sender targets the
Firebase Installation ID (FID), and no FCM registration token is created. The FID is reported to
HyperNotification, which shares it with the HyperSDK JS runtimes so they can register it with
their backend.

It ships as source, so it links against the app's own copy of Firebase.

## Requirements

- iOS 15+
- Firebase iOS SDK 13.2 or later, below 14
- HyperSDK, added by the app, at a version that provides `BridgeComponent.clientId`

## Installation

In Xcode, choose **File → Add Package Dependencies…** and enter:

```
https://github.com/balaganesh-juspay/hypernotificationfcm-ios
```

Add the **HyperNotificationFCM** product to your app target. HyperNotification is included
automatically.

## Setup

1. Add `GoogleService-Info.plist` to the app target.
2. In the app's `Info.plist`, set:
   - `FirebaseMessagingInstallationIdEnabled` = `YES`
   - `FirebaseAppDelegateProxyEnabled` = `NO` (the APNs callbacks are forwarded explicitly)
3. Enable the **Push Notifications** capability.

## Usage

```swift
import HyperNotification
import HyperNotificationFCM
import UserNotifications

@main
class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        try? HyperNotification.configure(.init(allowedClientIds: ["<your-client-id>"]))
        HyperNotificationFCM.start()   // configures Firebase if the app has not
        UNUserNotificationCenter.current().delegate = self
        application.registerForRemoteNotifications()
        return true
    }

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        HyperNotificationFCM.setAPNSToken(deviceToken)
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        HyperNotificationFCM.apnsRegistrationFailed(error)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler(HyperNotification.willPresent(notification))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        HyperNotification.didReceive(response)
        completionHandler()
    }
}
```

## License

LGPL. See [LICENSE](LICENSE).
