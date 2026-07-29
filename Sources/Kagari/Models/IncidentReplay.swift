import Foundation

enum IncidentReplayMetric: Equatable, Sendable {
	case thermalPressure
	case memory
	case fan
	case battery

	var title: String {
		switch self {
		case .thermalPressure:
			"Thermal Pressure"
		case .memory:
			"Memory"
		case .fan:
			"Fan"
		case .battery:
			"Battery"
		}
	}
}

enum IncidentReplayNotice: Equatable, Sendable {
	case earlierHistoryUnavailable
	case ongoing
	case recordingRecovery
	case metricUnavailable
}

struct IncidentReplayPoint: Identifiable, Equatable, Sendable {
	let time_sampled: Date
	let value: Double?

	var id: Date { time_sampled }
}

struct IncidentReplay: Equatable, Sendable {
	let incident: WatchLogIncident
	let metric_primary: IncidentReplayMetric
	let time_range: ClosedRange<Date>
	let points: [IncidentReplayPoint]
	let value_started: Double?
	let value_peak: Double?
	let value_recovery: Double?
	let notices: [IncidentReplayNotice]
	let unavailable_metrics: [String]
	let summary: String
}

struct IncidentReplayBuilder {
	private let duration_context: TimeInterval = 15 * 60
	private let time_zone: TimeZone

	init(time_zone: TimeZone = .current) {
		self.time_zone = time_zone
	}

	func make(
		incident_id id_incident: UUID,
		state state_log: WatchLogState,
		at time_current: Date
	) -> IncidentReplay? {
		guard let index_incident = state_log.incidents.firstIndex(
			where: { $0.id == id_incident }
		) else {
			return nil
		}
		let incident_log = state_log.incidents[index_incident]
		let metric_primary = getMetric(
			for: incident_log,
			at: index_incident,
			in: state_log.incidents
		)
		let range_replay = getTimeRange(
			for: incident_log,
			at: time_current
		)
		let samples_ordered = state_log.samples.sorted {
			$0.time_bucket < $1.time_bucket
		}
		let points_replay: [IncidentReplayPoint] = samples_ordered.compactMap {
			sample_log -> IncidentReplayPoint? in
			guard range_replay.contains(sample_log.time_bucket) else {
				return nil
			}
			return IncidentReplayPoint(
				time_sampled: sample_log.time_bucket,
				value: getValue(for: metric_primary, from: sample_log)
			)
		}
		let values_incident = points_replay.filter {
			$0.time_sampled >= incident_log.time_started
				&& $0.time_sampled <= (incident_log.time_ended ?? time_current)
		}
		let values_recovery = points_replay.filter {
			guard let time_ended = incident_log.time_ended else {
				return false
			}
			return $0.time_sampled >= time_ended
		}
		let value_started = values_incident.compactMap { $0.value }.first
		let value_peak = values_incident.compactMap { $0.value }.max()
		let value_recovery = values_recovery.compactMap { $0.value }.last
		let has_values = points_replay.contains { $0.value != nil }
		let unavailable_metrics = has_values ? [] : [metric_primary.title]
		return IncidentReplay(
			incident: incident_log,
			metric_primary: metric_primary,
			time_range: range_replay,
			points: points_replay,
			value_started: value_started,
			value_peak: value_peak,
			value_recovery: value_recovery,
			notices: getNotices(
				for: incident_log,
				samples: samples_ordered,
				range: range_replay,
				at: time_current,
				has_values: has_values
			),
			unavailable_metrics: unavailable_metrics,
			summary: IncidentReplaySummaryFormatter(
				time_zone: time_zone
			).make(
				incident: incident_log,
				metric: metric_primary,
				start: value_started,
				peak: value_peak,
				recovery: value_recovery,
				unavailable: unavailable_metrics
			)
		)
	}

	private func getMetric(
		for incident_log: WatchLogIncident,
		at index_incident: Int,
		in incidents_log: [WatchLogIncident]
	) -> IncidentReplayMetric {
		switch incident_log.status {
		case .memoryPressure:
			return .memory
		case .fanBoost:
			return .fan
		case .lowBattery:
			return .battery
		case .recovery:
			return getPreviousMetric(
				before: index_incident,
				in: incidents_log
			)
		case .healthy, .overheated, .critical:
			return .thermalPressure
		}
	}

	private func getPreviousMetric(
		before index_incident: Int,
		in incidents_log: [WatchLogIncident]
	) -> IncidentReplayMetric {
		guard index_incident > 0 else {
			return .thermalPressure
		}
		for index_previous in incidents_log.indices[..<index_incident].reversed() {
			let incident_previous = incidents_log[index_previous]
			guard incident_previous.status != .recovery else {
				continue
			}
			return getMetric(
				for: incident_previous,
				at: index_previous,
				in: incidents_log
			)
		}
		return .thermalPressure
	}

