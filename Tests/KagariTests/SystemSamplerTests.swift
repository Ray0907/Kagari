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
}
