import Charts
import SwiftUI

private enum WatchLogPeriod: String, CaseIterable, Identifiable {
	case hour = "1 Hour"
	case day = "24 Hours"

	var id: String { rawValue }

	var duration: TimeInterval {
		switch self {
		case .hour:
			60 * 60
		case .day:
			24 * 60 * 60
		}
	}

	func getTimeRange(at time_current: Date) -> ClosedRange<Date> {
		time_current.addingTimeInterval(-duration)...time_current
	}
}

private enum WatchLogMetric: String, CaseIterable, Identifiable {
	case cpu = "CPU"
	case memory = "Memory"
	case temperature = "Temperature"

	var id: String { rawValue }

	var icon_name: String {
		switch self {
		case .cpu:
			"cpu"
		case .memory:
			"memorychip"
		case .temperature:
			"thermometer.medium"
		}
	}

	var tint: Color {
		switch self {
		case .cpu:
			KagariTheme.mint_readable
		case .memory:
			KagariTheme.blue_readable
		case .temperature:
			KagariTheme.amber_readable
		}
	}

	var domain: ClosedRange<Double> {
		switch self {
		case .cpu, .memory:
			0...100
		case .temperature:
			20...110
		}
	}

	var threshold: Double {
		switch self {
		case .cpu:
			85
		case .memory:
			88
		case .temperature:
			90
		}
	}

	func getValue(from sample_log: WatchLogSample) -> Double? {
		switch self {
		case .cpu:
			sample_log.cpu_average
		case .memory:
			sample_log.memory_average
		case .temperature:
			sample_log.temperature_average
		}
	}

	func getPeak(from sample_log: WatchLogSample) -> Double? {
		switch self {
		case .cpu:
			sample_log.cpu_peak
		case .memory:
			sample_log.memory_peak
		case .temperature:
			sample_log.temperature_peak
		}
	}

	func format(_ value_metric: Double) -> String {
		switch self {
		case .cpu, .memory:
			MetricFormatter.formatPercent(value_metric)
		case .temperature:
			MetricFormatter.formatTemperature(value_metric)
		}
	}
}

struct WatchLogView: View {
	@EnvironmentObject private var monitor_system: SystemMonitor
	@State private var period_selected = WatchLogPeriod.day
	@State private var metric_selected = WatchLogMetric.cpu
	@State private var selection_incident: IncidentReplaySelection?

	var body: some View {
		let time_current = Date()
		let time_range = period_selected.getTimeRange(at: time_current)
		let samples_visible = getVisibleSamples(at: time_current)
		let incidents_visible = getVisibleIncidents(at: time_current)

		VStack(spacing: 12) {
			header
			if let error_message = monitor_system.state_watch_log.error_message {
				WatchLogNotice(
					title: "History unavailable",
					detail: error_message,
					icon_name: "exclamationmark.triangle"
				)
			} else if !monitor_system.is_watch_log_enabled {
				WatchLogNotice(
					title: "Recording paused",
					detail: "Existing Watch Log history remains stored on this Mac.",
					icon_name: "pause.circle"
				)
			}
			if samples_visible.isEmpty {
				emptyState
			} else {
				WatchLogSummary(
					samples_log: samples_visible,
					incidents_log: incidents_visible,
					metric_selected: metric_selected
				)
				WatchLogChartPanel(
					samples_log: samples_visible,
					incidents_log: incidents_visible,
					metric_selected: metric_selected,
					time_range: time_range
				)
				WatchLogIncidentList(
					incidents_log: incidents_visible,
					time_current: time_current,
					on_select: { id_incident in
						selection_incident = IncidentReplaySelection(
							id: id_incident
						)
					}
				)
			}
		}
		.sheet(item: $selection_incident) { selection_incident in
			IncidentReplaySheet(incident_id: selection_incident.id)
		}
	}

