import Foundation

enum IncidentReplayMetric: Equatable, Sendable {
	case thermalPressure
	case memory
	case fan
	case battery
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
		let points_replay: [IncidentReplayPoint] = state_log.samples.compactMap {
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
		return IncidentReplay(
			incident: incident_log,
			metric_primary: metric_primary,
			time_range: range_replay,
			points: points_replay,
			value_started: values_incident.compactMap { $0.value }.first,
			value_peak: values_incident.compactMap { $0.value }.max(),
			value_recovery: values_recovery.compactMap { $0.value }.last,
			notices: getNotices(
				for: incident_log,
				samples: state_log.samples,
				range: range_replay,
				at: time_current,
				has_values: points_replay.contains { $0.value != nil }
			),
			unavailable_metrics: points_replay.contains { $0.value != nil }
				? []
				: [getName(for: metric_primary)],
			summary: ""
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

	private func getName(for metric_replay: IncidentReplayMetric) -> String {
		switch metric_replay {
		case .thermalPressure:
			return "Thermal Pressure"
		case .memory:
			return "Memory"
		case .fan:
			return "Fan"
		case .battery:
			return "Battery"
		}
	}
}
