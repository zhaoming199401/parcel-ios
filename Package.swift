// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "Parcel",
    platforms: [.iOS(.v15)],
    products: [.library(name: "Parcel", targets: ["Parcel"])],
    targets: [.target(name: "Parcel")]
)
