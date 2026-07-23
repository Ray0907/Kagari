import AppKit
import SwiftUI

enum KagariTheme {
	static let mint = Color(red: 0.36, green: 0.86, blue: 0.66)
	static let amber = Color(red: 1.00, green: 0.68, blue: 0.30)
	static let coral = Color(red: 1.00, green: 0.35, blue: 0.24)
	static let blue = Color(red: 0.35, green: 0.56, blue: 1.00)
	static let graphite = Color(red: 0.075, green: 0.085, blue: 0.095)
	static let spring = Animation.spring(
		response: 0.36,
		dampingFraction: 1,
		blendDuration: 0
	)
}

struct GlassPanelModifier: ViewModifier {
	@Environment(\.accessibilityReduceTransparency)
	private var should_reduce_transparency

	@Environment(\.accessibilityDifferentiateWithoutColor)
	private var should_increase_definition

	let radius_corner: CGFloat

	func body(content: Content) -> some View {
		content
			.background {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.fill(backgroundStyle)
			}
			.overlay {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.strokeBorder(
						Color.primary.opacity(should_increase_definition ? 0.28 : 0.10),
						lineWidth: should_increase_definition ? 1.25 : 0.75
					)
			}
			.clipShape(
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
			)
	}

	private var backgroundStyle: AnyShapeStyle {
		if should_reduce_transparency {
			return AnyShapeStyle(Color(nsColor: .windowBackgroundColor))
		}
		return AnyShapeStyle(.ultraThinMaterial)
	}
}

extension View {
	func glassPanel(radius_corner: CGFloat = 18) -> some View {
		modifier(GlassPanelModifier(radius_corner: radius_corner))
	}
}

struct WindowMaterialView: NSViewRepresentable {
	func makeNSView(context: Context) -> NSVisualEffectView {
		let view_material = NSVisualEffectView()
		view_material.material = .hudWindow
		view_material.blendingMode = .behindWindow
		view_material.state = .active
		return view_material
	}

	func updateNSView(_ view_material: NSVisualEffectView, context: Context) {}
}
