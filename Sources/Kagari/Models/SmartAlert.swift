import Foundation

struct SmartAlertPreferences: Equatable, Sendable {
	static let key_enabled = "smartAlertsEnabled"
	static let key_overheated = "smartAlertOverheated"
	static let key_memory_pressure = "smartAlertMemoryPressure"
	static let key_fan_boost = "smartAlertFanBoost"
	static let key_low_battery = "smartAlertLowBattery"
	static let key_muted_until = "smartAlertsMutedUntil"

	let is_enabled: Bool
	let alerts_overheated: Bool
	let alerts_memory_pressure: Bool
	let alerts_fan_boost: Bool
	let alerts_low_battery: Bool

	static func standard(is_enabled: Bool) -> SmartAlertPreferences {
		SmartAlertPreferences(
			is_enabled: is_enabled,
			alerts_overheated: true,
			alerts_memory_pressure: true,
			alerts_fan_boost: false,
			alerts_low_battery: false
		)
	}

	static func load(
		from defaults_user: UserDefaults = .standard,
		is_enabled: Bool
	) -> SmartAlertPreferences {
		SmartAlertPreferences(
			is_enabled: is_enabled,
			alerts_overheated: getStoredBool(
				from: defaults_user,
				key: key_overheated,
				default_value: true
			),
			alerts_memory_pressure: getStoredBool(
				from: defaults_user,
				key: key_memory_pressure,
				default_value: true
			),
			alerts_fan_boost: getStoredBool(
				from: defaults_user,
				key: key_fan_boost,
				default_value: false
			),
			alerts_low_battery: getStoredBool(
				from: defaults_user,
				key: key_low_battery,
				default_value: false
			)
		)
	}

	func isEnabled(for status_current: WatchLogStatus) -> Bool {
		guard is_enabled else {
			return false
		}
		switch status_current {
		case .critical:
			return true
		case .overheated:
			return alerts_overheated
		case .memoryPressure:
			return alerts_memory_pressure
		case .fanBoost:
			return alerts_fan_boost
		case .lowBattery:
			return alerts_low_battery
		case .healthy, .recovery:
			return false
		}
	}

	private static func getStoredBool(
		from defaults_user: UserDefaults,
		key key_preference: String,
		default_value: Bool
	) -> Bool {
		defaults_user.object(forKey: key_preference) as? Bool ?? default_value
	}
}

enum SmartAlertAuthorizationState: Equatable, Sendable {
	case notDetermined
	case authorized
	case denied
}

struct SmartAlertEvent: Equatable, Sendable {
	let status: WatchLogStatus
	let title: String
	let body: String
}

enum SmartAlertNotificationAction: Equatable, Sendable {
	static let identifier_category = "KAGARI_SMART_ALERT"
	static let identifier_open_watch_log = "OPEN_WATCH_LOG"
	static let identifier_mute_one_hour = "MUTE_ONE_HOUR"
	static let key_open_watch_log_requested = "smartAlertOpenWatchLogRequested"

	case openWatchLog
	case muteOneHour
	case ignore

	static func resolve(
		_ identifier_action: String,
		default_identifier identifier_default: String
	) -> SmartAlertNotificationAction {
		switch identifier_action {
		case identifier_open_watch_log, identifier_default:
			return .openWatchLog
		case identifier_mute_one_hour:
			return .muteOneHour
		default:
			return .ignore
		}
	}

	func getMutedUntil(at time_current: Date) -> Date? {
		guard self == .muteOneHour else {
			return nil
		}
		return time_current.addingTimeInterval(60 * 60)
	}
}

struct SmartAlertPolicy: Sendable {
	private let duration_cooldown: TimeInterval
	private var status_previous = WatchLogStatus.healthy
	private var times_last_alert: [String: Date] = [:]

	init(duration_cooldown: TimeInterval = 15 * 60) {
		self.duration_cooldown = duration_cooldown
	}

	mutating func evaluate(
		status status_current: WatchLogStatus,
		snapshot snapshot_current: SystemSnapshot,
		at time_current: Date,
		preferences preferences_alerts: SmartAlertPreferences,
		muted_until time_muted_until: Date?
	) -> SmartAlertEvent? {
		let did_enter_status = status_current != status_previous
		status_previous = status_current
		guard did_enter_status,
			preferences_alerts.isEnabled(for: status_current),
			time_muted_until.map({ time_current >= $0 }) != false,
			isOutsideCooldown(status: status_current, at: time_current) else {
			return nil
		}
		times_last_alert[status_current.rawValue] = time_current
		return makeEvent(status: status_current, snapshot: snapshot_current)
	}

	private func isOutsideCooldown(
		status status_current: WatchLogStatus,
		at time_current: Date
	) -> Bool {
		guard let time_last = times_last_alert[status_current.rawValue] else {
			return true
		}
		return time_current.timeIntervalSince(time_last) >= duration_cooldown
	}

	private func makeEvent(
		status status_current: WatchLogStatus,
		snapshot snapshot_current: SystemSnapshot
	) -> SmartAlertEvent {
		switch status_current {
		case .critical:
			return SmartAlertEvent(
				status: status_current,
				title: "Critical thermal pressure",
				body: "macOS reports critical thermal pressure. Open Watch Log."
			)
		case .overheated:
			return SmartAlertEvent(
				status: status_current,
				title: "Your Mac needs attention",
				body: "Thermal pressure has remained serious. Open Watch Log."
			)
		case .memoryPressure:
			return SmartAlertEvent(
				status: status_current,
				title: "Memory pressure is high",
				body: getMemoryPressureBody(snapshot_current)
			)
		case .fanBoost:
			return SmartAlertEvent(
				status: status_current,
				title: "Fans are working harder",
				body: "Fan speed reached "
					+ MetricFormatter.formatRPM(snapshot_current.fan_rpm)
					+ "."
			)
		case .lowBattery:
			return SmartAlertEvent(
				status: status_current,
				title: "Battery is low",
				body: "Battery is at "
					+ MetricFormatter.formatPercent(snapshot_current.battery_percent)
					+ ". Connect your Mac to power."
			)
		case .healthy, .recovery:
			return SmartAlertEvent(
				status: status_current,
				title: status_current.title,
				body: "Metrics are returning to normal."
			)
		}
	}

	private func getMemoryPressureBody(_ snapshot_current: SystemSnapshot) -> String {
		guard let process_largest = snapshot_current.processes.max(
			by: { $0.memory_bytes < $1.memory_bytes }
		) else {
			return "Apps are competing for memory. Open Watch Log for context."
		}
		return process_largest.name
			+ " is the largest visible process at "
			+ MetricFormatter.formatBytes(process_largest.memory_bytes)
			+ "."
	}
}
