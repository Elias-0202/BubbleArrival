// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BubbleArrival",
    platforms: [.iOS(.v15)],
    products: [.library(name: "BubbleArrival", targets: ["BubbleArrival"])],
    targets: [.target(name: "BubbleArrival")]
)
