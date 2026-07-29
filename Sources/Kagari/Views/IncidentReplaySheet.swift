import AppKit
import Charts
import SwiftUI

struct IncidentReplaySheet: View {
	@Environment(\.accessibilityReduceMotion)
	private var should_reduce_motion
	@Environment(\.dismiss) private var dismiss
	@EnvironmentObject private var monitor_system: SystemMonitor
	@State private var did_copy = false

	let incident_id: UUID

	var body: some View {
		ZStack {
			WindowMaterialView()
				.ignoresSafeArea()

			if let error_message = monitor_system.state_watch_log.error_message {
				makeUnavailableState(
					title: "History unavailable",
					detail: error_message,
					icon_name: "exclamationmark.triangle"
				)
			} else if let replay_log = getReplay() {
				makeReplayContent(replay_log)
			} else {
				makeUnavailableState(
					title: "Incident expired",
					detail: "This incident has expired from Watch Log.",
					icon_name: "clock.badge.exclamationmark"
				)
			}
		}
		.frame(minWidth: 680, idealWidth: 780, minHeight: 620, idealHeight: 720)
	}

	private func makeReplayContent(
		_ replay_log: IncidentReplay
	) -> some View {
		VStack(spacing: 0) {
			ScrollView {
				VStack(spacing: 14) {
					IncidentReplayHeader(replay_log: replay_log)
					.glassPanel()
					.accessibilityElement(children: .ignore)
					.accessibilityAddTraits(.isHeader)
					.accessibilityLabel(
						"\(replay_log.incident.status.title) Incident Replay"
					)
					.accessibilityValue(getAccessibilitySummary(replay_log))

					if !replay_log.notices.isEmpty {
						IncidentReplayNotices(
							replay_log: replay_log
						)
					}

					IncidentReplayChart(
						replay_log: replay_log,
						should_reduce_motion: should_reduce_motion
					)

					IncidentReplayValues(replay_log: replay_log)

					IncidentReplayContext(replay_log: replay_log)
				}
				.padding(18)
			}

			Divider()
			makeFooter(replay_log)
		}
	}

	private func makeFooter(_ replay_log: IncidentReplay) -> some View {
		HStack(spacing: 10) {
			Text("Stored locally in the 24-hour Watch Log")
				.font(.caption)
				.foregroundStyle(.secondary)
			Spacer()
			Button {
				copySummary(replay_log.summary)
			} label: {
				Label(
					did_copy ? "Copied" : "Copy Summary",
					systemImage: did_copy ? "checkmark" : "doc.on.doc"
				)
			}
			.keyboardShortcut("c", modifiers: [.command, .shift])
			Button("Done") {
				dismiss()
			}
			.keyboardShortcut(.defaultAction)
		}
		.padding(14)
		.background(.bar)
	}

	private func makeUnavailableState(
		title title_state: String,
		detail detail_state: String,
		icon_name: String
	) -> some View {
		VStack(spacing: 20) {
			ContentUnavailableView {
				Label(title_state, systemImage: icon_name)
			} description: {
				Text(detail_state)
			}
			Button("Done") {
				dismiss()
			}
			.keyboardShortcut(.defaultAction)
		}
		.padding(32)
	}

	private func getReplay() -> IncidentReplay? {
		IncidentReplayBuilder().make(
			incident_id: incident_id,
			state: monitor_system.state_watch_log,
			at: .now
		)
	}

	private func getAccessibilitySummary(
		_ replay_log: IncidentReplay
	) -> String {
		let metric_replay = replay_log.metric_primary
		return [
			"Primary metric \(metric_replay.title)",
			"start \(metric_replay.format(replay_log.value_started))",
			"peak \(metric_replay.format(replay_log.value_peak))",
			"recovery \(metric_replay.format(replay_log.value_recovery))"
		].joined(separator: ", ")
	}

	private func copySummary(_ summary_replay: String) {
		let pasteboard_general = NSPasteboard.general
		pasteboard_general.clearContents()
		pasteboard_general.setString(summary_replay, forType: .string)
		withAnimation(should_reduce_motion ? nil : .easeOut(duration: 0.16)) {
			did_copy = true
		}
	}
}

private struct IncidentReplayHeader: View {
	let replay_log: IncidentReplay

	var body: some View {
		HStack(alignment: .top, spacing: 14) {
			Image(systemName: replay_log.incident.status.icon_name)
				.font(.title2)
				.symbolRenderingMode(.hierarchical)
				.foregroundStyle(replay_log.incident.status.tint)
				.frame(width: 36, height: 36)
				.background(
					replay_log.incident.status.tint.opacity(0.12),
					in: RoundedRectangle(cornerRadius: 10)
				)
			VStack(alignment: .leading, spacing: 5) {
				Text(replay_log.incident.status.title)
					.font(.title2.weight(.semibold))
				Text(getDescription())
					.font(.subheadline)
					.foregroundStyle(.secondary)
					.fixedSize(horizontal: false, vertical: true)
			}
			Spacer(minLength: 18)
			VStack(alignment: .trailing, spacing: 5) {
				Text(
					replay_log.incident.time_started,
					format: .dateTime.month().day().hour().minute()
				)
				.font(.subheadline.monospacedDigit())
				Text(getDurationText())
					.font(.caption.weight(.semibold))
					.foregroundStyle(
						replay_log.incident.time_ended == nil
							? KagariTheme.amber_readable
							: .secondary
					)
			}
		}
		.padding(17)
	}

