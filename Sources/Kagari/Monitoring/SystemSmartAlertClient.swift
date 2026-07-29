import Foundation
@preconcurrency import UserNotifications

struct SystemSmartAlertClient: SmartAlertNotificationClient {
	func getAuthorizationState() async -> SmartAlertAuthorizationState {
		let settings_notifications = await UNUserNotificationCenter.current()
			.notificationSettings()
		return mapAuthorization(settings_notifications.authorizationStatus)
	}

	func requestAuthorization() async -> SmartAlertAuthorizationState {
		do {
			_ = try await UNUserNotificationCenter.current().requestAuthorization(
				options: [.alert, .sound]
			)
		} catch {
			return .denied
		}
		return await getAuthorizationState()
	}

	func deliver(_ event_alert: SmartAlertEvent) async throws {
		let content_alert = UNMutableNotificationContent()
		content_alert.title = event_alert.title
		content_alert.body = event_alert.body
		content_alert.sound = .default
		content_alert.categoryIdentifier =
			SmartAlertNotificationAction.identifier_category
		content_alert.threadIdentifier = "KAGARI_SYSTEM_HEALTH"
		content_alert.userInfo = ["status": event_alert.status.rawValue]

		let request_alert = UNNotificationRequest(
			identifier: "kagari-\(event_alert.status.rawValue)-\(UUID().uuidString)",
			content: content_alert,
			trigger: nil
		)
		try await UNUserNotificationCenter.current().add(request_alert)
	}

	static func registerCategory() {
		let action_open = UNNotificationAction(
			identifier: SmartAlertNotificationAction.identifier_open_watch_log,
			title: "Open Watch Log",
			options: [.foreground]
		)
		let action_mute = UNNotificationAction(
			identifier: SmartAlertNotificationAction.identifier_mute_one_hour,
			title: "Mute for 1 Hour",
			options: []
		)
		let category_alerts = UNNotificationCategory(
			identifier: SmartAlertNotificationAction.identifier_category,
			actions: [action_open, action_mute],
			intentIdentifiers: [],
			options: []
		)
		UNUserNotificationCenter.current().setNotificationCategories([category_alerts])
	}

	private func mapAuthorization(
		_ status_authorization: UNAuthorizationStatus
	) -> SmartAlertAuthorizationState {
		switch status_authorization {
		case .notDetermined:
			return .notDetermined
		case .denied:
			return .denied
		case .authorized, .provisional, .ephemeral:
			return .authorized
		@unknown default:
			return .notDetermined
		}
	}
}
