import SwiftUI

struct StatusHero: View {
	@Environment(\.accessibilityReduceMotion)
	private var should_reduce_motion

	@AppStorage("characterVisible")
	private var character_visible = true

	@AppStorage("characterStateReactionsEnabled")
	private var state_reactions_enabled = true

	let snapshot_current: SystemSnapshot
	let reaction_current: KagariReaction
	var is_compact = false

	var body: some View {
		let summary_health = HealthSummary.make(
			from: snapshot_current,
			reaction: reaction_current
		)
		let reaction_character = state_reactions_enabled
			? reaction_current
			: KagariReaction.healthy
		let is_critical = snapshot_current.thermal_state == .critical

		HStack(spacing: is_compact ? 10 : 16) {
			VStack(alignment: .leading, spacing: is_compact ? 6 : 10) {
				Label(
					getStatusLabel(is_critical: is_critical),
					systemImage: getStatusIcon(is_critical: is_critical)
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

			if character_visible && !is_critical {
				KagariView(reaction: reaction_character)
					.id(
						should_reduce_motion
							? reaction_character.rawValue
							: "continuous"
					)
					.frame(width: is_compact ? 76 : 116)
					.transition(
						should_reduce_motion
							? .opacity
							: .opacity.combined(with: .scale(scale: 0.96))
					)
			}
		}
		.padding(is_compact ? 14 : 17)
		.frame(maxWidth: .infinity, alignment: .leading)
		.frame(minHeight: is_compact ? 140 : 176)
		.dataSurface()
		.accessibilityElement(children: .contain)
	}

	private func getPrimaryValue(_ summary_health: HealthSummary) -> String {
		if (reaction_current == .overheated
			|| snapshot_current.thermal_state == .critical),
			let temperature = snapshot_current.temperature_celsius {
			return MetricFormatter.formatTemperature(temperature)
		}
		return "\(summary_health.score)"
	}

	private func getStatusLabel(is_critical: Bool) -> String {
		if is_critical {
			return "THERMAL PRESSURE"
		}
		return reaction_current == .overheated ? "TEMPERATURE" : "HEALTH"
	}

	private func getStatusIcon(is_critical: Bool) -> String {
		if is_critical {
			return "exclamationmark.triangle.fill"
		}
		return reaction_current == .overheated
			? "thermometer.high"
			: "heart.text.square"
	}
}
