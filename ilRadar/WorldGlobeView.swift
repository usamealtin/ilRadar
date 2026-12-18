import SwiftUI

struct GlobeViewState: Equatable {
    var yaw: Double = -35.0
    var pitch: Double = 39.0
    var roll: Double = 0.0
    var scale: CGFloat = 1.0

    static let minScale: CGFloat = 0.7
    static let maxScale: CGFloat = 8.0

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
                    let projection = GlobeProjection(size: canvasSize, viewState: viewState)
                    let globePath = Path(ellipseIn: projection.bounds)
                    context.fill(globePath, with: .color(Color(red: 0.07, green: 0.16, blue: 0.30)))

                    var mapContext = context
                    mapContext.clip(to: globePath)
                    for country in countries {
                        var countryPath = Path()
                        for ring in country.sphereRings {
                            projection.addVisibleRing(ring, to: &countryPath)
                        }
                        mapContext.fill(countryPath, with: .color(countryFillColor(for: country.id)), style: FillStyle(eoFill: true))
                        mapContext.stroke(countryPath, with: .color(.white.opacity(0.35)), lineWidth: 0.7)
                    }
                    context.stroke(globePath, with: .color(.cyan.opacity(0.45)), lineWidth: 1.5)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .contentShape(Rectangle())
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
        return Color(red: 0.24, green: 0.56, blue: 0.42).opacity(0.85)
    }

    private func selectCountry(at tapPoint: CGPoint, in size: CGSize) {
        let projection = GlobeProjection(size: size, viewState: viewState)
        guard let location = projection.location(at: tapPoint) else { return }
        if let country = countries.first(where: {
            $0.contains(latitude: location.latitude, longitude: location.longitude)
        }) {
            onSelectCountry?(country)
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

                let sensitivity = dragSensitivity / Double(start.scale)
                let nextYaw = start.yaw + Double(value.translation.width) * sensitivity
                let nextPitch = min(
                    max(start.pitch + Double(value.translation.height) * sensitivity, -85.0),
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

// Orthographic projection. The radius includes the zoom level, so Canvas draws
// new vectors at the final size instead of magnifying a rendered image.
struct GlobeProjection {
    let center: CGPoint
    let radius: CGFloat
    private let yaw: Double
    private let cosYaw: Double
    private let sinYaw: Double
    private let cosPitch: Double
    private let sinPitch: Double
    private let cosRoll: Double
    private let sinRoll: Double

    init(size: CGSize, viewState: GlobeViewState) {
        center = CGPoint(x: size.width / 2, y: size.height / 2)
        radius = min(size.width, size.height) * 0.42 * viewState.scale
        yaw = viewState.yaw * .pi / 180
        let pitch = viewState.pitch * .pi / 180
        let roll = viewState.roll * .pi / 180
        cosYaw = cos(yaw)
        sinYaw = sin(yaw)
        cosPitch = cos(pitch)
        sinPitch = sin(pitch)
        cosRoll = cos(roll)
        sinRoll = sin(roll)
    }

    var bounds: CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
    }

    func cameraPoint(_ point: SIMD3<Double>) -> SIMD3<Double> {
        let x = point.x * cosYaw + point.z * sinYaw
        let z = point.z * cosYaw - point.x * sinYaw
        return SIMD3(x, point.y * cosPitch - z * sinPitch, point.y * sinPitch + z * cosPitch)
    }

    func screenPoint(_ point: SIMD3<Double>) -> CGPoint {
        let x = point.x
        let y = -point.y
        return CGPoint(
            x: center.x + CGFloat(x * cosRoll - y * sinRoll) * radius,
            y: center.y + CGFloat(x * sinRoll + y * cosRoll) * radius
        )
    }

    // Inverse projection maps the tap from the visible hemisphere to latitude/longitude.
    func location(at point: CGPoint) -> (latitude: Double, longitude: Double)? {
        guard radius > 0 else { return nil }
        let screenX = Double((point.x - center.x) / radius)
        let screenY = Double((point.y - center.y) / radius)
        let x = screenX * cosRoll + screenY * sinRoll
        let y = screenX * sinRoll - screenY * cosRoll
        let distanceSquared = x * x + y * y
        guard distanceSquared <= 1 else { return nil }
        let z = sqrt(max(0, 1 - distanceSquared))
        let worldY = y * cosPitch + z * sinPitch
        let worldZ = -y * sinPitch + z * cosPitch
        let latitude = asin(min(1, max(-1, worldY))) * 180 / .pi
        var longitude = (atan2(x, worldZ) - yaw) * 180 / .pi
        longitude = (longitude + 180).truncatingRemainder(dividingBy: 360)
        if longitude < 0 { longitude += 360 }
        return (latitude, longitude - 180)
    }

    // Clip rings at the visible hemisphere. Preserve visible runs and join
    // their endpoints along the globe's horizon instead of dropping the ring.
    func addVisibleRing(_ ring: [SIMD3<Double>], to path: inout Path) {
        guard ring.count >= 3 else { return }
        let vertices = ring.map(cameraPoint)
        guard let startIndex = vertices.firstIndex(where: { $0.z >= 0 }) else { return }

        let first = vertices[startIndex]
        path.move(to: screenPoint(first))
        var previous = first
        var lastExit: SIMD3<Double>?
        for step in 1...vertices.count {
            let current = vertices[(startIndex + step) % vertices.count]
            if previous.z >= 0 && current.z >= 0 {
                path.addLine(to: screenPoint(current))
            } else if previous.z >= 0 {
                let exit = horizonIntersection(previous, current)
                path.addLine(to: screenPoint(exit))
                lastExit = exit
            } else if current.z >= 0 {
                let entry = horizonIntersection(previous, current)
                if let exit = lastExit {
                    addHorizonArc(from: exit, to: entry, path: &path)
                }
                path.addLine(to: screenPoint(current))
                lastExit = nil
            }
            previous = current
        }
        path.closeSubpath()
    }

    private func horizonIntersection(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        let t = a.z / (a.z - b.z)
        let crossing = a + (b - a) * t
        let length = hypot(crossing.x, crossing.y)
        guard length > 0 else { return SIMD3(1, 0, 0) }
        return SIMD3(crossing.x / length, crossing.y / length, 0)
    }

    private func addHorizonArc(from a: SIMD3<Double>, to b: SIMD3<Double>, path: inout Path) {
        let start = atan2(a.y, a.x)
        var delta = atan2(b.y, b.x) - start
        if delta > .pi { delta -= 2 * .pi }
        if delta < -.pi { delta += 2 * .pi }
        let segments = max(1, Int(ceil(abs(delta) * 90 / .pi)))
        for index in 1...segments {
            let angle = start + delta * Double(index) / Double(segments)
            path.addLine(to: screenPoint(SIMD3(cos(angle), sin(angle), 0)))
        }
    }
}
