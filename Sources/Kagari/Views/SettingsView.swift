import SwiftUI

struct SettingsView: View {
	@AppStorage("characterVisible")
	private var character_visible = true

	@AppStorage("characterReactionsEnabled")
	private var reactions_enabled = true

	var body: some View {
		Form {
			Section("Kagari") {
				Toggle("Show the status companion", isOn: $character_visible)
				Toggle("Enable pointer and press reactions", isOn: $reactions_enabled)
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
		.frame(width: 480, height: 360)
	}
}
