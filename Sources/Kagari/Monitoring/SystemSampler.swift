import Foundation

actor SystemSampler {
	private var reader_cpu = CPUReader()
	private var reader_network = NetworkReader()
	private var reader_process = ProcessReader()
	private let reader_smc = SMCReader()

	func sample() -> SystemSnapshot {
		let time_current = Date()
		let memory_reading = MemoryReader.sample()
		let disk_reading = DiskReader.sample()
		let network_reading = reader_network.sample(at: time_current)
		let battery_reading = PowerReader.sample()

		return SystemSnapshot(
			time_sampled: time_current,
			cpu_percent: reader_cpu.sample(),
			gpu_percent: GPUReader.sample(),
			memory_percent: memory_reading.percent,
			memory_used_bytes: memory_reading.used_bytes,
			memory_total_bytes: memory_reading.total_bytes,
			disk_free_bytes: disk_reading.free_bytes,
			disk_total_bytes: disk_reading.total_bytes,
			network_download_bytes_per_second: network_reading.download_per_second,
			network_upload_bytes_per_second: network_reading.upload_per_second,
			battery_percent: battery_reading.percent,
			is_charging: battery_reading.is_charging,
			temperature_celsius: reader_smc?.readTemperature(),
			fan_rpm: reader_smc?.readFanSpeed(),
			thermal_state: getThermalCondition(),
			processes: reader_process.sample(at: time_current)
		)
	}

	private func getThermalCondition() -> ThermalCondition {
		switch ProcessInfo.processInfo.thermalState {
		case .nominal:
			.nominal
		case .fair:
			.fair
		case .serious:
			.serious
		case .critical:
			.critical
		@unknown default:
			.fair
		}
	}
}
