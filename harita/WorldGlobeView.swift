import SwiftUI

struct GlobeViewState: Equatable {
    var yaw: Double = -35.0
    var pitch: Double = 39.0
    var roll: Double = 0.0
    var scale: CGFloat = 1.0

    static let minScale: CGFloat = 0.7
    static let maxScale: CGFloat = 4.0

    mutating func resetRollOnly() {
        roll = 0.0
    }

    mutating func focusTurkeyInitial() {
        yaw = -35.0
        pitch = 39.0
        roll = 0.0
        scale = 1.0
    }
}

struct WorldGlobeView: View {
    let countries: [WorldCountry]
    let foundIDs: Set<String>
    let targetID: String?
    let wrongFlashID: String?
    var onSelectCountry: ((WorldCountry) -> Void)? = nil

    @State private var viewState = GlobeViewState()
    @State private var hasInitializedTurkey = false

    @State private var dragStartState: GlobeViewState?
    @State private var pinchStartScale: CGFloat?
    @State private var isPinching: Bool = false
    @State private var didDrag: Bool = false

    private let dragSensitivity: Double = 0.25

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack(alignment: .bottomTrailing) {
                Canvas { context, canvasSize in
                    let radius = min(canvasSize.width, canvasSize.height) * 0.42
                    let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)

                    // Küre arka planı
                    let globeRect = CGRect(
                        x: center.x - radius,
                        y: center.y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )
                    context.fill(
                        Path(ellipseIn: globeRect),
                        with: .color(Color(red: 0.07, green: 0.16, blue: 0.30))
                    )
                    context.stroke(
                        Path(ellipseIn: globeRect),
                        with: .color(.cyan.opacity(0.45)),
                        lineWidth: 1.5
                    )

                    // Ülkeleri çiz
                    for country in countries {
                        let fillColor = countryFillColor(for: country.id)

                        for ring in country.rings {
                            var path = Path()
                            var started = false

                            for pt in ring {
                                if let projected = project(
                                    lat: pt.lat,
                                    lon: pt.lon,
                                    center: center,
                                    radius: radius,
                                    yawDegrees: viewState.yaw,
                                    pitchDegrees: viewState.pitch
                                ) {
                                    if !started {
                                        path.move(to: projected)
                                        started = true
                                    } else {
                                        path.addLine(to: projected)
                                    }
                                } else {
                                    started = false
                                }
                            }

                            if started {
                                path.closeSubpath()
                                context.fill(path, with: .color(fillColor))
                                context.stroke(
                                    path,
                                    with: .color(.white.opacity(0.35)),
                                    lineWidth: 0.7
                                )
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .scaleEffect(viewState.scale)
                .rotationEffect(.degrees(viewState.roll))
                .simultaneousGesture(pinchGesture)
                .simultaneousGesture(dragGesture)
                .onTapGesture(count: 1) { location in
                    guard !isPinching, !didDrag else { return }
                    selectCountry(at: location, in: size)
                }

                // Sağ alt düğme: mevcut konum ve yakınlığı koruyup yalnızca ekran eğikliğini düzeltir
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewState.resetRollOnly()
                    }
                } label: {
                    Image(systemName: "location.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(
                            Circle()
                                .strokeBorder(.cyan.opacity(0.35), lineWidth: 1)
                        )
                }
                .padding(14)
            }
            .onAppear {
                if !hasInitializedTurkey {
                    viewState.focusTurkeyInitial()
                    hasInitializedTurkey = true
                }
            }
        }
    }

    private func countryFillColor(for id: String) -> Color {
        if wrongFlashID == id {
            return .red.opacity(0.75)
        }
        if foundIDs.contains(id) {
            return .mint.opacity(0.70)
        }
        if targetID == id {
            return .yellow.opacity(0.45)
        }
        return Color(red: 0.24, green: 0.56, blue: 0.42).opacity(0.85)
    }

    private func project(
        lat: Double,
        lon: Double,
        center: CGPoint,
        radius: CGFloat,
        yawDegrees: Double,
        pitchDegrees: Double
    ) -> CGPoint? {
        let latRad = lat * .pi / 180.0
        let lonRad = (lon + yawDegrees) * .pi / 180.0
        let pitchRad = pitchDegrees * .pi / 180.0

        let x0 = cos(latRad) * sin(lonRad)
        let y0 = sin(latRad)
        let z0 = cos(latRad) * cos(lonRad)

        let y1 = y0 * cos(pitchRad) - z0 * sin(pitchRad)
        let z1 = y0 * sin(pitchRad) + z0 * cos(pitchRad)

        guard z1 >= 0 else { return nil }

        let px = center.x + CGFloat(x0) * radius
        let py = center.y - CGFloat(y1) * radius
        return CGPoint(x: px, y: py)
    }

    private func selectCountry(at tapPoint: CGPoint, in size: CGSize) {
        let radius = min(size.width, size.height) * 0.42
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)

        let dx = (tapPoint.x - center.x) / viewState.scale
        let dy = (tapPoint.y - center.y) / viewState.scale
        let rollRad = -viewState.roll * .pi / 180.0
        let unrotatedX = center.x + dx * cos(rollRad) - dy * sin(rollRad)
        let unrotatedY = center.y + dx * sin(rollRad) + dy * cos(rollRad)
        let normalizedTap = CGPoint(x: unrotatedX, y: unrotatedY)

        var closestCountry: WorldCountry?
        var closestDistance: CGFloat = .greatestFiniteMagnitude

        for country in countries {
            if let projectedCenter = project(
                lat: country.centerLat,
                lon: country.centerLon,
                center: center,
                radius: radius,
                yawDegrees: viewState.yaw,
                pitchDegrees: viewState.pitch
            ) {
                let dist = hypot(projectedCenter.x - normalizedTap.x, projectedCenter.y - normalizedTap.y)
                if dist < closestDistance {
                    closestDistance = dist
                    closestCountry = country
                }
            }
        }

        if let match = closestCountry, closestDistance <= radius * 0.18 {
            onSelectCountry?(match)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                guard !isPinching else { return }

                if dragStartState == nil {
                    dragStartState = viewState
                }

                let movedDistance = hypot(value.translation.width, value.translation.height)
                if movedDistance > 6 {
                    didDrag = true
                }

                guard let start = dragStartState else { return }

                let nextYaw = start.yaw + Double(value.translation.width) * dragSensitivity
                let nextPitch = min(
                    max(start.pitch + Double(value.translation.height) * dragSensitivity, -85.0),
                    85.0
                )

                viewState.yaw = nextYaw
                viewState.pitch = nextPitch
            }
            .onEnded { _ in
                dragStartState = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    didDrag = false
                }
            }
    }

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                isPinching = true
                dragStartState = nil

                if pinchStartScale == nil {
                    pinchStartScale = viewState.scale
                }

                let base = pinchStartScale ?? viewState.scale
                let updated = base * value
                viewState.scale = min(
                    max(updated, GlobeViewState.minScale),
                    GlobeViewState.maxScale
                )
            }
            .onEnded { value in
                let base = pinchStartScale ?? viewState.scale
                let finalScale = min(
                    max(base * value, GlobeViewState.minScale),
                    GlobeViewState.maxScale
                )
                viewState.scale = finalScale
                pinchStartScale = nil

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    isPinching = false
                }
            }
    }
}
