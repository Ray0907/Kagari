import Foundation

enum MetricFormatter {
	static func formatBytes(_ count_bytes: UInt64) -> String {
		formatDecimal(Double(count_bytes), units: [
			(1_000_000_000_000, "TB"),
			(1_000_000_000, "GB"),
			(1_000_000, "MB"),
			(1_000, "KB")
		], fallback: "B")
	}

	static func formatRate(_ count_bytes_per_second: Double) -> String {
		let value_text = formatDecimal(count_bytes_per_second, units: [
			(1_000_000_000, "GB"),
			(1_000_000, "MB"),
			(1_000, "KB")
		], fallback: "B")
		return "\(value_text)/s"
	}

	static func formatPercent(_ value_percent: Double?) -> String {
		guard let value_percent else {
			return "Unavailable"
		}
		return "\(Int(value_percent.rounded()))%"
	}

	static func formatTemperature(_ temperature_celsius: Double?) -> String {
		guard let temperature_celsius else {
			return "Unavailable"
		}
		return "\(Int(temperature_celsius.rounded()))°C"
	}

	static func formatRPM(_ speed_rpm: Double?) -> String {
		guard let speed_rpm else {
			return "Unavailable"
		}
		return "\(Int(speed_rpm.rounded())) RPM"
	}

	private static func formatDecimal(
		_ value: Double,
		units: [(threshold: Double, suffix: String)],
		fallback: String
	) -> String {
		for unit in units where value >= unit.threshold {
			let value_scaled = value / unit.threshold
			let value_text = value_scaled < 10
				? String(format: "%.1f", value_scaled)
				: String(format: "%.0f", value_scaled)
			return "\(value_text.replacingOccurrences(of: ".0", with: "")) \(unit.suffix)"
		}
		return "\(Int(value.rounded())) \(fallback)"
	}
}
