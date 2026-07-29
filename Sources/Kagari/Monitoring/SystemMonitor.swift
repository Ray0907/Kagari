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
	@Published private(set) var state_watch_log = WatchLogState.empty
	@Published private(set) var is_watch_log_enabled: Bool
	@Published private(set) var is_smart_alerts_enabled: Bool
	@Published private(set) var state_smart_alert_authorization =
		SmartAlertAuthorizationState.notDetermined

	private let sampler_system: SystemSampler
	private let store_watch_log: WatchLogStore
	private let coordinator_smart_alerts: SmartAlertCoordinator
	private var engine_status: KagariStatusEngine
	private var task_sampling: Task<Void, Never>?
	private let interval_sampling: Duration

	init(
		sampler_system: SystemSampler = SystemSampler(),
		engine_status: KagariStatusEngine = KagariStatusEngine(),
		store_watch_log: WatchLogStore = WatchLogStore(),
		coordinator_smart_alerts: SmartAlertCoordinator = SmartAlertCoordinator(
			client: SystemSmartAlertClient()
		),
		interval_sampling: Duration = .seconds(2)
	) {
		self.sampler_system = sampler_system
		self.engine_status = engine_status
		self.store_watch_log = store_watch_log
		self.coordinator_smart_alerts = coordinator_smart_alerts
		self.interval_sampling = interval_sampling
		is_watch_log_enabled = UserDefaults.standard.object(
			forKey: "watchLogEnabled"
		) as? Bool ?? true
		is_smart_alerts_enabled = UserDefaults.standard.bool(
			forKey: SmartAlertPreferences.key_enabled
		)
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
			state_watch_log = await store_watch_log.load()
			await refreshSmartAlertAuthorization()
			while !Task.isCancelled {
				let snapshot_new = await sampler_system.sample()
				apply(snapshot_new)
				await evaluateSmartAlerts(snapshot_new)
				if is_watch_log_enabled {
					state_watch_log = await store_watch_log.record(
						snapshot: snapshot_new,
						reaction: reaction_current
					)
				}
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

	func setWatchLogEnabled(_ is_enabled: Bool) {
		is_watch_log_enabled = is_enabled
		UserDefaults.standard.set(is_enabled, forKey: "watchLogEnabled")
		if !is_enabled {
			Task { [weak self] in
				guard let self else {
					return
				}
				state_watch_log = await store_watch_log.pause()
			}
		}
	}

	func clearWatchLog() async {
		state_watch_log = await store_watch_log.clear()
	}

	func setSmartAlertsEnabled(_ is_enabled: Bool) async {
		guard is_enabled else {
			is_smart_alerts_enabled = false
			UserDefaults.standard.set(
				false,
				forKey: SmartAlertPreferences.key_enabled
			)
			return
		}
		var state_authorization = await coordinator_smart_alerts
			.getAuthorizationState()
		if state_authorization == .notDetermined {
			state_authorization = await coordinator_smart_alerts
				.requestAuthorization()
		}
		state_smart_alert_authorization = state_authorization
		is_smart_alerts_enabled = state_authorization == .authorized
		UserDefaults.standard.set(
			is_smart_alerts_enabled,
			forKey: SmartAlertPreferences.key_enabled
		)
	}

	func refreshSmartAlertAuthorization() async {
		let state_authorization = await coordinator_smart_alerts
			.getAuthorizationState()
		state_smart_alert_authorization = state_authorization
		if is_smart_alerts_enabled && state_authorization != .authorized {
			is_smart_alerts_enabled = false
			UserDefaults.standard.set(
				false,
				forKey: SmartAlertPreferences.key_enabled
			)
		}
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

	private func evaluateSmartAlerts(_ snapshot_current: SystemSnapshot) async {
		let status_current = WatchLogStatus.make(
			snapshot: snapshot_current,
			reaction: reaction_current
		)
		let preferences_alerts = SmartAlertPreferences.load(
			is_enabled: is_smart_alerts_enabled
		)
		let time_muted_until = UserDefaults.standard.object(
			forKey: SmartAlertPreferences.key_muted_until
		) as? Date
		await coordinator_smart_alerts.evaluate(
			status: status_current,
			snapshot: snapshot_current,
			at: snapshot_current.time_sampled,
			preferences: preferences_alerts,
			muted_until: time_muted_until
		)
	}
}
