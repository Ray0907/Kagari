import Testing
@testable import Kagari

@Suite("Metric formatting")
struct MetricFormatterTests {
	@Test("Byte counts use compact decimal units")
	func formatsByteCounts() {
		#expect(MetricFormatter.formatBytes(1_500_000_000) == "1.5 GB")
		#expect(MetricFormatter.formatBytes(512_000_000) == "512 MB")
	}
}
