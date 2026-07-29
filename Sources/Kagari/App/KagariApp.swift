import AppKit
import SwiftUI

@main
struct KagariApp: App {
	@NSApplicationDelegateAdaptor(KagariAppDelegate.self)
	private var delegate_app
	@StateObject private var monitor_system = SystemMonitor()
	@AppStorage("menuBarMetric")
	private var menu_bar_metric_raw = MenuBarMetric.cpu.rawValue

	var body: some Scene {
		WindowGroup("Kagari", id: "dashboard") {
			DashboardView()
				.environmentObject(monitor_system)
		}
		.defaultSize(width: 1_180, height: 780)
		.windowStyle(.hiddenTitleBar)

		MenuBarExtra {
			MenuBarHUDView()
				.environmentObject(monitor_system)
		} label: {
			HStack(spacing: 4) {
				KagariSilhouette()
					.fill(.primary)
					.frame(width: 12, height: 14)
				Text(
					menu_bar_metric.getValue(
						from: monitor_system.snapshot_current
					)
				)
				.monospacedDigit()
			}
		}
		.menuBarExtraStyle(.window)

		Settings {
			SettingsView()
				.environmentObject(monitor_system)
		}
	}

	private var menu_bar_metric: MenuBarMetric {
		MenuBarMetric(rawValue: menu_bar_metric_raw) ?? .cpu
	}
}
