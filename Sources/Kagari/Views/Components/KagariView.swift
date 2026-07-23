import SwiftUI

struct KagariView: View {
	@Environment(\.accessibilityReduceMotion)
	private var should_reduce_motion

	@AppStorage("characterReactionsEnabled")
	private var reactions_enabled = true

	let reaction: KagariReaction

	@State private var point_hover: CGPoint?
	@State private var rotation_flick = 0.0
	@State private var task_flick: Task<Void, Never>?

	var body: some View {
		GeometryReader { geometry in
			let size_view = geometry.size
			let offset_eyes = getEyeOffset(in: size_view)

			ZStack {
				makeBodyShape(size_view)
				.scaleEffect(
					x: reaction == .memoryPressure ? 0.82 : 1,
					y: reaction == .lowBattery ? 0.93 : 1,
					anchor: .bottom
				)
				.rotationEffect(.degrees(getStatusRotation() + rotation_flick))

				makeFace(size_view, eye_offset: offset_eyes)
					.opacity(reaction == .fanBoost ? 0.94 : 1)

				if reaction == .overheated {
					makeThermometer(size_view)
				}
				if reaction == .fanBoost {
					makeAirflow(size_view)
				}
				if reaction == .recovery {
					makeRecoveryPuff(size_view)
				}
			}
			.contentShape(Rectangle())
			.onContinuousHover { phase_hover in
				switch phase_hover {
				case let .active(location):
					point_hover = location
				case .ended:
					point_hover = nil
				}
			}
			.onLongPressGesture(
				minimumDuration: 0,
				maximumDistance: 10,
				perform: {},
				onPressingChanged: { is_pressing in
					if is_pressing {
						triggerFlick()
					}
				}
			)
		}
		.aspectRatio(0.9, contentMode: .fit)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel("Kagari, \(reaction.title)")
		.accessibilityHint("Press to make Kagari shake its crown")
		.onDisappear {
			task_flick?.cancel()
		}
	}

	private func makeBodyShape(_ size_view: CGSize) -> some View {
		let tint_rim = getRimColor()
		let tint_core = getCoreColor()

		return ZStack {
			KagariSilhouette()
				.fill(
					LinearGradient(
						colors: [
							Color.white.opacity(0.22),
							KagariTheme.graphite.opacity(0.88),
							tint_core.opacity(0.17)
						],
						startPoint: .topLeading,
						endPoint: .bottomTrailing
					)
				)
				.overlay {
					KagariSilhouette()
						.strokeBorder(
							LinearGradient(
								colors: [
									tint_rim.opacity(0.92),
									Color.white.opacity(0.22),
									tint_rim.opacity(0.45)
								],
								startPoint: .topLeading,
								endPoint: .bottomTrailing
							),
							lineWidth: max(1, size_view.width * 0.016)
						)
				}
				.shadow(
					color: tint_core.opacity(0.26),
					radius: size_view.width * 0.09,
					y: size_view.height * 0.035
				)

			Ellipse()
				.fill(
					RadialGradient(
						colors: [
							tint_core.opacity(reaction == .lowBattery ? 0.52 : 0.95),
							tint_core.opacity(0.28),
							.clear
						],
						center: .center,
						startRadius: 1,
						endRadius: size_view.width * 0.34
					)
				)
				.frame(
					width: size_view.width * 0.64,
					height: size_view.height * 0.44
				)
				.offset(y: size_view.height * 0.18)
		}
	}

	private func makeFace(
		_ size_view: CGSize,
		eye_offset: CGSize
	) -> some View {
		VStack(spacing: size_view.height * 0.04) {
			HStack(spacing: size_view.width * 0.20) {
				makeEye(size_view, offset: eye_offset)
				.rotationEffect(.degrees(getEyeRotation(is_left: true)))
				makeEye(size_view, offset: eye_offset)
				.rotationEffect(.degrees(getEyeRotation(is_left: false)))
			}
			makeMouth(size_view)
		}
		.offset(y: size_view.height * 0.18)
	}

