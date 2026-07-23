import SwiftUI

struct ProcessTableView: View {
	let processes_current: [ProcessSnapshot]
	var limit_rows = 8
	var is_compact = false

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			Text("PROCESSES")
				.font(.caption.weight(.semibold))
				.tracking(0.8)
				.foregroundStyle(.secondary)
				.padding(.bottom, 12)

			if processes_current.isEmpty {
				ContentUnavailableView(
					"Collecting process activity",
					systemImage: "waveform.path.ecg"
				)
				.frame(maxWidth: .infinity, minHeight: 120)
			} else if is_compact {
				compactRows
			} else {
				fullTable
			}
		}
		.padding(16)
		.background(
			Color(nsColor: .controlBackgroundColor).opacity(0.42),
			in: RoundedRectangle(cornerRadius: 16, style: .continuous)
		)
		.overlay {
			RoundedRectangle(cornerRadius: 16, style: .continuous)
				.strokeBorder(Color.primary.opacity(0.075))
		}
	}

	private var compactRows: some View {
		VStack(spacing: 0) {
			ForEach(processes_current.prefix(limit_rows)) { process_current in
				HStack(spacing: 8) {
					Image(systemName: "app.dashed")
						.foregroundStyle(.secondary)
					Text(process_current.name)
						.lineLimit(1)
					Spacer()
					Text(
						MetricFormatter.formatPercent(process_current.cpu_percent)
					)
					.monospacedDigit()
					.foregroundStyle(
						process_current.cpu_percent > 60
							? KagariTheme.amber
							: Color.secondary
					)
					Text(MetricFormatter.formatBytes(process_current.memory_bytes))
						.monospacedDigit()
						.foregroundStyle(.secondary)
						.frame(width: 72, alignment: .trailing)
				}
				.font(.caption)
				.padding(.vertical, 7)
				.overlay(alignment: .bottom) {
					Divider().opacity(0.45)
				}
			}
		}
	}

	private var fullTable: some View {
		Grid(horizontalSpacing: 16, verticalSpacing: 0) {
			GridRow {
				headerText("Name", alignment: .leading)
				.gridColumnAlignment(.leading)
				headerText("CPU", alignment: .trailing)
				headerText("Memory", alignment: .trailing)
				headerText("Threads", alignment: .trailing)
				headerText("PID", alignment: .trailing)
			}
			.padding(.bottom, 8)

			ForEach(processes_current.prefix(limit_rows)) { process_current in
				Divider()
					.gridCellColumns(5)
					.opacity(0.45)
				GridRow {
					Label(process_current.name, systemImage: "app.dashed")
						.lineLimit(1)
						.gridColumnAlignment(.leading)
					valueText(
						MetricFormatter.formatPercent(process_current.cpu_percent)
					)
					valueText(MetricFormatter.formatBytes(process_current.memory_bytes))
					valueText("\(process_current.thread_count)")
					valueText("\(process_current.id)")
				}
				.padding(.vertical, 8)
			}
		}
	}

	private func headerText(
		_ text_header: String,
		alignment: Alignment
	) -> some View {
		Text(text_header)
			.font(.caption)
			.foregroundStyle(.secondary)
			.frame(maxWidth: .infinity, alignment: alignment)
	}

	private func valueText(_ text_value: String) -> some View {
		Text(text_value)
			.font(.caption.monospacedDigit())
			.frame(maxWidth: .infinity, alignment: .trailing)
	}
}
