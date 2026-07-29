import AppKit
import SwiftUI

enum KagariTheme {
	static let mint = Color(red: 0.36, green: 0.86, blue: 0.66)
	static let amber = Color(red: 1.00, green: 0.68, blue: 0.30)
	static let coral = Color(red: 1.00, green: 0.35, blue: 0.24)
	static let blue = Color(red: 0.35, green: 0.56, blue: 1.00)
	static let graphite = Color(red: 0.075, green: 0.085, blue: 0.095)
	static let mint_readable = makeAdaptiveColor(
		dark: NSColor(red: 0.36, green: 0.86, blue: 0.66, alpha: 1),
		light: NSColor(red: 0.04, green: 0.43, blue: 0.27, alpha: 1)
	)
	static let amber_readable = makeAdaptiveColor(
		dark: NSColor(red: 1.00, green: 0.68, blue: 0.30, alpha: 1),
		light: NSColor(red: 0.66, green: 0.32, blue: 0.02, alpha: 1)
	)
	static let blue_readable = makeAdaptiveColor(
		dark: NSColor(red: 0.35, green: 0.56, blue: 1.00, alpha: 1),
		light: NSColor(red: 0.12, green: 0.35, blue: 0.72, alpha: 1)
	)
	static let spring = Animation.spring(
		response: 0.36,
		dampingFraction: 1,
		blendDuration: 0
	)

	private static func makeAdaptiveColor(dark: NSColor, light: NSColor) -> Color {
		Color(
			nsColor: NSColor(name: nil) { appearance_current in
				let appearance_match = appearance_current.bestMatch(
					from: [.darkAqua, .aqua]
				)
				return appearance_match == .darkAqua ? dark : light
			}
		)
	}
}

struct GlassPanelModifier: ViewModifier {
	@Environment(\.accessibilityReduceTransparency)
	private var should_reduce_transparency

	@Environment(\.colorSchemeContrast)
	private var contrast_color

	@Environment(\.accessibilityDifferentiateWithoutColor)
	private var should_differentiate_without_color

	let radius_corner: CGFloat

	func body(content: Content) -> some View {
		let should_define_boundary = contrast_color == .increased
			|| should_differentiate_without_color
		content
			.background {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.fill(backgroundStyle)
			}
			.overlay {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.strokeBorder(
						Color.primary.opacity(should_define_boundary ? 0.34 : 0.10),
						lineWidth: should_define_boundary ? 1.4 : 0.75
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

struct DataSurfaceModifier: ViewModifier {
	@Environment(\.accessibilityReduceTransparency)
	private var should_reduce_transparency

	@Environment(\.colorSchemeContrast)
	private var contrast_color

	let radius_corner: CGFloat

	func body(content: Content) -> some View {
		let opacity_surface = should_reduce_transparency ? 1.0 : 0.48
		let should_increase_contrast = contrast_color == .increased

		content
			.background {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.fill(
						Color(nsColor: .controlBackgroundColor)
							.opacity(opacity_surface)
					)
			}
			.overlay {
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
					.strokeBorder(
						Color.primary.opacity(
							should_increase_contrast ? 0.30 : 0.075
						),
						lineWidth: should_increase_contrast ? 1.25 : 0.75
					)
			}
			.clipShape(
				RoundedRectangle(cornerRadius: radius_corner, style: .continuous)
			)
	}
}

extension View {
	func glassPanel(radius_corner: CGFloat = 18) -> some View {
		modifier(GlassPanelModifier(radius_corner: radius_corner))
	}

	func dataSurface(radius_corner: CGFloat = 16) -> some View {
		modifier(DataSurfaceModifier(radius_corner: radius_corner))
	}
}

struct WindowMaterialView: View {
	@Environment(\.accessibilityReduceTransparency)
	private var should_reduce_transparency

	var body: some View {
		if should_reduce_transparency {
			Color(nsColor: .windowBackgroundColor)
		} else {
			VisualEffectMaterialView()
		}
	}
}

private struct VisualEffectMaterialView: NSViewRepresentable {
	func makeNSView(context: Context) -> NSVisualEffectView {
		let view_material = NSVisualEffectView()
		view_material.material = .hudWindow
		view_material.blendingMode = .behindWindow
		view_material.state = .active
		return view_material
	}

	func updateNSView(_ view_material: NSVisualEffectView, context: Context) {}
}
