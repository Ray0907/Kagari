import Foundation

enum MenuBarMetric: String, CaseIterable, Identifiable {
	case cpu
	case memory
	case temperature
	case network

	var id: String { rawValue }

	var title: String {
		switch self {
		case .cpu:
			"CPU"
		case .memory:
			"Memory"
		case .temperature:
			"Temperature"
		case .network:
			"Download"
		}
	}

	func getValue(from snapshot_current: SystemSnapshot) -> String {
		switch self {
		case .cpu:
			MetricFormatter.formatPercent(snapshot_current.cpu_percent)
		case .memory:
			MetricFormatter.formatPercent(snapshot_current.memory_percent)
		case .temperature:
			MetricFormatter.formatTemperature(snapshot_current.temperature_celsius)
		case .network:
			MetricFormatter.formatRate(
				snapshot_current.network_download_bytes_per_second
			)
		}
	}
}
