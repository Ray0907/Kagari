import SwiftUI

struct StatusHero: View {
	@AppStorage("characterVisible")
	private var character_visible = true

	let snapshot_current: SystemSnapshot
	let reaction_current: KagariReaction
	var is_compact = false

	var body: some View {
		let summary_health = HealthSummary.make(
			from: snapshot_current,
			reaction: reaction_current
		)

		HStack(spacing: is_compact ? 10 : 16) {
			VStack(alignment: .leading, spacing: is_compact ? 6 : 10) {
				Label(
					reaction_current == .overheated ? "TEMPERATURE" : "HEALTH",
					systemImage: reaction_current == .overheated
						? "thermometer.high"
						: "heart.text.square"
				)
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(summary_health.tint)

				Text(summary_health.title)
					.font(is_compact ? .headline : .title3.weight(.semibold))
					.foregroundStyle(summary_health.tint)

				Text(getPrimaryValue(summary_health))
					.font(
						.system(
							size: is_compact ? 34 : 46,
							weight: .semibold,
							design: .rounded
						)
					)
					.monospacedDigit()
					.contentTransition(.numericText())

				Text(summary_health.detail)
					.font(.caption)
					.foregroundStyle(.secondary)
					.lineLimit(2)
			}
			.frame(maxWidth: .infinity, alignment: .leading)

			if character_visible {
				KagariView(reaction: reaction_current)
					.frame(width: is_compact ? 76 : 116)
					.transition(.opacity.combined(with: .scale(scale: 0.96)))
			}
		}
		.padding(is_compact ? 14 : 17)
		.frame(maxWidth: .infinity, alignment: .leading)
		.frame(minHeight: is_compact ? 140 : 176)
		.background(
			Color(nsColor: .controlBackgroundColor).opacity(0.48),
			in: RoundedRectangle(cornerRadius: 16, style: .continuous)
		)
		.overlay {
			RoundedRectangle(cornerRadius: 16, style: .continuous)
				.strokeBorder(Color.primary.opacity(0.075))
		}
		.accessibilityElement(children: .contain)
	}

	private func getPrimaryValue(_ summary_health: HealthSummary) -> String {
		if reaction_current == .overheated,
			let temperature = snapshot_current.temperature_celsius {
			return MetricFormatter.formatTemperature(temperature)
		}
		return "\(summary_health.score)"
	}
}
