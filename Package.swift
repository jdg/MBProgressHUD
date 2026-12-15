// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MBProgressHUD",
    // Xcode 27 and later raise these to 15.0 automatically.
    platforms: [.iOS(.v13), .tvOS(.v13)],
    products: [
        .library(name: "MBProgressHUD", targets: ["MBProgressHUD"])
    ],
    targets: [
        .target(
            name: "MBProgressHUD",
            dependencies: [],
            path: ".",
            exclude: ["Demo"],
            sources: ["MBProgressHUD.h", "MBProgressHUD.m"],
            resources: [.copy("PrivacyInfo.xcprivacy")],
            publicHeadersPath: "include",
            cSettings: [
                // Match the Xcode project: no NSAssert checks in release builds.
                .define("NS_BLOCK_ASSERTIONS", to: "1", .when(configuration: .release))
            ]
        )
    ]
)