	private func makeEye(_ size_view: CGSize, offset offset_eye: CGSize) -> some View {
		Capsule()
			.fill(Color.black.opacity(0.82))
			.frame(
				width: size_view.width * 0.07,
				height: size_view.height * getEyeHeight()
			)
			.overlay(alignment: .topLeading) {
				Circle()
					.fill(Color.white.opacity(0.82))
					.frame(width: size_view.width * 0.018)
					.padding(size_view.width * 0.012)
			}
			.offset(offset_eye)
	}

	@ViewBuilder
	private func makeMouth(_ size_view: CGSize) -> some View {
		switch reaction {
		case .overheated:
			Capsule()
				.fill(Color.black.opacity(0.72))
				.frame(
					width: size_view.width * 0.105,
					height: size_view.height * 0.022
				)
		case .lowBattery:
			MouthCurve(curve_amount: -0.28)
				.stroke(Color.black.opacity(0.68), lineWidth: 1.8)
				.frame(
					width: size_view.width * 0.15,
					height: size_view.height * 0.055
				)
		case .recovery:
			Circle()
				.stroke(Color.black.opacity(0.68), lineWidth: 1.8)
				.frame(width: size_view.width * 0.055)
		default:
			MouthCurve(curve_amount: 0.34)
				.stroke(Color.black.opacity(0.68), lineWidth: 1.8)
				.frame(
					width: size_view.width * 0.16,
					height: size_view.height * 0.06
				)
		}
	}

	private func makeThermometer(_ size_view: CGSize) -> some View {
		HStack(spacing: 0) {
			Capsule()
				.fill(Color(nsColor: .controlBackgroundColor))
				.overlay {
					Capsule()
						.strokeBorder(Color.white.opacity(0.72), lineWidth: 1)
				}
				.overlay(alignment: .trailing) {
					Capsule()
						.fill(KagariTheme.coral)
						.frame(width: size_view.width * 0.16)
						.padding(size_view.width * 0.018)
				}
			Circle()
				.fill(KagariTheme.coral)
				.frame(width: size_view.width * 0.075)
		}
		.frame(
			width: size_view.width * 0.42,
			height: size_view.height * 0.075
		)
		.rotationEffect(.degrees(9))
		.offset(
			x: size_view.width * 0.16,
			y: size_view.height * 0.29
		)
		.shadow(color: .black.opacity(0.22), radius: 3, y: 2)
	}

	private func makeAirflow(_ size_view: CGSize) -> some View {
		VStack(spacing: size_view.height * 0.055) {
			Capsule()
				.frame(width: size_view.width * 0.24, height: 2)
			Capsule()
				.frame(width: size_view.width * 0.18, height: 2)
		}
		.foregroundStyle(Color.secondary.opacity(0.65))
		.offset(
			x: size_view.width * 0.47,
			y: -size_view.height * 0.12
		)
	}

	private func makeRecoveryPuff(_ size_view: CGSize) -> some View {
		HStack(spacing: -size_view.width * 0.02) {
			Circle().frame(width: size_view.width * 0.08)
			Circle().frame(width: size_view.width * 0.11)
			Circle().frame(width: size_view.width * 0.07)
		}
		.foregroundStyle(KagariTheme.amber.opacity(0.35))
		.offset(
			x: size_view.width * 0.30,
			y: size_view.height * 0.28
		)
	}

	private func getEyeOffset(in size_view: CGSize) -> CGSize {
		guard reactions_enabled,
			let point_hover,
			size_view.width > 0,
			size_view.height > 0 else {
			return .zero
		}
		let offset_x = (point_hover.x / size_view.width - 0.5) * 5
		let offset_y = (point_hover.y / size_view.height - 0.5) * 3
		return CGSize(width: offset_x, height: offset_y)
	}

	private func getRimColor() -> Color {
		switch reaction {
		case .overheated:
			KagariTheme.coral
		case .lowBattery:
			Color.secondary
		case .memoryPressure, .fanBoost:
			KagariTheme.amber
		default:
			KagariTheme.mint
		}
	}

	private func getCoreColor() -> Color {
		reaction == .overheated ? KagariTheme.coral : KagariTheme.amber
	}