	private func getDescription() -> String {
		switch replay_log.incident.status {
		case .healthy:
			"System conditions remained healthy."
		case .overheated:
			"macOS reported sustained thermal pressure."
		case .fanBoost:
			"Fan activity rose while Kagari was recording."
		case .memoryPressure:
			"Memory usage crossed the sustained pressure threshold."
		case .lowBattery:
			"Battery level stayed low while the Mac was unplugged."
		case .recovery:
			"System conditions were returning toward normal."
		case .critical:
			"macOS reported critical thermal pressure."
		}
	}

	private func getDurationText() -> String {
		guard let time_ended = replay_log.incident.time_ended else {
			return "Ongoing"
		}
		let seconds_duration = max(
			0,
			time_ended.timeIntervalSince(replay_log.incident.time_started)
		)
		return Duration.seconds(seconds_duration).formatted(
			.units(
				allowed: [.hours, .minutes, .seconds],
				width: .abbreviated,
				maximumUnitCount: 2
			)
		)
	}
}

private struct IncidentReplayNotices: View {
	let replay_log: IncidentReplay

	var body: some View {
		VStack(alignment: .leading, spacing: 9) {
			ForEach(Array(replay_log.notices.enumerated()), id: \.offset) {
				_, notice_replay in
				Label(
					getText(for: notice_replay),
					systemImage: getIconName(for: notice_replay)
				)
				.font(.caption)
				.foregroundStyle(.secondary)
			}
		}
		.padding(14)
		.frame(maxWidth: .infinity, alignment: .leading)
		.dataSurface()
	}

	private func getText(for notice_replay: IncidentReplayNotice) -> String {
		switch notice_replay {
		case .earlierHistoryUnavailable:
			"Earlier history unavailable"
		case .ongoing:
			"Recovery context will appear when available"
		case .recordingRecovery:
			"Still recording recovery context"
		case .metricUnavailable:
			"\(replay_log.metric_primary.title) history unavailable"
		}
	}

	private func getIconName(for notice_replay: IncidentReplayNotice) -> String {
		switch notice_replay {
		case .earlierHistoryUnavailable, .metricUnavailable:
			"exclamationmark.circle"
		case .ongoing, .recordingRecovery:
			"record.circle"
		}
	}
}

private struct IncidentReplayChart: View {
	let replay_log: IncidentReplay
	let should_reduce_motion: Bool

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack {
				Label(
					replay_log.metric_primary.title,
					systemImage: replay_log.metric_primary.icon_name
				)
				.font(.headline)
				.foregroundStyle(replay_log.incident.status.tint)
				Spacer()
				Text("15 min before and after")
					.font(.caption)
					.foregroundStyle(.secondary)
			}

			if replay_log.points.contains(where: { $0.value != nil }) {
				makeChart()
			} else {
				ContentUnavailableView {
					Label(
						"Metric history unavailable",
						systemImage: "chart.xyaxis.line"
					)
				} description: {
					Text(
						"The saved incident context remains available below."
					)
				}
				.frame(height: 230)
			}
		}
		.padding(17)
		.dataSurface()
	}

	private func makeChart() -> some View {
		Chart {
			RectangleMark(
				xStart: .value("Incident start", replay_log.incident.time_started),
				xEnd: .value("Incident end", getIncidentEnd())
			)
			.foregroundStyle(replay_log.incident.status.tint.opacity(0.10))

			ForEach(replay_log.points) { point_replay in
				if let value_metric = point_replay.value {
					LineMark(
						x: .value("Time", point_replay.time_sampled),
						y: .value(replay_log.metric_primary.title, value_metric)
					)
					.foregroundStyle(replay_log.incident.status.tint)
					.lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
					PointMark(
						x: .value("Time", point_replay.time_sampled),
						y: .value(replay_log.metric_primary.title, value_metric)
					)
					.foregroundStyle(replay_log.incident.status.tint)
					.symbolSize(24)
				}
			}

			RuleMark(
				x: .value("Start", replay_log.incident.time_started)
			)
			.foregroundStyle(.secondary)
			.lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))

			if let time_ended = replay_log.incident.time_ended {
				RuleMark(x: .value("End", time_ended))
					.foregroundStyle(.secondary)
					.lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
			}
		}
		.chartXScale(domain: replay_log.time_range)
		.chartYScale(domain: replay_log.metric_primary.getDomain(replay_log.points))
		.chartYAxis {
			AxisMarks(position: .leading)
		}
		.chartXAxis {
			AxisMarks(values: .automatic(desiredCount: 6)) {
				AxisGridLine()
					.foregroundStyle(Color.secondary.opacity(0.14))
				AxisTick()
				AxisValueLabel(format: .dateTime.hour().minute())
			}
		}
		.frame(height: 250)
		.animation(
			should_reduce_motion ? nil : .easeOut(duration: 0.18),
			value: replay_log.points
		)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(
			"\(replay_log.metric_primary.title) Incident Replay timeline"
		)
		.accessibilityValue(getAccessibilityValue())
	}

	private func getIncidentEnd() -> Date {
		replay_log.incident.time_ended
			?? min(Date(), replay_log.time_range.upperBound)
	}

	private func getAccessibilityValue() -> String {
		let metric_replay = replay_log.metric_primary
		return [
			"start \(metric_replay.format(replay_log.value_started))",
			"peak \(metric_replay.format(replay_log.value_peak))",
			"recovery \(metric_replay.format(replay_log.value_recovery))"
		].joined(separator: ", ")
	}
}

