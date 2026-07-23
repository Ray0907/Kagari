import Combine
import Foundation

enum MetricKind: Hashable {
	case cpu
	case gpu
	case memory
	case network
	case temperature
	case fan
}

@MainActor
final class SystemMonitor: ObservableObject {
	@Published private(set) var snapshot_current = SystemSnapshot.empty
	@Published private(set) var reaction_current = KagariReaction.healthy
	@Published private(set) var histories_metric: [MetricKind: [Double]] = [:]

	private let sampler_system: SystemSampler
	private var engine_status: KagariStatusEngine
	private var task_sampling: Task<Void, Never>?
	private let interval_sampling: Duration

	init(
		sampler_system: SystemSampler = SystemSampler(),
		engine_status: KagariStatusEngine = KagariStatusEngine(),
		interval_sampling: Duration = .seconds(2)
	) {
		self.sampler_system = sampler_system
		self.engine_status = engine_status
		self.interval_sampling = interval_sampling
	}

	deinit {
		task_sampling?.cancel()
	}

	func startSampling() {
		guard task_sampling == nil else {
			return
		}
		task_sampling = Task { [weak self] in
			guard let self else {
				return
			}
			while !Task.isCancelled {
				let snapshot_new = await sampler_system.sample()
				apply(snapshot_new)
				try? await Task.sleep(for: interval_sampling)
			}
		}
	}

	func stopSampling() {
		task_sampling?.cancel()
		task_sampling = nil
	}

	func getHistory(for kind_metric: MetricKind) -> [Double] {
		histories_metric[kind_metric, default: []]
	}

	private func apply(_ snapshot_new: SystemSnapshot) {
		snapshot_current = snapshot_new
		reaction_current = engine_status.evaluate(
			snapshot_new,
			at: snapshot_new.time_sampled
		)
		append(snapshot_new.cpu_percent, to: .cpu)
		append(snapshot_new.gpu_percent, to: .gpu)
		append(snapshot_new.memory_percent, to: .memory)
		append(
			snapshot_new.network_download_bytes_per_second,
			to: .network
		)
		append(snapshot_new.temperature_celsius, to: .temperature)
		append(snapshot_new.fan_rpm, to: .fan)
	}

	private func append(_ value_new: Double?, to kind_metric: MetricKind) {
		guard let value_new else {
			return
		}
		var values_metric = histories_metric[kind_metric, default: []]
		values_metric.append(value_new)
		if values_metric.count > 48 {
			values_metric.removeFirst(values_metric.count - 48)
		}
		histories_metric[kind_metric] = values_metric
	}
}
