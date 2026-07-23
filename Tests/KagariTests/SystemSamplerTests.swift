import Testing
@testable import Kagari

@Suite("System sampler")
struct SystemSamplerTests {
	@Test("A live sample returns bounded core metrics")
	func samplesLiveSystemMetrics() async throws {
		let sampler_system = SystemSampler()
		_ = await sampler_system.sample()
		try await Task.sleep(for: .milliseconds(150))
		let snapshot_current = await sampler_system.sample()

		#expect(snapshot_current.cpu_percent >= 0)
		#expect(snapshot_current.cpu_percent <= 100)
		#expect(snapshot_current.memory_total_bytes > 0)
		#expect(snapshot_current.memory_used_bytes <= snapshot_current.memory_total_bytes)
		#expect(snapshot_current.disk_total_bytes > 0)
		#expect(snapshot_current.disk_free_bytes <= snapshot_current.disk_total_bytes)
		#expect(!snapshot_current.processes.isEmpty)
	}

	@Test("Sampling cost stays within the monitor budget")
	func measuresSamplingCost() async {
		let sampler_system = SystemSampler()
		let clock_test = ContinuousClock()
		let count_sample = 12
		let duration_elapsed = await clock_test.measure {
			for _ in 0..<count_sample {
				_ = await sampler_system.sample()
			}
		}
		let components_duration = duration_elapsed.components
		let milliseconds_total = Double(components_duration.seconds) * 1_000
			+ Double(components_duration.attoseconds) / 1_000_000_000_000_000
		let milliseconds_average = milliseconds_total / Double(count_sample)

		print(
			"Average full-system sample: "
				+ String(format: "%.2f ms", milliseconds_average)
		)
		#expect(milliseconds_average < 1_000)
	}
}
