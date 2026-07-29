import Foundation
import Testing
@testable import Kagari

@Suite("Incident Replay builder")
struct IncidentReplayBuilderTests {
	@Test("Completed incidents include context and exclude outside samples")
	func buildsCompletedInterval() throws {
		let time_started = Date(timeIntervalSince1970: 600_000)
		let time_ended = time_started.addingTimeInterval(5 * 60)
		let incident_log = makeIncident(
			status: .memoryPressure,
			at: time_started,
			ended_at: time_ended
		)
		let samples_log = [
			makeSample(at: time_started.addingTimeInterval(-16 * 60)),
			makeSample(at: time_started.addingTimeInterval(-15 * 60)),
			makeSample(at: time_started, memory_percent: 70),
			makeSample(
				at: time_started.addingTimeInterval(2 * 60),
				memory_percent: 90
			),
			makeSample(at: time_ended, memory_percent: 80),
			makeSample(
				at: time_ended.addingTimeInterval(15 * 60),
				memory_percent: 40
			),
			makeSample(
				at: time_ended.addingTimeInterval(16 * 60),
				memory_percent: 30
			)
		]

		let replay_log = try #require(
			IncidentReplayBuilder().make(
				incident_id: incident_log.id,
				state: makeState(incidents: [incident_log], samples: samples_log),
				at: time_ended.addingTimeInterval(30 * 60)
			)
		)

