// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "SimpleSerialPort",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "SimpleSerialPort",
            targets: ["SimpleSerialPort"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/armadsen/ORSSerialPort", from: "2.1.0")
    ],
    targets: [
        .executableTarget(
            name: "SimpleSerialPort",
            dependencies: [
                .product(name: "ORSSerial", package: "ORSSerialPort")
            ],
            path: "Sources/SimpleSerialPort"
        )
    ]
)
