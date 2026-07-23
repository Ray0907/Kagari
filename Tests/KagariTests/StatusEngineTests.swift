import Foundation
import Testing
@testable import Kagari

@Suite("Kagari status engine")
struct StatusEngineTests {
	@Test("Sustained high temperature activates the overheated reaction")
	func activatesOverheatedAfterSustainedTemperature() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				temperature_overheat: 90,
				temperature_recovery: 82,
				duration_overheat: 120
			)
		)
		let time_start = Date(timeIntervalSince1970: 1_000)
		let snapshot_hot = SystemSnapshot.fixture(temperature_celsius: 94)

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

	@Test("Critical thermal pressure bypasses the sustained-temperature delay")
	func activatesOverheatedImmediatelyForCriticalThermalPressure() {
		var engine_status = KagariStatusEngine()
		let snapshot_critical = SystemSnapshot.fixture(thermal_state: .critical)

		#expect(engine_status.evaluate(snapshot_critical) == .overheated)
	}

	@Test("Temperature hysteresis prevents rapid state flapping")
	func keepsOverheatedUntilRecoveryThreshold() {
		var engine_status = KagariStatusEngine(
			thresholds: .init(
				temperature_overheat: 90,
				temperature_recovery: 82,
				duration_overheat: 0,
				duration_recovery: 8
			)
		)
		let time_start = Date(timeIntervalSince1970: 2_000)

		#expect(
			engine_status.evaluate(
				.fixture(temperature_celsius: 94),
				at: time_start
			) == .overheated
		)
		#expect(
			engine_status.evaluate(
				.fixture(temperature_celsius: 85),
				at: time_start.addingTimeInterval(2)
			) == .overheated
		)
		#expect(
			engine_status.evaluate(
				.fixture(temperature_celsius: 81),
				at: time_start.addingTimeInterval(3)
			) == .recovery
		)
		#expect(
			engine_status.evaluate(
				.fixture(temperature_celsius: 81),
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
