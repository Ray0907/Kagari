import SwiftUI

private enum DashboardSection: String, CaseIterable, Identifiable {
	case overview = "Overview"
	case performance = "Performance"
	case processes = "Processes"
	case sensors = "Sensors"
	case watchLog = "Watch Log"

	var id: String { rawValue }
}

struct DashboardView: View {
	@Environment(\.colorScheme) private var color_scheme
	@Environment(\.accessibilityReduceMotion) private var should_reduce_motion
	@EnvironmentObject private var monitor_system: SystemMonitor
	@AppStorage("characterVisible") private var character_visible = true
	@AppStorage("characterStateReactionsEnabled")
	private var state_reactions_enabled = true
	@State private var section_selected = DashboardSection.overview

	private let columns_dashboard = [
		GridItem(.adaptive(minimum: 220, maximum: 320), spacing: 12)
	]

	var body: some View {
		ZStack {
			WindowMaterialView()
				.ignoresSafeArea()
			KagariTheme.graphite.opacity(color_scheme == .dark ? 0.76 : 0.18)
				.ignoresSafeArea()

			VStack(spacing: 14) {
				navigationBar
				.padding(.horizontal, 18)
				.padding(.top, 14)

				ScrollView {
					contentSection
						.padding(.horizontal, 18)
						.padding(.bottom, 18)
				}
				.scrollIndicators(.hidden)
			}
		}
		.frame(minWidth: 940, minHeight: 620)
		.onAppear {
			monitor_system.startSampling()
			openWatchLogIfRequested()
		}
		.onReceive(
			NotificationCenter.default.publisher(for: .openKagariWatchLog)
		) { _ in
			openWatchLog()
		}
	}

	private var navigationBar: some View {
		HStack(spacing: 16) {
			Label("Kagari", systemImage: "flame.fill")
				.font(.headline)
				.foregroundStyle(KagariTheme.mint)

			Spacer()

			Picker("Section", selection: $section_selected) {
				ForEach(DashboardSection.allCases) { section_dashboard in
					Text(section_dashboard.rawValue)
						.tag(section_dashboard)
				}
			}
			.pickerStyle(.segmented)
			.labelsHidden()
			.frame(width: 570)

			Spacer()

			SettingsLink {
				Image(systemName: "gearshape")
			}
			.buttonStyle(.plain)
			.help("Kagari Settings")
		}
		.padding(.horizontal, 16)
		.frame(height: 48)
		.glassPanel(radius_corner: 24)
	}

	@ViewBuilder
	private var contentSection: some View {
		switch section_selected {
		case .overview:
			overviewContent
		case .performance:
			performanceContent
		case .processes:
			ProcessTableView(
				processes_current: monitor_system.snapshot_current.processes,
				limit_rows: 12
			)
		case .sensors:
			sensorsContent
		case .watchLog:
			WatchLogView()
		}
	}

	private var overviewContent: some View {
		VStack(spacing: 12) {
			LazyVGrid(columns: columns_dashboard, spacing: 12) {
				StatusHero(
					snapshot_current: monitor_system.snapshot_current,
					reaction_current: monitor_system.reaction_current
				)
				.animation(
					should_reduce_motion
						? .easeOut(duration: 0.14)
						: KagariTheme.spring,
					value: monitor_system.reaction_current
				)

				ForEach(primaryCards + secondaryCards) { card_metric in
					makeMetricCard(card_metric)
				}

				ForEach(sensorCards.suffix(2)) { card_metric in
					makeMetricCard(card_metric)
				}
			}

			ProcessTableView(
				processes_current: monitor_system.snapshot_current.processes
			)
		}
	}

	private var performanceContent: some View {
		VStack(spacing: 12) {
			LazyVGrid(columns: columns_dashboard, spacing: 12) {
				ForEach(primaryCards + secondaryCards) { card_metric in
					makeMetricCard(card_metric)
				}
			}

			ProcessTableView(
				processes_current: monitor_system.snapshot_current.processes,
				limit_rows: 12
			)
		}
	}

	private var sensorsContent: some View {
		VStack(spacing: 12) {
			LazyVGrid(columns: columns_dashboard, spacing: 12) {
				ForEach(sensorCards) { card_metric in
					makeMetricCard(card_metric)
				}
			}

			HStack(alignment: .top, spacing: 14) {
				if character_visible
					&& monitor_system.snapshot_current.thermal_state != .critical {
					KagariView(
						reaction: state_reactions_enabled
							? monitor_system.reaction_current
							: .healthy
					)
						.frame(width: 120)
				}
				VStack(alignment: .leading, spacing: 8) {
					Text("Sensor availability")
						.font(.headline)
					Text(
						"CPU, memory, disk, network, battery, thermal pressure, "
							+ "and process activity use public macOS interfaces. "
							+ "GPU, temperature, and fan counters appear when the "
							+ "current hardware exposes them."
					)
					.foregroundStyle(.secondary)
					.fixedSize(horizontal: false, vertical: true)
				}
			}
			.padding(18)
			.frame(maxWidth: .infinity, alignment: .leading)
			.glassPanel()
		}
	}

	private var primaryCards: [MetricPresentation] {
		MetricPresentationFactory.makePrimary(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
	}

	private var secondaryCards: [MetricPresentation] {
		MetricPresentationFactory.makeSecondary(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
	}

	private var sensorCards: [MetricPresentation] {
		MetricPresentationFactory.makeSensorCards(
			snapshot: monitor_system.snapshot_current,
			histories: monitor_system.histories_metric
		)
	}

	private func makeMetricCard(_ card_metric: MetricPresentation) -> some View {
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
			caption_history: card_metric.history_caption
		)
	}

	private func openWatchLogIfRequested() {
		guard UserDefaults.standard.bool(
			forKey: SmartAlertNotificationAction.key_open_watch_log_requested
		) else {
			return
		}
		openWatchLog()
	}

	private func openWatchLog() {
		section_selected = .watchLog
		UserDefaults.standard.removeObject(
			forKey: SmartAlertNotificationAction.key_open_watch_log_requested
		)
	}
}
