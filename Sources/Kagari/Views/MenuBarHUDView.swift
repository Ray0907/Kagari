import AppKit
import SwiftUI

struct MenuBarHUDView: View {
	@Environment(\.colorScheme) private var color_scheme
	@Environment(\.openWindow) private var open_window
	@EnvironmentObject private var monitor_system: SystemMonitor

	private let columns_hud = [
		GridItem(.flexible(), spacing: 10),
		GridItem(.flexible(), spacing: 10)
	]

	var body: some View {
		ScrollView {
			VStack(spacing: 10) {
				StatusHero(
					snapshot_current: monitor_system.snapshot_current,
					reaction_current: monitor_system.reaction_current,
					is_compact: true
				)

				deviceMetadata

				LazyVGrid(columns: columns_hud, spacing: 10) {
					ForEach(
						Array(cards_compact.enumerated()),
						id: \.offset
					) { _, card_metric in
						MetricCard(
							title_metric: card_metric.title,
							icon_metric: card_metric.icon,
							value_metric: card_metric.value,
							detail_metric: card_metric.detail,
							tint_metric: card_metric.tint,
							values_history: card_metric.history,
							progress_metric: card_metric.progress,
							range_history: card_metric.history_range,
							threshold_history: card_metric.history_threshold,
							caption_history: card_metric.history_caption,
							is_compact: true
						)
					}
				}

				if let card_battery = cards_sensor.last {
					MetricCard(
						title_metric: card_battery.title,
						icon_metric: card_battery.icon,
						value_metric: card_battery.value,
						detail_metric: card_battery.detail,
						tint_metric: card_battery.tint,
						values_history: card_battery.history,
						progress_metric: card_battery.progress,
						range_history: card_battery.history_range,
						threshold_history: card_battery.history_threshold,
						caption_history: card_battery.history_caption,
						is_compact: true
					)
				}

				ProcessTableView(
					processes_current: monitor_system.snapshot_current.processes,
					limit_rows: 5,
					is_compact: true
				)

				footerActions
			}
			.padding(12)
		}
		.scrollIndicators(.hidden)
		.frame(width: 400, height: 720)
		.background {
			WindowMaterialView()
				.overlay(
					KagariTheme.graphite.opacity(
						color_scheme == .dark ? 0.72 : 0.16
					)
				)
		}
		.onAppear {
			monitor_system.startSampling()
		}
	}

	private var cards_compact: [MetricPresentation] {
		let cards_primary = MetricPresentationFactory.makePrimary(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
		let cards_secondary = MetricPresentationFactory.makeSecondary(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
		let card_fan = cards_sensor.dropFirst().first
		return cards_primary + cards_secondary + (card_fan.map { [$0] } ?? [])
	}

	private var cards_sensor: [MetricPresentation] {
		MetricPresentationFactory.makeSensorCards(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
	}

	private var deviceMetadata: some View {
		let metadata_device = DeviceMetadata.current
		return VStack(alignment: .leading, spacing: 5) {
			Label(metadata_device.primary_text, systemImage: "laptopcomputer")
				.font(.caption.weight(.medium))
			Text(metadata_device.getSecondaryText())
				.font(.caption2)
				.foregroundStyle(.secondary)
		}
		.padding(12)
		.frame(maxWidth: .infinity, alignment: .leading)
		.dataSurface(radius_corner: 12)
		.accessibilityElement(children: .combine)
	}

	private var footerActions: some View {
		HStack(spacing: 10) {
			Button {
				open_window(id: "dashboard")
				NSApp.activate(ignoringOtherApps: true)
			} label: {
				Label("Dashboard", systemImage: "macwindow")
					.frame(maxWidth: .infinity)
			}

			SettingsLink {
				Label("Settings", systemImage: "gearshape")
					.frame(maxWidth: .infinity)
			}

			Button {
				NSApp.terminate(nil)
			} label: {
				Image(systemName: "power")
			}
			.help("Quit Kagari")
		}
		.controlSize(.large)
	}
}
