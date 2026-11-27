// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Coulisses",
    platforms: [.iOS(.v26), .tvOS(.v26)],
    products: [.library(name: "Coulisses", targets: ["Coulisses"])],
    targets: [.target(name: "Coulisses", resources: [.process("Resources")])]
)