	private var header: some View {
		HStack(spacing: 12) {
			VStack(alignment: .leading, spacing: 3) {
				Text("Watch Log")
					.font(.title2.weight(.semibold))
				Text("One-minute summaries and meaningful system-state changes")
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			Spacer()
			VStack(alignment: .leading, spacing: 4) {
				Text("METRIC")
					.font(.caption2.weight(.semibold))
					.foregroundStyle(.secondary)
				Picker("Metric", selection: $metric_selected) {
					ForEach(WatchLogMetric.allCases) { metric_log in
						Label(metric_log.rawValue, systemImage: metric_log.icon_name)
							.tag(metric_log)
					}
				}
				.labelsHidden()
				.frame(width: 175)
			}
			VStack(alignment: .leading, spacing: 4) {
				Text("PERIOD")
					.font(.caption2.weight(.semibold))
					.foregroundStyle(.secondary)
				Picker("Period", selection: $period_selected) {
					ForEach(WatchLogPeriod.allCases) { period_log in
						Text(period_log.rawValue)
							.tag(period_log)
					}
				}
				.pickerStyle(.segmented)
				.labelsHidden()
				.frame(width: 180)
			}
		}
		.padding(17)
		.glassPanel()
	}

	private var emptyState: some View {
		ContentUnavailableView {
			Label("Building your Watch Log", systemImage: "chart.xyaxis.line")
		} description: {
			Text("Kagari adds one local summary each minute while it is running.")
		} actions: {
			if !monitor_system.is_watch_log_enabled {
				Button("Resume Recording") {
					monitor_system.setWatchLogEnabled(true)
				}
			}
		}
		.frame(maxWidth: .infinity, minHeight: 320)
		.dataSurface()
	}

	private func getVisibleSamples(at time_current: Date) -> [WatchLogSample] {
		let time_cutoff = time_current.addingTimeInterval(-period_selected.duration)
		return monitor_system.state_watch_log.samples.filter {
			$0.time_bucket >= time_cutoff
		}
	}

	private func getVisibleIncidents(at time_current: Date) -> [WatchLogIncident] {
		let time_cutoff = time_current.addingTimeInterval(-period_selected.duration)
		return monitor_system.state_watch_log.incidents.filter { incident_log in
			(incident_log.time_ended ?? time_current) >= time_cutoff
		}
	}
}

private struct WatchLogNotice: View {
	let title: String
	let detail: String
	let icon_name: String

	var body: some View {
		HStack(spacing: 10) {
			Image(systemName: icon_name)
				.foregroundStyle(KagariTheme.amber_readable)
			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.font(.subheadline.weight(.semibold))
				Text(detail)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			Spacer()
			SettingsLink {
				Text("Settings")
			}
		}
		.padding(14)
		.dataSurface()
	}
}

private struct WatchLogSummary: View {
	let samples_log: [WatchLogSample]
	let incidents_log: [WatchLogIncident]
	let metric_selected: WatchLogMetric

	var body: some View {
		HStack(spacing: 12) {
			makeCard(
				title: "AVERAGE",
				value: getAverageText(),
				detail: metric_selected.rawValue,
				tint: metric_selected.tint
			)
			makeCard(
				title: "PEAK",
				value: getPeakText(),
				detail: metric_selected.rawValue,
				tint: metric_selected.tint
			)
			makeCard(
				title: "INCIDENTS",
				value: "\(incidents_log.count)",
				detail: incidents_log.isEmpty ? "All clear" : "In selected period",
				tint: incidents_log.isEmpty
					? KagariTheme.mint_readable
					: KagariTheme.amber_readable
			)
		}
	}

	private func getAverageText() -> String {
		let values_metric = samples_log.compactMap {
			metric_selected.getValue(from: $0)
		}
		guard !values_metric.isEmpty else {
			return "Unavailable"
		}
		let value_average = values_metric.reduce(0, +) / Double(values_metric.count)
		return metric_selected.format(value_average)
	}

	private func getPeakText() -> String {
		let values_metric = samples_log.compactMap {
			metric_selected.getPeak(from: $0)
		}
		guard let value_peak = values_metric.max() else {
			return "Unavailable"
		}
		return metric_selected.format(value_peak)
	}

	private func makeCard(
		title title_card: String,
		value value_card: String,
		detail detail_card: String,
		tint tint_card: Color
	) -> some View {
		VStack(alignment: .leading, spacing: 7) {
			Text(title_card)
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(tint_card)
			Text(value_card)
				.font(.title2.weight(.semibold))
				.monospacedDigit()
			Text(detail_card)
				.font(.caption)
				.foregroundStyle(.secondary)
		}
		.padding(16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.dataSurface()
	}
}

private struct WatchLogChartPanel: View {
	let samples_log: [WatchLogSample]
	let incidents_log: [WatchLogIncident]
	let metric_selected: WatchLogMetric
	let time_range: ClosedRange<Date>

