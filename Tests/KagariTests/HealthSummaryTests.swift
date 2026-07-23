import Testing
@testable import Kagari

@Suite("Health summary")
struct HealthSummaryTests {
	@Test("Critical thermal pressure remains authoritative over character state")
	func prioritizesCriticalThermalPressure() {
		let snapshot_critical = SystemSnapshot(
			time_sampled: .distantPast,
			cpu_percent: 10,
			gpu_percent: nil,
			memory_percent: 20,
			memory_used_bytes: 0,
			memory_total_bytes: 0,
			disk_free_bytes: 0,
			disk_total_bytes: 0,
			network_download_bytes_per_second: 0,
			network_upload_bytes_per_second: 0,
			battery_percent: 80,
			is_charging: false,
			temperature_celsius: nil,
			fan_rpm: nil,
			thermal_state: .critical,
			processes: []
		)

		let summary_health = HealthSummary.make(
			from: snapshot_critical,
			reaction: .healthy
		)

		#expect(summary_health.title == "Critical")
		#expect(
			summary_health.detail == "macOS reports critical thermal pressure"
		)
	}
}
