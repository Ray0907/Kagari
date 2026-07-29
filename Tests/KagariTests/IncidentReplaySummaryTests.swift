import Foundation
import Testing
@testable import Kagari

@Suite("Incident Replay summary")
struct IncidentReplaySummaryTests {
	@Test("Summary is readable, stable, and does not assign cause")
	func formatsReadableSummary() throws {
		let time_started = Date(timeIntervalSince1970: 0)
		let time_ended = time_started.addingTimeInterval(5 * 60)
		let incident_log = makeIncident(
			status: .memoryPressure,
			at: time_started,
			ended_at: time_ended,
			processes: [
				ProcessSnapshot(
					id: 1,
					name: "/Users/alice/MemoryApp",
					cpu_percent: 20,
					memory_bytes: 8_000_000_000,
					thread_count: 10
				),
				ProcessSnapshot(
					id: 2,
					name: "PrivateOtherApp",
					cpu_percent: 80,
					memory_bytes: 2_000_000_000,
					thread_count: 20
				)
			]
		)
		let state_log = WatchLogState(
			samples: [
				makeSample(at: time_started, memory_percent: 70),
				makeSample(
					at: time_started.addingTimeInterval(2 * 60),
					memory_percent: 92
				),
				makeSample(
					at: time_ended.addingTimeInterval(60),
					memory_percent: 45
				)
			],
			incidents: [incident_log],
			error_message: nil
		)

		let replay_log = try #require(
			IncidentReplayBuilder(time_zone: getUTC()).make(
				incident_id: incident_log.id,
				state: state_log,
				at: time_ended.addingTimeInterval(15 * 60)
			)
		)

		#expect(replay_log.summary.contains("Incident Replay"))
		#expect(replay_log.summary.contains("Incident: Memory Pressure"))
		#expect(replay_log.summary.contains("Started: 1970-01-01 00:00 UTC"))
		#expect(replay_log.summary.contains("Duration: 5m"))
		#expect(replay_log.summary.contains("Primary metric: Memory"))
		#expect(replay_log.summary.contains("Start: 70%"))
		#expect(replay_log.summary.contains("Peak: 92%"))
		#expect(replay_log.summary.contains("Recovery: 45%"))
		#expect(replay_log.summary.contains("Largest visible process: MemoryApp"))
		#expect(!replay_log.summary.localizedCaseInsensitiveContains("caused"))
		#expect(!replay_log.summary.contains("/Users/alice"))
		#expect(!replay_log.summary.contains("PrivateOtherApp"))
	}

	@Test("Ongoing incidents say recovery is still recording")
	func formatsOngoingSummary() throws {
		let time_started = Date(timeIntervalSince1970: 120_000)
		let time_current = time_started.addingTimeInterval(3 * 60)
		let incident_log = makeIncident(
			status: .fanBoost,
			at: time_started
		)
		let state_log = WatchLogState(
			samples: [
				makeSample(at: time_started, fan_rpm: 2_000),
				makeSample(at: time_current, fan_rpm: 3_000)
			],
			incidents: [incident_log],
			error_message: nil
		)

		let replay_log = try #require(
			IncidentReplayBuilder(time_zone: getUTC()).make(
				incident_id: incident_log.id,
				state: state_log,
				at: time_current
			)
		)

		#expect(replay_log.summary.contains("Duration: Ongoing"))
		#expect(replay_log.summary.contains("Recovery: Recording"))
	}

	@Test("Unavailable metric values are explicit")
	func formatsUnavailableValues() throws {
		let time_started = Date(timeIntervalSince1970: 240_000)
		let time_ended = time_started.addingTimeInterval(2 * 60)
		let incident_log = makeIncident(
			status: .fanBoost,
			at: time_started,
			ended_at: time_ended
		)
		let state_log = WatchLogState(
			samples: [
				makeSample(at: time_started, fan_rpm: nil),
				makeSample(at: time_ended, fan_rpm: nil)
			],
			incidents: [incident_log],
			error_message: nil
		)

		let replay_log = try #require(
			IncidentReplayBuilder(time_zone: getUTC()).make(
				incident_id: incident_log.id,
				state: state_log,
				at: time_ended.addingTimeInterval(15 * 60)
			)
		)

		#expect(replay_log.summary.contains("Start: Unavailable"))
		#expect(replay_log.summary.contains("Peak: Unavailable"))
		#expect(replay_log.summary.contains("Recovery: Unavailable"))
		#expect(replay_log.summary.contains("Unavailable: Fan"))
	}

	@Test("Recovery summary keeps the previous incident metric")
	func formatsRecoveryWithInheritedMetric() throws {
		let time_started = Date(timeIntervalSince1970: 360_000)
		let time_recovery = time_started.addingTimeInterval(5 * 60)
		let time_ended = time_recovery.addingTimeInterval(2 * 60)
		let incident_pressure = makeIncident(
			status: .memoryPressure,
			at: time_started,
			ended_at: time_recovery
		)
		let incident_recovery = makeIncident(
			status: .recovery,
			at: time_recovery,
			ended_at: time_ended
		)
		let state_log = WatchLogState(
			samples: [
				makeSample(at: time_recovery, memory_percent: 80),
				makeSample(
					at: time_ended.addingTimeInterval(60),
					memory_percent: 40
				)
			],
			incidents: [incident_pressure, incident_recovery],
			error_message: nil
		)

		let replay_log = try #require(
			IncidentReplayBuilder(time_zone: getUTC()).make(
				incident_id: incident_recovery.id,
				state: state_log,
				at: time_ended.addingTimeInterval(15 * 60)
			)
		)

		#expect(replay_log.summary.contains("Primary metric: Memory"))
		#expect(replay_log.summary.contains("Recovery: 40%"))
	}

	private func makeIncident(
		status status_log: WatchLogStatus,
		at time_started: Date,
		ended_at time_ended: Date? = nil,
		processes processes_log: [ProcessSnapshot] = []
	) -> WatchLogIncident {
		var incident_log = WatchLogIncident(
			status: status_log,
			snapshot: makeSnapshot(
				at: time_started,
				processes: processes_log
			)
		)
		if let time_ended {
			incident_log.end(at: time_ended)
		}
		return incident_log
	}

	private func makeSample(
		at time_sampled: Date,
		memory_percent: Double = 50,
		fan_rpm: Double? = 1_500
	) -> WatchLogSample {
		WatchLogSample(
			snapshot: makeSnapshot(
				at: time_sampled,
				memory_percent: memory_percent,
				fan_rpm: fan_rpm
			)
		)
	}

	private func makeSnapshot(
		at time_sampled: Date,
		memory_percent: Double = 50,
		fan_rpm: Double? = 1_500,
		processes processes_log: [ProcessSnapshot] = []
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
			battery_percent: 75,
			is_charging: false,
			temperature_celsius: 70,
			fan_rpm: fan_rpm,
			thermal_state: .nominal,
			processes: processes_log
		)
	}

	private func getUTC() -> TimeZone {
		TimeZone(secondsFromGMT: 0)!
	}
}
