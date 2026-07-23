import SwiftUI

struct SparklineView: View {
	let values_metric: [Double]
	let tint_metric: Color

	var body: some View {
		Canvas { context, size in
			guard values_metric.count > 1,
				let value_minimum = values_metric.min(),
				let value_maximum = values_metric.max() else {
				return
			}
			let range_value = max(1, value_maximum - value_minimum)
			let width_step = size.width / CGFloat(values_metric.count - 1)
			var path_line = Path()
			for (index_value, value_metric) in values_metric.enumerated() {
				let position_x = CGFloat(index_value) * width_step
				let ratio_y = (value_metric - value_minimum) / range_value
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
		}
		.accessibilityHidden(true)
	}
}
