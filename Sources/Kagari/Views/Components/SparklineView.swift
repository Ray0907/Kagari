import SwiftUI

struct SparklineView: View {
	let values_metric: [Double]
	let tint_metric: Color
	var range_metric: ClosedRange<Double>?
	var threshold_warning: Double?

	var body: some View {
		Canvas { context, size in
			guard values_metric.count > 1,
				let value_minimum = values_metric.min(),
				let value_maximum = values_metric.max() else {
				return
			}
			let range_display = range_metric
				?? value_minimum...max(value_minimum + 1, value_maximum)
			let range_value = max(1, range_display.upperBound - range_display.lowerBound)
			let width_step = size.width / CGFloat(values_metric.count - 1)

			if let threshold_warning,
				range_display.contains(threshold_warning) {
				let ratio_threshold = (
					threshold_warning - range_display.lowerBound
				) / range_value
				let position_y = size.height
					- CGFloat(ratio_threshold) * size.height
				var path_threshold = Path()
				path_threshold.move(to: CGPoint(x: 0, y: position_y))
				path_threshold.addLine(
					to: CGPoint(x: size.width, y: position_y)
				)
				context.stroke(
					path_threshold,
					with: .color(KagariTheme.amber.opacity(0.48)),
					style: StrokeStyle(lineWidth: 1, dash: [3, 3])
				)
			}

			var path_line = Path()
			for (index_value, value_metric) in values_metric.enumerated() {
				let position_x = CGFloat(index_value) * width_step
				let value_clamped = min(
					range_display.upperBound,
					max(range_display.lowerBound, value_metric)
				)
				let ratio_y = (
					value_clamped - range_display.lowerBound
				) / range_value
				let position_y = size.height - CGFloat(ratio_y) * size.height
				let point_line = CGPoint(x: position_x, y: position_y)
				if index_value == 0 {
					path_line.move(to: point_line)
				} else {
					path_line.addLine(to: point_line)
				}
			}
			context.stroke(
				path_line,
				with: .color(tint_metric),
				style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
			)

			if let value_latest = values_metric.last,
				let threshold_warning,
				value_latest >= threshold_warning {
				let value_clamped = min(range_display.upperBound, value_latest)
				let ratio_y = (
					value_clamped - range_display.lowerBound
				) / range_value
				let point_latest = CGPoint(
					x: size.width,
					y: size.height - CGFloat(ratio_y) * size.height
				)
				context.fill(
					Path(
						ellipseIn: CGRect(
							x: point_latest.x - 3,
							y: point_latest.y - 3,
							width: 6,
							height: 6
						)
					),
					with: .color(KagariTheme.coral)
				)
			}
		}
		.accessibilityHidden(true)
	}
}
