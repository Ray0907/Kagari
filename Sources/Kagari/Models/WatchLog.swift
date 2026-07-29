import Foundation

enum WatchLogStatus: String, Codable, Sendable {
	case healthy
	case overheated
	case fanBoost
	case memoryPressure
	case lowBattery
	case recovery
	case critical

	var title: String {
		switch self {
		case .healthy:
			"Healthy"
		case .overheated:
			"Overheated"
		case .fanBoost:
			"Fan Boost"
		case .memoryPressure:
			"Memory Pressure"
		case .lowBattery:
			"Low Battery"
		case .recovery:
			"Recovery"
		case .critical:
			"Critical Thermal Pressure"
		}
	}

	var icon_name: String {
		switch self {
		case .healthy:
			"checkmark.circle"
		case .overheated:
			"thermometer.high"
		case .fanBoost:
			"fan"
		case .memoryPressure:
			"memorychip"
		case .lowBattery:
			"battery.25percent"
		case .recovery:
			"arrow.trianglehead.clockwise"
		case .critical:
			"exclamationmark.triangle.fill"
		}
	}

	static func make(
		snapshot snapshot_current: SystemSnapshot,
		reaction reaction_current: KagariReaction
	) -> WatchLogStatus {
		if snapshot_current.thermal_state == .critical {
			return .critical
		}
		switch reaction_current {
		case .healthy:
			return .healthy
		case .overheated:
			return .overheated
		case .fanBoost:
			return .fanBoost
		case .memoryPressure:
			return .memoryPressure
		case .lowBattery:
			return .lowBattery
		case .recovery:
			return .recovery
		}
	}
}

struct WatchLogSample: Codable, Identifiable, Equatable, Sendable {
	let time_bucket: Date
	private(set) var cpu_average: Double
	private(set) var cpu_peak: Double
	private(set) var gpu_average: Double?
	private(set) var memory_average: Double
	private(set) var memory_peak: Double
	private(set) var network_download_average: Double
	private(set) var network_upload_average: Double
	private(set) var temperature_average: Double?
	private(set) var temperature_peak: Double?
	private(set) var thermal_peak: ThermalCondition?
	private(set) var fan_average: Double?
	private(set) var battery_latest: Double?
	private(set) var count_samples: Int
	private var count_gpu_samples: Int
	private var count_temperature_samples: Int
	private var count_fan_samples: Int

	var id: Date { time_bucket }

	init(snapshot snapshot_current: SystemSnapshot) {
		time_bucket = Self.getBucketDate(for: snapshot_current.time_sampled)
		cpu_average = snapshot_current.cpu_percent
		cpu_peak = snapshot_current.cpu_percent
		gpu_average = snapshot_current.gpu_percent
		memory_average = snapshot_current.memory_percent
		memory_peak = snapshot_current.memory_percent
		network_download_average = snapshot_current.network_download_bytes_per_second
		network_upload_average = snapshot_current.network_upload_bytes_per_second
		temperature_average = snapshot_current.temperature_celsius
		temperature_peak = snapshot_current.temperature_celsius
		thermal_peak = snapshot_current.thermal_state
		fan_average = snapshot_current.fan_rpm
		battery_latest = snapshot_current.battery_percent
		count_samples = 1
		count_gpu_samples = snapshot_current.gpu_percent == nil ? 0 : 1
		count_temperature_samples = snapshot_current.temperature_celsius == nil ? 0 : 1
		count_fan_samples = snapshot_current.fan_rpm == nil ? 0 : 1
	}

	mutating func add(_ snapshot_new: SystemSnapshot) {
		cpu_average = getUpdatedAverage(
			current: cpu_average,
			count: count_samples,
			new: snapshot_new.cpu_percent
		)
		memory_average = getUpdatedAverage(
			current: memory_average,
			count: count_samples,
			new: snapshot_new.memory_percent
		)
		network_download_average = getUpdatedAverage(
			current: network_download_average,
			count: count_samples,
			new: snapshot_new.network_download_bytes_per_second
		)
		network_upload_average = getUpdatedAverage(
			current: network_upload_average,
			count: count_samples,
			new: snapshot_new.network_upload_bytes_per_second
		)
		cpu_peak = max(cpu_peak, snapshot_new.cpu_percent)
		memory_peak = max(memory_peak, snapshot_new.memory_percent)
		addOptionalAverages(from: snapshot_new)
		addThermalCondition(snapshot_new.thermal_state)
		battery_latest = snapshot_new.battery_percent ?? battery_latest
		count_samples += 1
	}

	private mutating func addThermalCondition(_ condition_new: ThermalCondition) {
		guard condition_new.severity > (thermal_peak?.severity ?? -1) else {
			return
		}
		thermal_peak = condition_new
	}

