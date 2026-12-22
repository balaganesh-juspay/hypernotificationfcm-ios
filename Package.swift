// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HyperNotificationFCM",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "HyperNotificationFCM",
            targets: ["HyperNotificationFCM"]
        )
    ],
    dependencies: [
        // Binary-only package with HyperNotification.xcframework.
        .package(url: "https://github.com/juspay/hypernotification-ios.git", from: "2.2.10.3"),
        // A range, not an exact version, so it resolves to the same Firebase as the app's own.
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", "13.2.0"..<"14.0.0"),
    ],
    targets: [
        .target(
            name: "HyperNotificationFCM",
            dependencies: [
                .product(name: "HyperNotification", package: "hypernotification-ios"),
                .product(name: "FirebaseMessaging", package: "firebase-ios-sdk"),
                .product(name: "FirebaseInstallations", package: "firebase-ios-sdk"),
            ],
            path: "Sources/HyperNotificationFCM"
        )
    ]
)