	var body: some View {
		VStack(alignment: .leading, spacing: 14) {
			HStack {
				Label(metric_selected.rawValue, systemImage: metric_selected.icon_name)
					.font(.headline)
					.foregroundStyle(metric_selected.tint)
				Spacer()
				Text("Dashed line marks the warning reference")
					.font(.caption)
					.foregroundStyle(.secondary)
			}
			Chart {
				RuleMark(y: .value("Warning", metric_selected.threshold))
					.foregroundStyle(KagariTheme.amber_readable.opacity(0.45))
					.lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
				ForEach(samples_log) { sample_log in
					if let value_metric = metric_selected.getValue(from: sample_log) {
						LineMark(
							x: .value("Time", sample_log.time_bucket),
							y: .value(metric_selected.rawValue, value_metric)
						)
						.foregroundStyle(metric_selected.tint)
						.lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
						PointMark(
							x: .value("Time", sample_log.time_bucket),
							y: .value(metric_selected.rawValue, value_metric)
						)
						.foregroundStyle(metric_selected.tint)
						.symbolSize(22)
					}
				}
				ForEach(incidents_log) { incident_log in
					RuleMark(
						x: .value("Incident", incident_log.time_started)
					)
					.foregroundStyle(incident_log.status.tint.opacity(0.72))
					.lineStyle(StrokeStyle(lineWidth: 1.25))
				}
			}
			.chartYScale(domain: metric_selected.domain)
			.chartXScale(domain: time_range)
			.chartYAxis {
				AxisMarks(position: .leading)
			}
			.chartXAxis {
				AxisMarks(values: .automatic(desiredCount: 6)) {
					AxisGridLine()
					.foregroundStyle(Color.secondary.opacity(0.15))
					AxisTick()
					AxisValueLabel(format: .dateTime.hour().minute())
				}
			}
			.frame(height: 230)
			.accessibilityLabel("\(metric_selected.rawValue) Watch Log chart")
		}
		.padding(17)
		.dataSurface()
	}
}

private struct WatchLogIncidentList: View {
	let incidents_log: [WatchLogIncident]
	let time_current: Date
	let on_select: (UUID) -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			Text("INCIDENTS")
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(.secondary)
				.padding(.bottom, 10)
			if incidents_log.isEmpty {
				Label("No incidents in this period", systemImage: "checkmark.circle")
					.font(.subheadline)
					.foregroundStyle(KagariTheme.mint_readable)
					.frame(maxWidth: .infinity, alignment: .leading)
					.padding(.vertical, 10)
			} else {
				ForEach(incidents_log.reversed()) { incident_log in
					WatchLogIncidentRow(
						incident_log: incident_log,
						time_current: time_current,
						on_select: on_select
					)
				}
			}
		}
		.padding(16)
		.dataSurface()
	}
}

private struct WatchLogIncidentRow: View {
	let incident_log: WatchLogIncident
	let time_current: Date
	let on_select: (UUID) -> Void

	var body: some View {
		Button {
			on_select(incident_log.id)
		} label: {
			HStack(spacing: 12) {
				Image(systemName: incident_log.status.icon_name)
					.symbolRenderingMode(.hierarchical)
					.foregroundStyle(incident_log.status.tint)
					.frame(width: 24)
				VStack(alignment: .leading, spacing: 3) {
					Text(incident_log.status.title)
						.font(.subheadline.weight(.semibold))
					Text(getDetail())
						.font(.caption)
						.foregroundStyle(.secondary)
						.lineLimit(1)
				}
				Spacer()
				VStack(alignment: .trailing, spacing: 3) {
					Text(
						incident_log.time_started,
						format: .dateTime.hour().minute()
					)
					.font(.caption.monospacedDigit())
					Text(getDurationText())
						.font(.caption2)
						.foregroundStyle(.secondary)
				}
				Image(systemName: "chevron.right")
					.font(.caption.weight(.semibold))
					.foregroundStyle(.tertiary)
			}
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.padding(.vertical, 9)
		.overlay(alignment: .bottom) {
			Divider().opacity(0.4)
		}
		.accessibilityLabel(
			getAccessibilityLabel()
		)
		.accessibilityHint("Open Incident Replay")
	}

	private func getDetail() -> String {
		var details_incident = [
			"CPU peak \(MetricFormatter.formatPercent(incident_log.cpu_peak))",
			"memory \(MetricFormatter.formatPercent(incident_log.memory_peak))"
		]
		if let process_name = incident_log.process_name {
			details_incident.append("top process \(process_name)")
		}
		return details_incident.joined(separator: " · ")
	}

	private func getDurationText() -> String {
		guard let time_ended = incident_log.time_ended else {
			return "Ongoing"
		}
		let duration_incident = max(
			0,
			time_ended.timeIntervalSince(incident_log.time_started)
		)
		return Duration.seconds(duration_incident).formatted(
			.units(
				allowed: [.hours, .minutes, .seconds],
				width: .abbreviated,
				maximumUnitCount: 2
			)
		)
	}

	private func getAccessibilityLabel() -> String {
		let time_started = incident_log.time_started.formatted(
			date: .omitted,
			time: .shortened
		)
		return [
			incident_log.status.title,
			"started \(time_started)",
			getDetail(),
			getDurationText()
		].joined(separator: ", ")
	}
}

private struct IncidentReplaySelection: Identifiable {
	let id: UUID
}

extension WatchLogStatus {
	var tint: Color {
		switch self {
		case .critical, .overheated:
			KagariTheme.coral
		case .fanBoost, .memoryPressure, .lowBattery:
			KagariTheme.amber_readable
		case .healthy, .recovery:
			KagariTheme.mint_readable
		}
	}
}
