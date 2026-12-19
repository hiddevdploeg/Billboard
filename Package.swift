// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "Billboard",
  defaultLocalization: "en",
  platforms: [
    .iOS(.v26), .macOS(.v26), .macCatalyst(.v26),
    .tvOS(.v26), .visionOS(.v26), .watchOS(.v26),
  ],
  products: [.library(name: "Billboard", targets: ["Billboard"])],
  targets: [
    .target(name: "Billboard", path: "Sources", resources: [.process("Resources")]),
    .testTarget(name: "BillboardTests", dependencies: ["Billboard"]),
  ]
)
