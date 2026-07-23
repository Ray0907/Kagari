import Foundation
import SwiftUI

struct HealthSummary {
	let score: Int
	let title: String
	let detail: String
	let tint: Color

	static func make(
		from snapshot_current: SystemSnapshot,
		reaction reaction_current: KagariReaction
	) -> HealthSummary {
		var score_current = 100
		if snapshot_current.cpu_percent > 85 {
			score_current -= 12
		}
		if snapshot_current.memory_percent > 88 {
			score_current -= 14
		}
		if snapshot_current.thermal_state == .serious {
			score_current -= 18
		}
		if snapshot_current.thermal_state == .critical {
			score_current -= 35
		}
		if let temperature = snapshot_current.temperature_celsius,
			temperature > 90 {
			score_current -= 20
		}
		if let battery = snapshot_current.battery_percent,
			battery < 15,
			!snapshot_current.is_charging {
			score_current -= 10
		}

		if snapshot_current.thermal_state == .critical {
			return HealthSummary(
				score: max(0, score_current),
				title: "Critical",
				detail: "macOS reports critical thermal pressure",
				tint: KagariTheme.coral
			)
		}

		switch reaction_current {
		case .healthy:
			return HealthSummary(
				score: max(0, score_current),
				title: "Healthy",
				detail: "All available checks look normal",
				tint: KagariTheme.mint
			)
		case .overheated:
			return HealthSummary(
				score: max(0, score_current),
				title: "Overheated",
				detail: "Temperature needs attention",
				tint: KagariTheme.coral
			)
		case .fanBoost:
			return HealthSummary(
				score: max(0, score_current),
				title: "Fan Boost",
				detail: "Cooling system is working harder",
				tint: KagariTheme.amber
			)
		case .memoryPressure:
			return HealthSummary(
				score: max(0, score_current),
				title: "Memory Pressure",
				detail: "Apps are competing for memory",
				tint: KagariTheme.amber
			)
		case .lowBattery:
			return HealthSummary(
				score: max(0, score_current),
				title: "Low Battery",
				detail: "Connect your Mac to power",
				tint: KagariTheme.amber
			)
		case .recovery:
			return HealthSummary(
				score: max(0, score_current),
				title: "Recovering",
				detail: "Metrics are returning to normal",
				tint: KagariTheme.mint
			)
		}
	}
}
