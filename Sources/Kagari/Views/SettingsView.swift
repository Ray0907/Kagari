import SwiftUI

struct SettingsView: View {
	@EnvironmentObject private var monitor_system: SystemMonitor

	@AppStorage("characterVisible")
	private var character_visible = true

	@AppStorage("characterReactionsEnabled")
	private var pointer_reactions_enabled = true

	@AppStorage("characterStateReactionsEnabled")
	private var state_reactions_enabled = true

	@AppStorage("menuBarMetric")
	private var menu_bar_metric_raw = MenuBarMetric.cpu.rawValue

	@AppStorage(SmartAlertPreferences.key_overheated)
	private var alerts_overheated = true

	@AppStorage(SmartAlertPreferences.key_memory_pressure)
	private var alerts_memory_pressure = true

	@AppStorage(SmartAlertPreferences.key_fan_boost)
	private var alerts_fan_boost = false

	@AppStorage(SmartAlertPreferences.key_low_battery)
	private var alerts_low_battery = false

	@State private var is_showing_clear_confirmation = false

	var body: some View {
		Form {
			Section("Menu bar") {
				Picker("Live metric", selection: $menu_bar_metric_raw) {
					ForEach(MenuBarMetric.allCases) { metric_menu in
						Text(metric_menu.title)
							.tag(metric_menu.rawValue)
					}
				}
			}

			Section("Watch Log") {
				Toggle(
					"Keep a 24-hour local history",
					isOn: Binding(
						get: { monitor_system.is_watch_log_enabled },
						set: { monitor_system.setWatchLogEnabled($0) }
					)
				)
				LabeledContent("Retention", value: "24 hours")
				Text(
					"One-minute metric summaries stay on this Mac. Process names "
						+ "are saved only when a system status incident occurs."
				)
				.font(.caption)
				.foregroundStyle(.secondary)
				Button("Clear Watch Log…", role: .destructive) {
					is_showing_clear_confirmation = true
				}
				.disabled(
					monitor_system.state_watch_log.samples.isEmpty
						&& monitor_system.state_watch_log.incidents.isEmpty
				)
			}

			Section("Smart Alerts") {
				Toggle(
					"Notify me when my Mac needs attention",
					isOn: Binding(
						get: { monitor_system.is_smart_alerts_enabled },
						set: { is_enabled in
							Task {
								await monitor_system.setSmartAlertsEnabled(is_enabled)
							}
						}
					)
				)
				Toggle("Overheated", isOn: $alerts_overheated)
					.disabled(!monitor_system.is_smart_alerts_enabled)
				Toggle("Memory pressure", isOn: $alerts_memory_pressure)
					.disabled(!monitor_system.is_smart_alerts_enabled)
				Toggle("Fan boost", isOn: $alerts_fan_boost)
					.disabled(!monitor_system.is_smart_alerts_enabled)
				Toggle("Low battery", isOn: $alerts_low_battery)
					.disabled(!monitor_system.is_smart_alerts_enabled)
				Text(smartAlertStatus)
					.font(.caption)
					.foregroundStyle(.secondary)
			}

			Section("Kagari") {
				Toggle("Show the status companion", isOn: $character_visible)
				Toggle("React to system status", isOn: $state_reactions_enabled)
					.disabled(!character_visible)
				Toggle(
					"Enable pointer and press reactions",
					isOn: $pointer_reactions_enabled
				)
				.disabled(!character_visible)
			}

			Section("Privacy") {
				LabeledContent("Telemetry", value: "Off")
				LabeledContent("Smart Alerts", value: "Local notifications")
				LabeledContent(
					"Metric storage",
					value: monitor_system.is_watch_log_enabled
						? "24 hours on device"
						: "Watch Log paused"
				)
				Text(
					"Kagari samples system counters locally and does not send "
						+ "metrics over the network."
				)
				.font(.caption)
				.foregroundStyle(.secondary)
			}

			Section("Sensor availability") {
				Text(
					"GPU, temperature, and fan values depend on counters exposed "
						+ "by the current Mac. Unavailable values remain clearly "
						+ "labeled instead of being estimated."
				)
				.font(.caption)
				.foregroundStyle(.secondary)
			}
		}
		.formStyle(.grouped)
		.frame(width: 500, height: 700)
		.task {
			await monitor_system.refreshSmartAlertAuthorization()
		}
		.alert(
			"Clear Watch Log?",
			isPresented: $is_showing_clear_confirmation
		) {
			Button("Cancel", role: .cancel) {}
			Button("Clear", role: .destructive) {
				Task {
					await monitor_system.clearWatchLog()
				}
			}
		} message: {
			Text("This permanently removes the local metric summaries and incidents.")
		}
	}

	private var smartAlertStatus: String {
		switch monitor_system.state_smart_alert_authorization {
		case .notDetermined:
			return "Permission is requested only when Smart Alerts are enabled."
		case .authorized:
			return "Alerts are delivered locally. Critical thermal alerts stay on."
		case .denied:
			return "Notifications are disabled in macOS System Settings."
		}
	}
}