private struct IncidentReplayValues: View {
	let replay_log: IncidentReplay

	private let columns_values = [
		GridItem(.flexible(), spacing: 10),
		GridItem(.flexible(), spacing: 10),
		GridItem(.flexible(), spacing: 10)
	]

	var body: some View {
		LazyVGrid(columns: columns_values, spacing: 10) {
			makeCard(title: "START", value: replay_log.value_started)
			makeCard(title: "PEAK", value: replay_log.value_peak)
			makeCard(
				title: "RECOVERY",
				value: replay_log.value_recovery,
				is_recording: replay_log.incident.time_ended == nil
			)
		}
	}

	private func makeCard(
		title title_card: String,
		value value_card: Double?,
		is_recording: Bool = false
	) -> some View {
		VStack(alignment: .leading, spacing: 7) {
			Text(title_card)
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(replay_log.incident.status.tint)
			Text(
				is_recording
					? "Recording"
					: replay_log.metric_primary.format(value_card)
			)
				.font(.title3.weight(.semibold))
				.monospacedDigit()
			Text(replay_log.metric_primary.title)
				.font(.caption)
				.foregroundStyle(.secondary)
		}
		.padding(15)
		.frame(maxWidth: .infinity, alignment: .leading)
		.dataSurface()
	}
}

private struct IncidentReplayContext: View {
	let replay_log: IncidentReplay

	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			Text("CONTEXT")
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(.secondary)

			if let name_process = getProcessName() {
				Label(name_process, systemImage: "app.dashed")
					.font(.subheadline.weight(.semibold))
				Text("Largest relevant visible process, shown as context only.")
					.font(.caption)
					.foregroundStyle(.secondary)
			} else {
				Text("No relevant visible process was saved for this incident.")
					.font(.subheadline)
					.foregroundStyle(.secondary)
			}

			if !replay_log.unavailable_metrics.isEmpty {
				Divider()
				Text(
					"Unavailable: "
						+ replay_log.unavailable_metrics.joined(separator: ", ")
				)
					.font(.caption)
					.foregroundStyle(.secondary)
			}
		}
		.padding(16)
		.frame(maxWidth: .infinity, alignment: .leading)
		.dataSurface()
	}

	private func getProcessName() -> String? {
		guard let name_process = replay_log.incident.process_name,
			!name_process.isEmpty else {
			return nil
		}
		return URL(fileURLWithPath: name_process).lastPathComponent
	}
}

private extension IncidentReplayMetric {
	var icon_name: String {
		switch self {
		case .thermalPressure:
			"thermometer.high"
		case .memory:
			"memorychip"
		case .fan:
			"fan"
		case .battery:
			"battery.25percent"
		}
	}

	func format(_ value_metric: Double?) -> String {
		guard let value_metric else {
			return "Unavailable"
		}
		switch self {
		case .thermalPressure:
			switch Int(value_metric.rounded()) {
			case 0:
				return "Nominal"
			case 1:
				return "Fair"
			case 2:
				return "Serious"
			case 3:
				return "Critical"
			default:
				return "Unavailable"
			}
		case .memory, .battery:
			return MetricFormatter.formatPercent(value_metric)
		case .fan:
			return "\(Int(value_metric.rounded())) RPM"
		}
	}

	func getDomain(
		_ points_replay: [IncidentReplayPoint]
	) -> ClosedRange<Double> {
		switch self {
		case .thermalPressure:
			return -0.25...3.25
		case .memory, .battery:
			return 0...100
		case .fan:
			let value_max = points_replay.compactMap(\.value).max() ?? 4_000
			return 0...max(4_000, value_max * 1.12)
		}
	}
}
