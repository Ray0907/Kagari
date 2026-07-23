// swift-tools-version: 6.0

import PackageDescription

let package = Package(
	name: "Kagari",
	platforms: [
		.macOS(.v14)
	],
	products: [
		.executable(name: "Kagari", targets: ["Kagari"])
	],
	targets: [
		.executableTarget(
			name: "Kagari",
			linkerSettings: [
				.linkedFramework("AppKit"),
				.linkedFramework("IOKit")
			]
		),
		.testTarget(
			name: "KagariTests",
			dependencies: ["Kagari"]
		)
	]
)
