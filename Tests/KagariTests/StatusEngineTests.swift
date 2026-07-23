import Foundation
import Testing
@testable import Kagari

@Suite("Kagari status engine")
struct StatusEngineTests {
	@Test("Sustained hardware thermal pressure activates overheating")
	func activatesOverheatedAfterSustainedThermalPressure() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				duration_serious: 120
			)
		)
		let time_start = Date(timeIntervalSince1970: 1_000)
		let snapshot_hot = SystemSnapshot.fixture(thermal_state: .serious)

		#expect(engine_status.evaluate(snapshot_hot, at: time_start) == .healthy)
		#expect(
			engine_status.evaluate(
				snapshot_hot,
				at: time_start.addingTimeInterval(119)
			) == .healthy
		)
		#expect(
			engine_status.evaluate(
				snapshot_hot,
				at: time_start.addingTimeInterval(120)
			) == .overheated
		)
	}

	@Test("Critical thermal pressure suppresses companion reactions")
	func suppressesReactionForCriticalThermalPressure() {
		var engine_status = KagariStatusEngine()
		let snapshot_critical = SystemSnapshot.fixture(thermal_state: .critical)

		#expect(engine_status.evaluate(snapshot_critical) == .healthy)
	}

	@Test("Thermal recovery and cooldown prevent rapid state flapping")
	func keepsRecoveryDuringThermalCooldown() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				duration_serious: 0,
				duration_recovery: 8
			)
		)
		let time_start = Date(timeIntervalSince1970: 2_000)

		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .serious),
				at: time_start
			) == .overheated
		)
		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .serious),
				at: time_start.addingTimeInterval(2)
			) == .overheated
		)
		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .nominal),
				at: time_start.addingTimeInterval(3)
			) == .recovery
		)
		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .serious),
				at: time_start.addingTimeInterval(11)
			) == .healthy
		)
	}

	@Test("Memory pressure wins over low battery and fan boost")
	func prioritizesMemoryPressure() {
		var engine_status = KagariStatusEngine()
		let snapshot_competing = SystemSnapshot.fixture(
			memory_percent: 95,
			fan_rpm: 5_500,
			battery_percent: 5
		)

		#expect(engine_status.evaluate(snapshot_competing) == .memoryPressure)
	}

	@Test("Cooldown prevents a recovered heat alert from immediately restarting")
	func appliesCooldownAfterHeatRecovery() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				duration_serious: 0,
				duration_recovery: 2,
				duration_cooldown: 30
			)
		)
		let time_start = Date(timeIntervalSince1970: 3_000)

		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .serious),
				at: time_start
			) == .overheated
		)
		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .nominal),
				at: time_start.addingTimeInterval(1)
			) == .recovery
		)
		#expect(
			engine_status.evaluate(
				.fixture(thermal_state: .serious),
				at: time_start.addingTimeInterval(10)
			) == .healthy
		)
	}

	@Test("Hardware thermal pressure uses its own sustained threshold")
	func usesHardwareThermalPressureThreshold() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				duration_serious: 20
			)
		)
		let time_start = Date(timeIntervalSince1970: 4_000)
		let snapshot_serious = SystemSnapshot.fixture(thermal_state: .serious)

		#expect(engine_status.evaluate(snapshot_serious, at: time_start) == .healthy)
		#expect(
			engine_status.evaluate(
				snapshot_serious,
				at: time_start.addingTimeInterval(20)
			) == .overheated
		)
	}

	@Test("A raw temperature never substitutes for the hardware thermal policy")
	func ignoresRawTemperatureForReactionPolicy() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(duration_serious: 0)
		)
		let snapshot_temperature_only = SystemSnapshot.fixture(
			temperature_celsius: 105,
			thermal_state: .nominal
		)

		#expect(engine_status.evaluate(snapshot_temperature_only) == .healthy)
	}
}

private extension SystemSnapshot {
	static func fixture(
		temperature_celsius: Double? = nil,
		memory_percent: Double = 20,
		fan_rpm: Double? = nil,
		battery_percent: Double? = 80,
		is_charging: Bool = false,
		thermal_state: ThermalCondition = .nominal
	) -> Self {
		.init(
			time_sampled: .distantPast,
			cpu_percent: 10,
			gpu_percent: nil,
			memory_percent: memory_percent,
			memory_used_bytes: 0,
			memory_total_bytes: 0,
			disk_free_bytes: 0,
			disk_total_bytes: 0,
			network_download_bytes_per_second: 0,
			network_upload_bytes_per_second: 0,
			battery_percent: battery_percent,
			is_charging: is_charging,
			temperature_celsius: temperature_celsius,
			fan_rpm: fan_rpm,
			thermal_state: thermal_state,
			processes: []
		)
	}
}