	private func getTimeRange(
		for incident_log: WatchLogIncident,
		at time_current: Date
	) -> ClosedRange<Date> {
		let time_lower = incident_log.time_started
			.addingTimeInterval(-duration_context)
		guard let time_ended = incident_log.time_ended else {
			return time_lower...max(time_lower, time_current)
		}
		let time_desired = time_ended.addingTimeInterval(duration_context)
		return time_lower...max(time_lower, min(time_desired, time_current))
	}

	private func getValue(
		for metric_replay: IncidentReplayMetric,
		from sample_log: WatchLogSample
	) -> Double? {
		switch metric_replay {
		case .thermalPressure:
			return sample_log.thermal_peak.map { Double($0.severity) }
		case .memory:
			return sample_log.memory_average
		case .fan:
			return sample_log.fan_average
		case .battery:
			return sample_log.battery_latest
		}
	}

	private func getNotices(
		for incident_log: WatchLogIncident,
		samples samples_log: [WatchLogSample],
		range range_replay: ClosedRange<Date>,
		at time_current: Date,
		has_values: Bool
	) -> [IncidentReplayNotice] {
		var notices_replay: [IncidentReplayNotice] = []
		if samples_log.first?.time_bucket ?? time_current > range_replay.lowerBound {
			notices_replay.append(.earlierHistoryUnavailable)
		}
		if incident_log.time_ended == nil {
			notices_replay.append(.ongoing)
		}
		let time_recovery_end = incident_log.time_ended?
			.addingTimeInterval(duration_context)
		if let time_recovery_end {
			if time_current < time_recovery_end {
				notices_replay.append(.recordingRecovery)
			}
		} else {
			notices_replay.append(.recordingRecovery)
		}
		if !has_values {
			notices_replay.append(.metricUnavailable)
		}
		return notices_replay
	}

}

struct IncidentReplaySummaryFormatter {
	let time_zone: TimeZone

	func make(
		incident incident_log: WatchLogIncident,
		metric metric_primary: IncidentReplayMetric,
		start value_started: Double?,
		peak value_peak: Double?,
		recovery value_recovery: Double?,
		unavailable unavailable_metrics: [String]
	) -> String {
		let text_recovery = getRecoveryText(
			value_recovery,
			incident: incident_log,
			metric: metric_primary
		)
		var lines_summary = [
			"Incident Replay",
			"Incident: \(incident_log.status.title)",
			"Started: \(getDateText(for: incident_log.time_started))",
			"Duration: \(getDurationText(for: incident_log))",
			"Primary metric: \(metric_primary.title)",
			"Start: \(getValueText(value_started, metric: metric_primary))",
			"Peak: \(getValueText(value_peak, metric: metric_primary))",
			"Recovery: \(text_recovery)"
		]
		if let name_process = getProcessName(from: incident_log.process_name) {
			lines_summary.append("Largest visible process: \(name_process)")
			lines_summary.append(
				"Note: This process is context, not a confirmed cause."
			)
		}
		if !unavailable_metrics.isEmpty {
			lines_summary.append(
				"Unavailable: \(unavailable_metrics.joined(separator: ", "))"
			)
		}
		return lines_summary.joined(separator: "\n")
	}

	private func getDateText(for time_date: Date) -> String {
		let formatter_date = DateFormatter()
		formatter_date.locale = Locale(identifier: "en_US_POSIX")
		formatter_date.timeZone = time_zone
		formatter_date.dateFormat = "yyyy-MM-dd HH:mm"
		let name_zone: String
		if time_zone.secondsFromGMT(for: time_date) == 0 {
			name_zone = "UTC"
		} else {
			name_zone = time_zone.abbreviation(for: time_date)
				?? time_zone.identifier
		}
		return "\(formatter_date.string(from: time_date)) \(name_zone)"
	}

	private func getDurationText(for incident_log: WatchLogIncident) -> String {
		guard let time_ended = incident_log.time_ended else {
			return "Ongoing"
		}
		let seconds_duration = max(
			0,
			time_ended.timeIntervalSince(incident_log.time_started)
		)
		if seconds_duration < 60 {
			return "\(Int(seconds_duration.rounded()))s"
		}
		return "\(Int((seconds_duration / 60).rounded()))m"
	}

	private func getRecoveryText(
		_ value_recovery: Double?,
		incident incident_log: WatchLogIncident,
		metric metric_primary: IncidentReplayMetric
	) -> String {
		guard incident_log.time_ended != nil else {
			return "Recording"
		}
		return getValueText(value_recovery, metric: metric_primary)
	}

	private func getValueText(
		_ value_metric: Double?,
		metric metric_primary: IncidentReplayMetric
	) -> String {
		guard let value_metric else {
			return "Unavailable"
		}
		switch metric_primary {
		case .thermalPressure:
			return getThermalText(for: value_metric)
		case .memory, .battery:
			return "\(Int(value_metric.rounded()))%"
		case .fan:
			return "\(Int(value_metric.rounded())) RPM"
		}
	}

	private func getThermalText(for value_metric: Double) -> String {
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
	}

	private func getProcessName(from name_process: String?) -> String? {
		guard let name_process, !name_process.isEmpty else {
			return nil
		}
		return URL(fileURLWithPath: name_process).lastPathComponent
	}
}
