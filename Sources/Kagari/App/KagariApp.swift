import AppKit
import SwiftUI

@main
struct KagariApp: App {
	@StateObject private var monitor_system = SystemMonitor()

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
					MetricFormatter.formatPercent(
						monitor_system.snapshot_current.cpu_percent
					)
				)
				.monospacedDigit()
			}
		}
		.menuBarExtraStyle(.window)

		Settings {
			SettingsView()
		}
	}
}
