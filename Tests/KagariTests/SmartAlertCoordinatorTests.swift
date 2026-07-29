import Foundation
import Testing
@testable import Kagari

@Suite("Smart Alert coordinator")
struct SmartAlertCoordinatorTests {
	@Test("Coordinator forwards authorization and policy-approved events")
	func forwardsAuthorizedEvents() async {
		let client_alerts = RecordingSmartAlertClient(
			state_authorization: .authorized
		)
		let coordinator_alerts = SmartAlertCoordinator(client: client_alerts)
		let snapshot_pressure = makeSnapshot(memory_percent: 95)

		let state_authorization = await coordinator_alerts.requestAuthorization()
		await coordinator_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: .now,
			preferences: .standard(is_enabled: true),
			muted_until: nil
		)
		await coordinator_alerts.evaluate(
			status: .memoryPressure,
			snapshot: snapshot_pressure,
			at: .now.addingTimeInterval(5),
			preferences: .standard(is_enabled: true),
			muted_until: nil
		)
		let events_delivered = await client_alerts.getDeliveredEvents()

		#expect(state_authorization == .authorized)
		#expect(events_delivered.count == 1)
		#expect(events_delivered[0].status == .memoryPressure)
	}

	@Test("Disabled preferences never reach the notification client")
	func skipsDisabledEvents() async {
		let client_alerts = RecordingSmartAlertClient(
			state_authorization: .authorized
		)
		let coordinator_alerts = SmartAlertCoordinator(client: client_alerts)

		await coordinator_alerts.evaluate(
			status: .overheated,
			snapshot: makeSnapshot(thermal_state: .serious),
			at: .now,
			preferences: .standard(is_enabled: false),
			muted_until: nil
		)

		#expect(await client_alerts.getDeliveredEvents().isEmpty)
	}

	private func makeSnapshot(
		memory_percent: Double = 20,
		thermal_state: ThermalCondition = .nominal
	) -> SystemSnapshot {
		SystemSnapshot(
			time_sampled: .now,
			cpu_percent: 20,
			gpu_percent: 30,
			memory_percent: memory_percent,
			memory_used_bytes: 5_000_000_000,
			memory_total_bytes: 16_000_000_000,
			disk_free_bytes: 100_000_000_000,
			disk_total_bytes: 500_000_000_000,
			network_download_bytes_per_second: 20_000,
			network_upload_bytes_per_second: 5_000,
			battery_percent: 80,
			is_charging: false,
			temperature_celsius: 70,
			fan_rpm: 1_200,
			thermal_state: thermal_state,
			processes: []
		)
	}
}

private actor RecordingSmartAlertClient: SmartAlertNotificationClient {
	private let state_authorization: SmartAlertAuthorizationState
	private var events_delivered: [SmartAlertEvent] = []

	init(state_authorization: SmartAlertAuthorizationState) {
		self.state_authorization = state_authorization
	}

	func getAuthorizationState() async -> SmartAlertAuthorizationState {
		state_authorization
	}

	func requestAuthorization() async -> SmartAlertAuthorizationState {
		state_authorization
	}

	func deliver(_ event_alert: SmartAlertEvent) async throws {
		events_delivered.append(event_alert)
	}

	func getDeliveredEvents() -> [SmartAlertEvent] {
		events_delivered
	}
}
