import Foundation

protocol SmartAlertNotificationClient: Sendable {
	func getAuthorizationState() async -> SmartAlertAuthorizationState
	func requestAuthorization() async -> SmartAlertAuthorizationState
	func deliver(_ event_alert: SmartAlertEvent) async throws
}

actor SmartAlertCoordinator {
	private let client_alerts: any SmartAlertNotificationClient
	private var policy_alerts: SmartAlertPolicy

	init(
		client: any SmartAlertNotificationClient,
		policy: SmartAlertPolicy = SmartAlertPolicy()
	) {
		client_alerts = client
		policy_alerts = policy
	}

	func getAuthorizationState() async -> SmartAlertAuthorizationState {
		await client_alerts.getAuthorizationState()
	}

	func requestAuthorization() async -> SmartAlertAuthorizationState {
		await client_alerts.requestAuthorization()
	}

	func evaluate(
		status status_current: WatchLogStatus,
		snapshot snapshot_current: SystemSnapshot,
		at time_current: Date,
		preferences preferences_alerts: SmartAlertPreferences,
		muted_until time_muted_until: Date?
	) async {
		guard let event_alert = policy_alerts.evaluate(
			status: status_current,
			snapshot: snapshot_current,
			at: time_current,
			preferences: preferences_alerts,
			muted_until: time_muted_until
		) else {
			return
		}
		try? await client_alerts.deliver(event_alert)
	}
}
