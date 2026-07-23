import Darwin
import Foundation

struct DeviceMetadata {
	static let current = makeCurrent()

	let model_identifier: String
	let system_version: String
	let memory_text: String
	let time_booted: Date

	var primary_text: String {
		"\(model_identifier) · macOS \(system_version)"
	}

	func getSecondaryText(at time_current: Date = .now) -> String {
		let uptime_seconds = max(0, time_current.timeIntervalSince(time_booted))
		let uptime_text = Duration.seconds(uptime_seconds).formatted(
			.units(
				allowed: [.days, .hours, .minutes],
				width: .abbreviated,
				maximumUnitCount: 2
			)
		)
		return "\(memory_text) memory · Up \(uptime_text)"
	}

	private static func makeCurrent() -> DeviceMetadata {
		let version = ProcessInfo.processInfo.operatingSystemVersion
		let version_text = "\(version.majorVersion).\(version.minorVersion)"
		return DeviceMetadata(
			model_identifier: getModelIdentifier(),
			system_version: version_text,
			memory_text: MetricFormatter.formatBytes(
				ProcessInfo.processInfo.physicalMemory
			),
			time_booted: Date().addingTimeInterval(
				-ProcessInfo.processInfo.systemUptime
			)
		)
	}

	private static func getModelIdentifier() -> String {
		var size_value = 0
		guard sysctlbyname("hw.model", nil, &size_value, nil, 0) == 0,
			size_value > 1 else {
			return "Mac"
		}
		var bytes_value = [CChar](repeating: 0, count: size_value)
		guard sysctlbyname(
			"hw.model",
			&bytes_value,
			&size_value,
			nil,
			0
		) == 0 else {
			return "Mac"
		}
		let bytes_text = bytes_value
			.prefix { $0 != 0 }
			.map { UInt8(bitPattern: $0) }
		return String(decoding: bytes_text, as: UTF8.self)
	}
}
