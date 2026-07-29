import AppKit
import Foundation
@preconcurrency import UserNotifications

extension Notification.Name {
	static let openKagariWatchLog = Notification.Name("openKagariWatchLog")
}

final class KagariAppDelegate: NSObject, NSApplicationDelegate,
	UNUserNotificationCenterDelegate {
	func applicationDidFinishLaunching(_ notification: Notification) {
		let center_notifications = UNUserNotificationCenter.current()
		center_notifications.delegate = self
		SystemSmartAlertClient.registerCategory()
	}

	func userNotificationCenter(
		_ center: UNUserNotificationCenter,
		willPresent notification: UNNotification,
		withCompletionHandler completion_handler:
			@escaping (UNNotificationPresentationOptions) -> Void
	) {
		completion_handler([.banner, .sound])
	}

	func userNotificationCenter(
		_ center: UNUserNotificationCenter,
		didReceive response: UNNotificationResponse,
		withCompletionHandler completion_handler: @escaping () -> Void
	) {
		let action_alert = SmartAlertNotificationAction.resolve(
			response.actionIdentifier,
			default_identifier: UNNotificationDefaultActionIdentifier
		)
		handle(action_alert)
		completion_handler()
	}

	private func handle(_ action_alert: SmartAlertNotificationAction) {
		switch action_alert {
		case .openWatchLog:
			UserDefaults.standard.set(
				true,
				forKey: SmartAlertNotificationAction.key_open_watch_log_requested
			)
			DispatchQueue.main.async {
				NSApp.activate(ignoringOtherApps: true)
				NotificationCenter.default.post(name: .openKagariWatchLog, object: nil)
				NSApp.windows.first(where: { $0.title == "Kagari" })?
					.makeKeyAndOrderFront(nil)
			}
		case .muteOneHour:
			guard let time_muted_until = action_alert.getMutedUntil(at: .now) else {
				return
			}
			UserDefaults.standard.set(
				time_muted_until,
				forKey: SmartAlertPreferences.key_muted_until
			)
		case .ignore:
			break
		}
	}
}
