import SwiftUI

struct SettingsView: View {
	@AppStorage("characterVisible")
	private var character_visible = true

	@AppStorage("characterReactionsEnabled")
	private var pointer_reactions_enabled = true

	@AppStorage("characterStateReactionsEnabled")
	private var state_reactions_enabled = true

	@AppStorage("menuBarMetric")
	private var menu_bar_metric_raw = MenuBarMetric.cpu.rawValue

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
				LabeledContent("Metric storage", value: "In memory only")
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
		.frame(width: 480, height: 430)
	}
}