	private mutating func addOptionalAverages(from snapshot_new: SystemSnapshot) {
		if let gpu_percent = snapshot_new.gpu_percent {
			gpu_average = getUpdatedOptionalAverage(
				current: gpu_average,
				count: count_gpu_samples,
				new: gpu_percent
			)
			count_gpu_samples += 1
		}
		if let temperature_celsius = snapshot_new.temperature_celsius {
			temperature_average = getUpdatedOptionalAverage(
				current: temperature_average,
				count: count_temperature_samples,
				new: temperature_celsius
			)
			temperature_peak = max(temperature_peak ?? temperature_celsius, temperature_celsius)
			count_temperature_samples += 1
		}
		if let fan_rpm = snapshot_new.fan_rpm {
			fan_average = getUpdatedOptionalAverage(
				current: fan_average,
				count: count_fan_samples,
				new: fan_rpm
			)
			count_fan_samples += 1
		}
	}

	private func getUpdatedAverage(
		current value_current: Double,
		count count_current: Int,
		new value_new: Double
	) -> Double {
		(value_current * Double(count_current) + value_new) / Double(count_current + 1)
	}

	private func getUpdatedOptionalAverage(
		current value_current: Double?,
		count count_current: Int,
		new value_new: Double
	) -> Double {
		guard let value_current, count_current > 0 else {
			return value_new
		}
		return getUpdatedAverage(
			current: value_current,
			count: count_current,
			new: value_new
		)
	}

	private static func getBucketDate(for time_sampled: Date) -> Date {
		let seconds_bucket = floor(time_sampled.timeIntervalSince1970 / 60) * 60
		return Date(timeIntervalSince1970: seconds_bucket)
	}
}

struct WatchLogIncident: Codable, Identifiable, Equatable, Sendable {
	let id: UUID
	let status: WatchLogStatus
	let time_started: Date
	private(set) var time_ended: Date?
	private(set) var cpu_peak: Double
	private(set) var memory_peak: Double
	private(set) var temperature_peak: Double?
	private(set) var process_name: String?
	private(set) var process_cpu_percent: Double?
	private(set) var process_memory_bytes: UInt64?

	init(
		status status_current: WatchLogStatus,
		snapshot snapshot_current: SystemSnapshot
	) {
		id = UUID()
		status = status_current
		time_started = snapshot_current.time_sampled
		time_ended = nil
		cpu_peak = snapshot_current.cpu_percent
		memory_peak = snapshot_current.memory_percent
		temperature_peak = snapshot_current.temperature_celsius
		process_name = nil
		process_cpu_percent = nil
		process_memory_bytes = nil
		updateProcess(from: snapshot_current)
	}

	mutating func update(with snapshot_new: SystemSnapshot) {
		cpu_peak = max(cpu_peak, snapshot_new.cpu_percent)
		memory_peak = max(memory_peak, snapshot_new.memory_percent)
		if let temperature_new = snapshot_new.temperature_celsius {
			temperature_peak = max(temperature_peak ?? temperature_new, temperature_new)
		}
		updateProcess(from: snapshot_new)
	}

	mutating func end(at time_ended: Date) {
		self.time_ended = max(time_started, time_ended)
	}

	private mutating func updateProcess(from snapshot_current: SystemSnapshot) {
		guard let process_candidate = getRelevantProcess(
			from: snapshot_current.processes
		) else {
			return
		}
		if status == .memoryPressure {
			guard process_candidate.memory_bytes > (process_memory_bytes ?? 0) else {
				return
			}
		} else {
			guard process_candidate.cpu_percent > (process_cpu_percent ?? -1) else {
				return
			}
		}
		process_name = process_candidate.name
		process_cpu_percent = process_candidate.cpu_percent
		process_memory_bytes = process_candidate.memory_bytes
	}

	private func getRelevantProcess(
		from processes_current: [ProcessSnapshot]
	) -> ProcessSnapshot? {
		if status == .memoryPressure {
			return processes_current.max {
				$0.memory_bytes < $1.memory_bytes
			}
		}
		return processes_current.max {
			$0.cpu_percent < $1.cpu_percent
		}
	}
}

struct WatchLogState: Equatable, Sendable {
	var samples: [WatchLogSample]
	var incidents: [WatchLogIncident]
	var error_message: String?

	static let empty = WatchLogState(
		samples: [],
		incidents: [],
		error_message: nil
	)
}

struct WatchLogArchive: Codable, Sendable {
	var samples: [WatchLogSample]
	var incidents: [WatchLogIncident]
	var status_current: WatchLogStatus

	static let empty = WatchLogArchive(
		samples: [],
		incidents: [],
		status_current: .healthy
	)
}
