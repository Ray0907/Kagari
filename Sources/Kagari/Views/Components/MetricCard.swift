import SwiftUI

struct MetricCard: View {
	let title_metric: String
	let icon_metric: String
	let value_metric: String
	let detail_metric: String
	let tint_metric: Color
	var values_history: [Double] = []
	var progress_metric: Double?
	var range_history: ClosedRange<Double>?
	var threshold_history: Double?
	var caption_history: String?
	var is_compact = false

	var body: some View {
		VStack(alignment: .leading, spacing: is_compact ? 8 : 12) {
			HStack(spacing: 7) {
				Image(systemName: icon_metric)
					.symbolRenderingMode(.hierarchical)
				Text(title_metric.uppercased())
					.font(.caption.weight(.semibold))
					.tracking(0.8)
				Spacer(minLength: 4)
			}
			.foregroundStyle(tint_metric)

			Text(value_metric)
				.font(
					.system(
						size: is_compact ? 25 : 32,
						weight: .semibold,
						design: .rounded
					)
				)
				.monospacedDigit()
				.contentTransition(.numericText())

			if let progress_metric {
				ProgressView(value: min(1, max(0, progress_metric)))
					.tint(tint_metric)
					.controlSize(.small)
			} else if !values_history.isEmpty {
				SparklineView(
					values_metric: values_history,
					tint_metric: tint_metric,
					range_metric: range_history,
					threshold_warning: threshold_history
				)
				.frame(height: is_compact ? 24 : 38)
			} else {
				Spacer()
					.frame(height: is_compact ? 24 : 38)
			}

			if let caption_history {
				Text(caption_history)
					.font(.system(size: is_compact ? 9 : 10))
					.foregroundStyle(.tertiary)
					.lineLimit(1)
			}

			Text(detail_metric)
				.font(.caption)
				.foregroundStyle(.secondary)
				.lineLimit(1)
		}
		.padding(is_compact ? 14 : 17)
		.frame(maxWidth: .infinity, alignment: .leading)
		.frame(minHeight: is_compact ? 130 : 176)
		.dataSurface()
		.accessibilityElement(children: .combine)
		.accessibilityLabel(
			"\(title_metric), \(value_metric), \(detail_metric)"
		)
	}
}
