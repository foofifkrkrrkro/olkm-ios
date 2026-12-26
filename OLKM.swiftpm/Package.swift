// swift-tools-version: 5.7
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "OLKM",
    platforms: [
        .iOS("16.0")
    ],
    products: [
        .iOSApplication(
            name: "OLKM",
            targets: ["AppModule"],
            bundleIdentifier: "com.moustache.olkm",
            teamIdentifier: "",
            displayVersion: "1.0.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .bolt),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeLeft,
                .landscapeRight
            ],
            capabilities: [
                .networkClient
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "Sources"
        )
    ]
)
