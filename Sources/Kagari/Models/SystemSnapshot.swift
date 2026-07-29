import Foundation

enum ThermalCondition: String, Codable, Sendable {
	case nominal
	case fair
	case serious
	case critical

	var severity: Int {
		switch self {
		case .nominal:
			0
		case .fair:
			1
		case .serious:
			2
		case .critical:
			3
		}
	}
}

struct ProcessSnapshot: Identifiable, Sendable {
	let id: Int32
	let name: String
	let cpu_percent: Double
	let memory_bytes: UInt64
	let thread_count: Int
}

struct SystemSnapshot: Sendable {
	let time_sampled: Date
	let cpu_percent: Double
	let gpu_percent: Double?
	let memory_percent: Double
	let memory_used_bytes: UInt64
	let memory_total_bytes: UInt64
	let disk_free_bytes: UInt64
	let disk_total_bytes: UInt64
	let network_download_bytes_per_second: Double
	let network_upload_bytes_per_second: Double
	let battery_percent: Double?
	let is_charging: Bool
	let temperature_celsius: Double?
	let fan_rpm: Double?
	let thermal_state: ThermalCondition
	let processes: [ProcessSnapshot]

	static let empty = SystemSnapshot(
		time_sampled: .now,
		cpu_percent: 0,
		gpu_percent: nil,
		memory_percent: 0,
		memory_used_bytes: 0,
		memory_total_bytes: ProcessInfo.processInfo.physicalMemory,
		disk_free_bytes: 0,
		disk_total_bytes: 0,
		network_download_bytes_per_second: 0,
		network_upload_bytes_per_second: 0,
		battery_percent: nil,
		is_charging: false,
		temperature_celsius: nil,
		fan_rpm: nil,
		thermal_state: .nominal,
		processes: []
	)
}
