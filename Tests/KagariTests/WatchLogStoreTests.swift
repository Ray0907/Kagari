import Foundation
import Testing
@testable import Kagari

@Suite("Watch Log store")
struct WatchLogStoreTests {
	@Test("Legacy samples decode without thermal history")
	func decodesLegacySample() throws {
		let sample_current = WatchLogSample(
			snapshot: makeSnapshot(
				at: Date(timeIntervalSince1970: 60_000),
				thermal_state: .serious
			)
		)
		let data_current = try JSONEncoder().encode(sample_current)
		var json_legacy = try #require(
			JSONSerialization.jsonObject(with: data_current) as? [String: Any]
		)
		json_legacy.removeValue(forKey: "thermal_peak")
		let data_legacy = try JSONSerialization.data(withJSONObject: json_legacy)

		let sample_legacy = try JSONDecoder().decode(
			WatchLogSample.self,
			from: data_legacy
		)

		#expect(sample_legacy.thermal_peak == nil)
	}

	@Test("Samples keep the highest thermal condition in each minute")
	func aggregatesThermalCondition() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let file_log = directory_test.appendingPathComponent("watch-log.json")
		let store_log = WatchLogStore(file_url: file_log)
		let time_start = Date(timeIntervalSince1970: 120_000)

		for (seconds_offset, condition_thermal) in [
			(5.0, ThermalCondition.nominal),
			(15.0, .fair),
			(25.0, .serious),
			(35.0, .fair)
		] {
			_ = await store_log.record(
				snapshot: makeSnapshot(
					at: time_start.addingTimeInterval(seconds_offset),
					thermal_state: condition_thermal
				),
				reaction: .healthy
			)
		}

		let store_reloaded = WatchLogStore(file_url: file_log)
		let state_reloaded = await store_reloaded.load(
			at: time_start.addingTimeInterval(40)
		)

		#expect(state_reloaded.samples.count == 1)
		#expect(state_reloaded.samples[0].thermal_peak == .serious)
	}

	@Test("Samples in the same minute are aggregated and persisted")
	func aggregatesSamplesByMinute() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let file_log = directory_test.appendingPathComponent("watch-log.json")
		let store_log = WatchLogStore(file_url: file_log)
		let time_start = Date(timeIntervalSince1970: 120_000)

		_ = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(5),
				cpu_percent: 20,
				memory_percent: 40
			),
			reaction: .healthy
		)
		_ = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(35),
				cpu_percent: 40,
				memory_percent: 60
			),
			reaction: .healthy
		)
		let state_recorded = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(65),
				cpu_percent: 50,
				memory_percent: 70
			),
			reaction: .healthy
		)

		#expect(state_recorded.samples.count == 2)
		#expect(state_recorded.samples[0].cpu_average == 30)
		#expect(state_recorded.samples[0].cpu_peak == 40)
		#expect(state_recorded.samples[0].memory_average == 50)
		#expect(state_recorded.samples[0].memory_peak == 60)

		let store_reloaded = WatchLogStore(file_url: file_log)
		let state_reloaded = await store_reloaded.load(
			at: time_start.addingTimeInterval(70)
		)

		#expect(state_reloaded.error_message == nil)
		#expect(state_reloaded.samples == state_recorded.samples)
	}

	@Test("Samples and incidents older than the retention window are removed")
	func removesExpiredHistory() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let store_log = WatchLogStore(
			file_url: directory_test.appendingPathComponent("watch-log.json")
		)
		let time_now = Date(timeIntervalSince1970: 240_000)
		let time_old = time_now.addingTimeInterval(-25 * 60 * 60)

		_ = await store_log.record(
			snapshot: makeSnapshot(at: time_old, memory_percent: 92),
			reaction: .memoryPressure
		)
		_ = await store_log.record(
			snapshot: makeSnapshot(at: time_old.addingTimeInterval(60)),
			reaction: .healthy
		)
		let state_current = await store_log.record(
			snapshot: makeSnapshot(at: time_now),
			reaction: .healthy
		)

		#expect(state_current.samples.count == 1)
		#expect(state_current.samples[0].time_bucket == time_now)
		#expect(state_current.incidents.isEmpty)
	}

	@Test("Reaction changes create bounded incidents with a relevant process")
	func recordsReactionIncidents() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let store_log = WatchLogStore(
			file_url: directory_test.appendingPathComponent("watch-log.json")
		)
		let time_start = Date(timeIntervalSince1970: 360_000)
		let processes_memory = [
			ProcessSnapshot(
				id: 10,
				name: "MemoryApp",
				cpu_percent: 12,
				memory_bytes: 6_000_000_000,
				thread_count: 20
			),
			ProcessSnapshot(
				id: 11,
				name: "CPUApp",
				cpu_percent: 82,
				memory_bytes: 500_000_000,
				thread_count: 12
			)
		]

		_ = await store_log.record(
			snapshot: makeSnapshot(at: time_start),
			reaction: .healthy
		)
		_ = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(2),
				cpu_percent: 70,
				memory_percent: 92,
				processes: processes_memory
			),
			reaction: .memoryPressure
		)
		_ = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(32),
				cpu_percent: 88,
				memory_percent: 96,
				temperature_celsius: 91,
				processes: processes_memory
			),
			reaction: .memoryPressure
		)
		_ = await store_log.record(
			snapshot: makeSnapshot(at: time_start.addingTimeInterval(62)),
			reaction: .recovery
		)
		let state_final = await store_log.record(
			snapshot: makeSnapshot(at: time_start.addingTimeInterval(72)),
			reaction: .healthy
		)

		#expect(state_final.incidents.count == 2)
		let incident_pressure = state_final.incidents[0]
		#expect(incident_pressure.status == .memoryPressure)
		#expect(incident_pressure.time_ended == time_start.addingTimeInterval(62))
		#expect(incident_pressure.cpu_peak == 88)
		#expect(incident_pressure.memory_peak == 96)
		#expect(incident_pressure.temperature_peak == 91)
		#expect(incident_pressure.process_name == "MemoryApp")
		#expect(incident_pressure.process_memory_bytes == 6_000_000_000)
		#expect(state_final.incidents[1].status == .recovery)
		#expect(state_final.incidents[1].time_ended == time_start.addingTimeInterval(72))
	}

	@Test("Unreadable persisted data fails safely without inventing history")
	func handlesUnreadableArchive() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let file_log = directory_test.appendingPathComponent("watch-log.json")
		try Data("not-json".utf8).write(to: file_log)
		let store_log = WatchLogStore(file_url: file_log)

		let state_loaded = await store_log.load(at: .now)

		#expect(state_loaded.samples.isEmpty)
		#expect(state_loaded.incidents.isEmpty)
		#expect(state_loaded.error_message != nil)
	}

	@Test("Pausing closes an incident and resuming starts a new bounded event")
	func closesIncidentWhenPaused() async throws {
		let directory_test = try makeTestDirectory()
		defer { try? FileManager.default.removeItem(at: directory_test) }
		let store_log = WatchLogStore(
			file_url: directory_test.appendingPathComponent("watch-log.json")
		)
		let time_start = Date(timeIntervalSince1970: 480_000)

		_ = await store_log.record(
			snapshot: makeSnapshot(at: time_start, memory_percent: 94),
			reaction: .memoryPressure
		)
		let state_paused = await store_log.pause(
			at: time_start.addingTimeInterval(10)
		)
		let state_resumed = await store_log.record(
			snapshot: makeSnapshot(
				at: time_start.addingTimeInterval(30),
				memory_percent: 95
			),
			reaction: .memoryPressure
		)

		#expect(state_paused.incidents[0].time_ended == time_start.addingTimeInterval(10))
		#expect(state_resumed.incidents.count == 2)
		#expect(
			state_resumed.incidents[1].time_started
				== time_start.addingTimeInterval(30)
		)
	}

	private func makeTestDirectory() throws -> URL {
		let directory_test = FileManager.default.temporaryDirectory
			.appendingPathComponent("KagariTests-\(UUID().uuidString)")
		try FileManager.default.createDirectory(
			at: directory_test,
			withIntermediateDirectories: true
		)
		return directory_test
	}

	private func makeSnapshot(
		at time_sampled: Date,
		cpu_percent: Double = 10,
		memory_percent: Double = 20,
		temperature_celsius: Double? = nil,
		thermal_state: ThermalCondition = .nominal,
		processes: [ProcessSnapshot] = []
	) -> SystemSnapshot {
		SystemSnapshot(
			time_sampled: time_sampled,
			cpu_percent: cpu_percent,
			gpu_percent: 30,
			memory_percent: memory_percent,
			memory_used_bytes: 4_000_000_000,
			memory_total_bytes: 16_000_000_000,
			disk_free_bytes: 100_000_000_000,
			disk_total_bytes: 500_000_000_000,
			network_download_bytes_per_second: 20_000,
			network_upload_bytes_per_second: 5_000,
			battery_percent: 80,
			is_charging: false,
			temperature_celsius: temperature_celsius,
			fan_rpm: 1_200,
			thermal_state: thermal_state,
			processes: processes
		)
	}
}