	private func getEyeHeight() -> CGFloat {
		switch reaction {
		case .fanBoost:
			0.016
		case .lowBattery, .overheated:
			0.045
		default:
			0.075
		}
	}

	private func getEyeRotation(is_left: Bool) -> Double {
		switch reaction {
		case .fanBoost:
			is_left ? 15 : -15
		case .memoryPressure:
			is_left ? -8 : 8
		default:
			0
		}
	}

	private func getStatusRotation() -> Double {
		switch reaction {
		case .fanBoost:
			-8
		case .overheated:
			3
		default:
			0
		}
	}

	@MainActor
	private func triggerFlick() {
		guard reactions_enabled, !should_reduce_motion else {
			return
		}
		task_flick?.cancel()
		task_flick = Task { @MainActor in
			withAnimation(.spring(response: 0.16, dampingFraction: 0.8)) {
				rotation_flick = -7
			}
			try? await Task.sleep(for: .milliseconds(75))
			guard !Task.isCancelled else { return }
			withAnimation(.spring(response: 0.16, dampingFraction: 0.8)) {
				rotation_flick = 7
			}
			try? await Task.sleep(for: .milliseconds(85))
			guard !Task.isCancelled else { return }
			withAnimation(KagariTheme.spring) {
				rotation_flick = 0
			}
		}
	}
}

struct KagariSilhouette: InsettableShape {
	var inset_amount: CGFloat = 0

	func path(in rect: CGRect) -> Path {
		let rect_inset = rect.insetBy(dx: inset_amount, dy: inset_amount)
		let width = rect_inset.width
		let height = rect_inset.height
		let origin_x = rect_inset.minX
		let origin_y = rect_inset.minY
		var path_shape = Path()

		path_shape.move(
			to: CGPoint(x: origin_x + width * 0.47, y: origin_y + height * 0.03)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.58, y: origin_y + height * 0.20),
			control1: CGPoint(x: origin_x + width * 0.47, y: origin_y + height * 0.10),
			control2: CGPoint(x: origin_x + width * 0.52, y: origin_y + height * 0.18)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.69, y: origin_y + height * 0.11),
			control1: CGPoint(x: origin_x + width * 0.63, y: origin_y + height * 0.18),
			control2: CGPoint(x: origin_x + width * 0.66, y: origin_y + height * 0.13)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.88, y: origin_y + height * 0.58),
			control1: CGPoint(x: origin_x + width * 0.75, y: origin_y + height * 0.29),
			control2: CGPoint(x: origin_x + width * 0.88, y: origin_y + height * 0.42)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.50, y: origin_y + height * 0.96),
			control1: CGPoint(x: origin_x + width * 0.91, y: origin_y + height * 0.82),
			control2: CGPoint(x: origin_x + width * 0.74, y: origin_y + height * 0.96)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.12, y: origin_y + height * 0.58),
			control1: CGPoint(x: origin_x + width * 0.26, y: origin_y + height * 0.96),
			control2: CGPoint(x: origin_x + width * 0.09, y: origin_y + height * 0.82)
		)
		path_shape.addCurve(
			to: CGPoint(x: origin_x + width * 0.47, y: origin_y + height * 0.03),
			control1: CGPoint(x: origin_x + width * 0.14, y: origin_y + height * 0.34),
			control2: CGPoint(x: origin_x + width * 0.40, y: origin_y + height * 0.23)
		)
		path_shape.closeSubpath()
		return path_shape
	}

	func inset(by amount: CGFloat) -> KagariSilhouette {
		var shape_new = self
		shape_new.inset_amount += amount
		return shape_new
	}
}

private struct MouthCurve: Shape {
	let curve_amount: CGFloat

	func path(in rect: CGRect) -> Path {
		var path_mouth = Path()
		path_mouth.move(to: CGPoint(x: rect.minX, y: rect.midY))
		path_mouth.addQuadCurve(
			to: CGPoint(x: rect.maxX, y: rect.midY),
			control: CGPoint(
				x: rect.midX,
				y: rect.midY + rect.height * curve_amount
			)
		)
		return path_mouth
	}
}
