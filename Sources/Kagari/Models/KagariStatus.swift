import Foundation

enum KagariReaction: String, CaseIterable, Sendable {
	case healthy
	case overheated
	case fanBoost
	case memoryPressure
	case lowBattery
	case recovery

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
		}
	}
}

struct KagariStatusThresholds: Sendable {
	let temperature_overheat: Double
	let temperature_recovery: Double
	let duration_overheat: TimeInterval
	let memory_pressure_percent: Double
	let battery_low_percent: Double
	let fan_boost_rpm: Double
	let duration_recovery: TimeInterval

	init(
		temperature_overheat: Double = 90,
		temperature_recovery: Double = 82,
		duration_overheat: TimeInterval = 120,
		memory_pressure_percent: Double = 88,
		battery_low_percent: Double = 15,
		fan_boost_rpm: Double = 4_500,
		duration_recovery: TimeInterval = 8
	) {
		self.temperature_overheat = temperature_overheat
		self.temperature_recovery = temperature_recovery
		self.duration_overheat = duration_overheat
		self.memory_pressure_percent = memory_pressure_percent
		self.battery_low_percent = battery_low_percent
		self.fan_boost_rpm = fan_boost_rpm
		self.duration_recovery = duration_recovery
	}
}

struct KagariStatusEngine: Sendable {
	private let thresholds: KagariStatusThresholds
	private var time_overheat_started: Date?
	private var time_recovery_started: Date?
	private(set) var reaction_current: KagariReaction = .healthy

	init(thresholds: KagariStatusThresholds = .init()) {
		self.thresholds = thresholds
	}

	mutating func evaluate(
		_ snapshot_current: SystemSnapshot,
		at time_current: Date = .now
	) -> KagariReaction {
		if isOverheated(snapshot_current, at: time_current) {
			return setReaction(.overheated)
		}
		if snapshot_current.memory_percent >= thresholds.memory_pressure_percent {
			return setReaction(.memoryPressure)
		}
		if let battery_percent = snapshot_current.battery_percent,
			battery_percent <= thresholds.battery_low_percent,
			!snapshot_current.is_charging {
			return setReaction(.lowBattery)
		}
		if let fan_rpm = snapshot_current.fan_rpm,
			fan_rpm >= thresholds.fan_boost_rpm {
			return setReaction(.fanBoost)
		}
		return evaluateHealthy(at: time_current)
	}

	private mutating func isOverheated(
		_ snapshot_current: SystemSnapshot,
		at time_current: Date
	) -> Bool {
		if snapshot_current.thermal_state == .critical {
			time_overheat_started = time_current
			return true
		}
		let is_thermal_pressure = snapshot_current.thermal_state == .serious
		let temperature_current = snapshot_current.temperature_celsius

		if reaction_current == .overheated,
			temperature_current.map({ $0 > thresholds.temperature_recovery }) == true {
			return true
		}
		guard temperature_current.map({ $0 >= thresholds.temperature_overheat }) == true
			|| is_thermal_pressure else {
			time_overheat_started = nil
			return false
		}
		if time_overheat_started == nil {
			time_overheat_started = time_current
		}
		guard let time_started = time_overheat_started else {
			return false
		}
		return time_current.timeIntervalSince(time_started) >= thresholds.duration_overheat
	}

	private mutating func evaluateHealthy(at time_current: Date) -> KagariReaction {
		guard reaction_current != .healthy else {
			return .healthy
		}
		if time_recovery_started == nil {
			time_recovery_started = time_current
		}
		guard let time_started = time_recovery_started else {
			return setReaction(.healthy)
		}
		if time_current.timeIntervalSince(time_started) < thresholds.duration_recovery {
			reaction_current = .recovery
			return .recovery
		}
		return setReaction(.healthy)
	}

	private mutating func setReaction(
		_ reaction_new: KagariReaction
	) -> KagariReaction {
		if reaction_new != .recovery {
			time_recovery_started = nil
		}
		reaction_current = reaction_new
		return reaction_new
	}
}
