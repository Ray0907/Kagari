import SwiftUI

struct MetricPresentation: Identifiable {
	let id: String
	let title: String
	let icon: String
	let value: String
	let detail: String
	let tint: Color
	let history: [Double]
	let progress: Double?
	var history_range: ClosedRange<Double>?
	var history_threshold: Double?
	var history_caption: String?
}

enum MetricPresentationFactory {
	static func makePrimary(
		snapshot snapshot_current: SystemSnapshot,
		histories histories_metric: [MetricKind: [Double]]
	) -> [MetricPresentation] {
		let memory_used_text = MetricFormatter.formatBytes(
			snapshot_current.memory_used_bytes
		)
		let memory_total_text = MetricFormatter.formatBytes(
			snapshot_current.memory_total_bytes
		)
		return [
			MetricPresentation(
				id: "cpu",
				title: "CPU",
				icon: "cpu",
				value: MetricFormatter.formatPercent(snapshot_current.cpu_percent),
				detail: getTemperatureDetail(snapshot_current.temperature_celsius),
				tint: KagariTheme.mint,
				history: histories_metric[.cpu, default: []],
				progress: nil,
				history_range: 0...100,
				history_threshold: 85,
				history_caption: "0–100% · last 96 s"
			),
			MetricPresentation(
				id: "gpu",
				title: "GPU",
				icon: "display",
				value: MetricFormatter.formatPercent(snapshot_current.gpu_percent),
				detail: snapshot_current.gpu_percent == nil
					? "Hardware counter unavailable"
					: "Device utilization",
				tint: KagariTheme.amber,
				history: histories_metric[.gpu, default: []],
				progress: nil,
				history_range: 0...100,
				history_threshold: 90,
				history_caption: "0–100% · last 96 s"
			),
			MetricPresentation(
				id: "memory",
				title: "Memory",
				icon: "memorychip",
				value: MetricFormatter.formatPercent(snapshot_current.memory_percent),
				detail: "\(memory_used_text) of \(memory_total_text)",
				tint: KagariTheme.blue,
				history: histories_metric[.memory, default: []],
				progress: snapshot_current.memory_percent / 100,
				history_range: nil,
				history_threshold: 88,
				history_caption: "0–100% capacity"
			)
		]
	}

	static func makeSecondary(
		snapshot snapshot_current: SystemSnapshot,
		histories histories_metric: [MetricKind: [Double]]
	) -> [MetricPresentation] {
		let progress_disk = snapshot_current.disk_total_bytes > 0
			? 1 - Double(snapshot_current.disk_free_bytes)
				/ Double(snapshot_current.disk_total_bytes)
			: nil
		let disk_free_text = MetricFormatter.formatBytes(
			snapshot_current.disk_free_bytes
		)
		let disk_total_text = MetricFormatter.formatBytes(
			snapshot_current.disk_total_bytes
		)
		let upload_text = MetricFormatter.formatRate(
			snapshot_current.network_upload_bytes_per_second
		)
		return [
			MetricPresentation(
				id: "disk",
				title: "Disk",
				icon: "internaldrive",
				value: "\(disk_free_text) Free",
				detail: "\(disk_total_text) total",
				tint: KagariTheme.blue,
				history: [],
				progress: progress_disk,
				history_range: nil,
				history_threshold: nil,
				history_caption: "0–100% capacity"
			),
			MetricPresentation(
				id: "network",
				title: "Network",
				icon: "network",
				value: MetricFormatter.formatRate(
					snapshot_current.network_download_bytes_per_second
				),
				detail: "Up \(upload_text)",
				tint: KagariTheme.blue,
				history: histories_metric[.network, default: []],
				progress: nil,
				history_range: nil,
				history_threshold: nil,
				history_caption: "Auto scale · last 96 s"
			)
		]
	}

	static func makeSensorCards(
		snapshot snapshot_current: SystemSnapshot,
		histories histories_metric: [MetricKind: [Double]]
	) -> [MetricPresentation] {
		[
			MetricPresentation(
				id: "temperature",
				title: "Temperature",
				icon: "thermometer.medium",
				value: MetricFormatter.formatTemperature(
					snapshot_current.temperature_celsius
				),
				detail: "Thermal state: \(snapshot_current.thermal_state.rawValue)",
				tint: getTemperatureTint(snapshot_current),
				history: histories_metric[.temperature, default: []],
				progress: nil,
				history_range: 20...110,
				history_threshold: 90,
				history_caption: "20–110 °C · last 96 s"
			),
			MetricPresentation(
				id: "fans",
				title: "Fans",
				icon: "fan",
				value: MetricFormatter.formatRPM(snapshot_current.fan_rpm),
				detail: snapshot_current.fan_rpm == nil
					? "SMC counter unavailable"
					: "Current maximum speed",
				tint: KagariTheme.amber,
				history: histories_metric[.fan, default: []],
				progress: nil,
				history_range: nil,
				history_threshold: 4_500,
				history_caption: "RPM · last 96 s"
			),
			MetricPresentation(
				id: "battery",
				title: "Battery",
				icon: snapshot_current.is_charging
					? "battery.100percent.bolt"
					: "battery.100percent",
				value: MetricFormatter.formatPercent(snapshot_current.battery_percent),
				detail: getBatteryDetail(snapshot_current),
				tint: KagariTheme.mint,
				history: [],
				progress: snapshot_current.battery_percent.map { $0 / 100 },
				history_range: nil,
				history_threshold: nil,
				history_caption: "0–100% capacity"
			)
		]
	}

	private static func getTemperatureDetail(
		_ temperature_celsius: Double?
	) -> String {
		guard temperature_celsius != nil else {
			return "Sensor unavailable"
		}
		return MetricFormatter.formatTemperature(temperature_celsius)
	}

	private static func getTemperatureTint(
		_ snapshot_current: SystemSnapshot
	) -> Color {
		if snapshot_current.thermal_state == .critical
			|| snapshot_current.temperature_celsius.map({ $0 >= 90 }) == true {
			return KagariTheme.coral
		}
		if snapshot_current.thermal_state == .serious
			|| snapshot_current.temperature_celsius.map({ $0 >= 82 }) == true {
			return KagariTheme.amber
		}
		return KagariTheme.mint
	}

	private static func getBatteryDetail(
		_ snapshot_current: SystemSnapshot
	) -> String {
		guard snapshot_current.battery_percent != nil else {
			return "No internal battery"
		}
		return snapshot_current.is_charging ? "Charging" : "On battery"
	}
}
