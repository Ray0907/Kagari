import Foundation
import Testing
@testable import Kagari

@Suite("Smart Alert policy")
struct SmartAlertPolicyTests {
	@Test("An enabled incident alerts once and respects its cooldown")
	func alertsOncePerIncidentCooldown() {
		var policy_alerts = SmartAlertPolicy(duration_cooldown: 15 * 60)
		let preferences_alerts = SmartAlertPreferences.standard(is_enabled: true)
		let time_start = Date(timeIntervalSince1970: 600_000)
		let snapshot_pressure = makeSnapshot(memory_percent: 94)

		let alert_first = policy_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: time_start,
			preferences: preferences_alerts,
			muted_until: nil
		)
		let alert_repeated = policy_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: time_start.addingTimeInterval(30),
			preferences: preferences_alerts,
			muted_until: nil
		)
		_ = policy_alerts.evaluate(
			status: .healthy,
			snapshot: snapshot_pressure,
			at: time_start.addingTimeInterval(60),
			preferences: preferences_alerts,
			muted_until: nil
		)
		let alert_during_cooldown = policy_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: time_start.addingTimeInterval(14 * 60),
			preferences: preferences_alerts,
			muted_until: nil
		)
		_ = policy_alerts.evaluate(
			status: .healthy,
			snapshot: snapshot_pressure,
			at: time_start.addingTimeInterval(15 * 60),
			preferences: preferences_alerts,
			muted_until: nil
		)
		let alert_after_cooldown = policy_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: time_start.addingTimeInterval(16 * 60),
			preferences: preferences_alerts,
			muted_until: nil
		)

		#expect(alert_first?.status == .memoryPressure)
		#expect(alert_repeated == nil)
		#expect(alert_during_cooldown == nil)
		#expect(alert_after_cooldown?.status == .memoryPressure)
	}

	@Test("Muted incidents stay silent until the status changes again")
	func keepsMutedIncidentSilent() {
		var policy_alerts = SmartAlertPolicy()
		let preferences_alerts = SmartAlertPreferences.standard(is_enabled: true)
		let time_start = Date(timeIntervalSince1970: 700_000)
		let time_muted_until = time_start.addingTimeInterval(60 * 60)
		let snapshot_hot = makeSnapshot(thermal_state: .serious)

		let alert_muted = policy_alerts.evaluate(
			status: .overheated,
			snapshot: snapshot_hot,
			at: time_start,
			preferences: preferences_alerts,
			muted_until: time_muted_until
		)
		let alert_same_incident = policy_alerts.evaluate(
			status: .overheated,
			snapshot: snapshot_hot,
			at: time_muted_until.addingTimeInterval(1),
			preferences: preferences_alerts,
			muted_until: time_muted_until
		)
		_ = policy_alerts.evaluate(
			status: .healthy,
			snapshot: snapshot_hot,
			at: time_muted_until.addingTimeInterval(2),
			preferences: preferences_alerts,
			muted_until: time_muted_until
		)
		let alert_new_incident = policy_alerts.evaluate(
			status: .overheated,
			snapshot: snapshot_hot,
			at: time_muted_until.addingTimeInterval(3),
			preferences: preferences_alerts,
			muted_until: time_muted_until
		)

		#expect(alert_muted == nil)
		#expect(alert_same_incident == nil)
		#expect(alert_new_incident?.status == .overheated)
	}

	@Test("Standard preferences keep noisy conditions off and critical alerts on")
	func appliesSafeDefaults() {
		let preferences_alerts = SmartAlertPreferences.standard(is_enabled: true)

		#expect(preferences_alerts.isEnabled(for: .overheated))
		#expect(preferences_alerts.isEnabled(for: .memoryPressure))
		#expect(!preferences_alerts.isEnabled(for: .fanBoost))
		#expect(!preferences_alerts.isEnabled(for: .lowBattery))
		#expect(preferences_alerts.isEnabled(for: .critical))
		#expect(!preferences_alerts.isEnabled(for: .healthy))
	}

	@Test("Memory alerts identify the largest visible process without claiming cause")
	func describesLargestMemoryProcess() {
		var policy_alerts = SmartAlertPolicy()
		let processes_current = [
			ProcessSnapshot(
				id: 20,
				name: "LargestApp",
				cpu_percent: 8,
				memory_bytes: 6_000_000_000,
				thread_count: 10
			),
			ProcessSnapshot(
				id: 21,
				name: "BusyApp",
				cpu_percent: 90,
				memory_bytes: 800_000_000,
				thread_count: 12
			)
		]
		let alert_memory = policy_alerts.evaluate(
			status: .memoryPressure,
			snapshot: makeSnapshot(
				memory_percent: 95,
				processes: processes_current
			),
			at: .now,
			preferences: .standard(is_enabled: true),
			muted_until: nil
		)

		#expect(alert_memory?.body.contains("LargestApp") == true)
		#expect(alert_memory?.body.contains("largest visible process") == true)
		#expect(alert_memory?.body.contains("caused") == false)
	}

	@Test("Stored preferences preserve safe defaults until explicitly changed")
	func loadsStoredPreferences() throws {
		let name_suite = "KagariSmartAlertTests-\(UUID().uuidString)"
		let defaults_test = try #require(UserDefaults(suiteName: name_suite))
		defer {
			defaults_test.removePersistentDomain(forName: name_suite)
		}

		let preferences_default = SmartAlertPreferences.load(
			from: defaults_test,
			is_enabled: true
		)
		defaults_test.set(false, forKey: SmartAlertPreferences.key_overheated)
		defaults_test.set(true, forKey: SmartAlertPreferences.key_fan_boost)
		let preferences_changed = SmartAlertPreferences.load(
			from: defaults_test,
			is_enabled: true
		)

		#expect(preferences_default.alerts_overheated)
		#expect(!preferences_default.alerts_fan_boost)
		#expect(!preferences_changed.alerts_overheated)
		#expect(preferences_changed.alerts_fan_boost)
	}

	@Test("Notification actions open Watch Log or mute alerts for one hour")
	func resolvesNotificationActions() {
		let time_current = Date(timeIntervalSince1970: 1_000)

		let action_open = SmartAlertNotificationAction.resolve(
			SmartAlertNotificationAction.identifier_open_watch_log,
			default_identifier: "default"
		)
		let action_default = SmartAlertNotificationAction.resolve(
			"default",
			default_identifier: "default"
		)
		let action_mute = SmartAlertNotificationAction.resolve(
			SmartAlertNotificationAction.identifier_mute_one_hour,
			default_identifier: "default"
		)
		let action_unknown = SmartAlertNotificationAction.resolve(
			"unknown",
			default_identifier: "default"
		)

		#expect(action_open == .openWatchLog)
		#expect(action_default == .openWatchLog)
		#expect(action_mute == .muteOneHour)
		#expect(
			action_mute.getMutedUntil(at: time_current)
				== time_current.addingTimeInterval(3_600)
		)
		#expect(action_unknown == .ignore)
		#expect(action_open.getMutedUntil(at: time_current) == nil)
	}

	private func makeSnapshot(
		memory_percent: Double = 20,
		thermal_state: ThermalCondition = .nominal,
		processes: [ProcessSnapshot] = []
	) -> SystemSnapshot {
		SystemSnapshot(
			time_sampled: .now,
			cpu_percent: 20,
			gpu_percent: 30,
			memory_percent: memory_percent,
			memory_used_bytes: 5_000_000_000,
			memory_total_bytes: 16_000_000_000,
			disk_free_bytes: 100_000_000_000,
			disk_total_bytes: 500_000_000_000,
			network_download_bytes_per_second: 20_000,
			network_upload_bytes_per_second: 5_000,
			battery_percent: 80,
			is_charging: false,
			temperature_celsius: 70,
			fan_rpm: 1_200,
			thermal_state: thermal_state,
			processes: processes
		)
	}
}