		#expect(
			replay_log.time_range.lowerBound
				== time_started.addingTimeInterval(-15 * 60)
		)
		#expect(
			replay_log.time_range.upperBound
				== time_ended.addingTimeInterval(15 * 60)
		)
		#expect(replay_log.points.count == 5)
		#expect(replay_log.value_started == 70)
		#expect(replay_log.value_peak == 90)
		#expect(replay_log.value_recovery == 40)
	}

	@Test("Ongoing incidents stop at now and report live context")
	func buildsOngoingInterval() throws {
		let time_started = Date(timeIntervalSince1970: 700_020)
		let time_current = time_started.addingTimeInterval(3 * 60)
		let incident_log = makeIncident(
			status: .fanBoost,
			at: time_started
		)
		let samples_log = [
			makeSample(at: time_started, fan_rpm: 2_000),
			makeSample(
				at: time_started.addingTimeInterval(2 * 60),
				fan_rpm: 3_000
			),
			makeSample(
				at: time_current.addingTimeInterval(60),
				fan_rpm: 4_000
			)
		]

		let replay_log = try #require(
			IncidentReplayBuilder().make(
				incident_id: incident_log.id,
				state: makeState(incidents: [incident_log], samples: samples_log),
				at: time_current
			)
		)

		#expect(replay_log.time_range.upperBound == time_current)
		#expect(replay_log.points.count == 2)
		#expect(replay_log.value_peak == 3_000)
		#expect(replay_log.value_recovery == nil)
		#expect(replay_log.notices.contains(.ongoing))
		#expect(replay_log.notices.contains(.recordingRecovery))
	}

	@Test("Incident statuses select their contextual metric")
	func selectsContextualMetric() throws {
		let time_started = Date(timeIntervalSince1970: 800_040)
		let cases_metric: [(WatchLogStatus, IncidentReplayMetric)] = [
			(.overheated, .thermalPressure),
			(.critical, .thermalPressure),
			(.memoryPressure, .memory),
			(.fanBoost, .fan),
			(.lowBattery, .battery)
		]

		for (status_log, metric_expected) in cases_metric {
			let incident_log = makeIncident(
				status: status_log,
				at: time_started
			)
			let replay_log = try #require(
				IncidentReplayBuilder().make(
					incident_id: incident_log.id,
					state: makeState(
						incidents: [incident_log],
						samples: [makeSample(at: time_started)]
					),
					at: time_started
				)
			)

			#expect(replay_log.metric_primary == metric_expected)
		}
	}

	@Test("Recovery inherits the previous incident metric")
	func inheritsRecoveryMetric() throws {
		let time_started = Date(timeIntervalSince1970: 900_000)
		let time_recovery = time_started.addingTimeInterval(5 * 60)
		let incident_pressure = makeIncident(
			status: .memoryPressure,
			at: time_started,
			ended_at: time_recovery
		)
		let incident_recovery = makeIncident(
			status: .recovery,
			at: time_recovery,
			ended_at: time_recovery.addingTimeInterval(2 * 60)
		)

		let replay_log = try #require(
			IncidentReplayBuilder().make(
				incident_id: incident_recovery.id,
				state: makeState(
					incidents: [incident_pressure, incident_recovery],
					samples: [makeSample(at: time_recovery)]
				),
				at: time_recovery.addingTimeInterval(3 * 60)
			)
		)

		#expect(replay_log.metric_primary == .memory)
	}

	@Test("Thermal pressure is plotted as ordered severity")
	func mapsThermalSeverity() throws {
		let time_started = Date(timeIntervalSince1970: 1_000_020)
		let time_ended = time_started.addingTimeInterval(2 * 60)
		let incident_log = makeIncident(
			status: .overheated,
			at: time_started,
			ended_at: time_ended
		)
		let samples_log = [
			makeSample(at: time_started, thermal_state: .fair),
			makeSample(
				at: time_started.addingTimeInterval(60),
				thermal_state: .serious
			),
			makeSample(at: time_ended, thermal_state: .nominal)
		]

		let replay_log = try #require(
			IncidentReplayBuilder().make(
				incident_id: incident_log.id,
				state: makeState(incidents: [incident_log], samples: samples_log),
				at: time_ended
			)
		)

		#expect(replay_log.points.map(\.value) == [1, 2, 0])
		#expect(replay_log.value_started == 1)
		#expect(replay_log.value_peak == 2)
		#expect(replay_log.value_recovery == 0)
	}

	@Test("Missing incidents return no replay")
	func rejectsExpiredIncident() {
		let replay_log = IncidentReplayBuilder().make(
			incident_id: UUID(),
			state: .empty,
			at: .now
		)

		#expect(replay_log == nil)
	}

	@Test("Replay samples are ordered before values are calculated")
	func sortsReplaySamples() throws {
		let time_started = Date(timeIntervalSince1970: 1_100_040)
		let time_ended = time_started.addingTimeInterval(2 * 60)
		let incident_log = makeIncident(
			status: .memoryPressure,
			at: time_started,
			ended_at: time_ended
		)
		let samples_log = [
			makeSample(at: time_ended, memory_percent: 90),
			makeSample(at: time_started, memory_percent: 60),
			makeSample(
				at: time_started.addingTimeInterval(60),
				memory_percent: 80
			)
		]

		let replay_log = try #require(
			IncidentReplayBuilder().make(
				incident_id: incident_log.id,
				state: makeState(incidents: [incident_log], samples: samples_log),
				at: time_ended
			)
		)

		#expect(
			replay_log.points.map(\.time_sampled)
				== [time_started, time_started.addingTimeInterval(60), time_ended]
		)
		#expect(replay_log.value_started == 60)
		#expect(replay_log.value_recovery == 90)
	}

	private func makeState(
		incidents incidents_log: [WatchLogIncident],
		samples samples_log: [WatchLogSample]
	) -> WatchLogState {
		WatchLogState(
			samples: samples_log,
			incidents: incidents_log,
			error_message: nil
		)
	}

	private func makeIncident(
		status status_log: WatchLogStatus,
		at time_started: Date,
		ended_at time_ended: Date? = nil
	) -> WatchLogIncident {
		var incident_log = WatchLogIncident(
			status: status_log,
			snapshot: makeSnapshot(at: time_started)
		)
		if let time_ended {
			incident_log.end(at: time_ended)
		}
		return incident_log
	}

	private func makeSample(
		at time_sampled: Date,
		memory_percent: Double = 50,
		fan_rpm: Double? = 1_500,
		battery_percent: Double? = 75,
		thermal_state: ThermalCondition = .nominal
	) -> WatchLogSample {
		WatchLogSample(
			snapshot: makeSnapshot(
				at: time_sampled,
				memory_percent: memory_percent,
				fan_rpm: fan_rpm,
				battery_percent: battery_percent,
				thermal_state: thermal_state
			)
		)
	}

	private func makeSnapshot(
		at time_sampled: Date,
		memory_percent: Double = 50,
		fan_rpm: Double? = 1_500,
		battery_percent: Double? = 75,
		thermal_state: ThermalCondition = .nominal
	) -> SystemSnapshot {
		SystemSnapshot(
			time_sampled: time_sampled,
			cpu_percent: 30,
			gpu_percent: 20,
			memory_percent: memory_percent,
			memory_used_bytes: 8_000_000_000,
			memory_total_bytes: 16_000_000_000,
			disk_free_bytes: 100_000_000_000,
			disk_total_bytes: 500_000_000_000,
			network_download_bytes_per_second: 20_000,
			network_upload_bytes_per_second: 5_000,
			battery_percent: battery_percent,
			is_charging: false,
			temperature_celsius: 70,
			fan_rpm: fan_rpm,
			thermal_state: thermal_state,
			processes: []
		)
	}
}
