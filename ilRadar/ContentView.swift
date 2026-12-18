import SwiftUI
import UIKit

struct ContentView: View {
    @State private var passport: PassportStore
    @State private var engine: GameEngine
    @State private var showPassport = false
    @State private var hasOpenedWorld = false

    @State private var worldCountries = WorldGeoJSONLoader.loadCountries()
    @State private var worldFoundIDs: Set<String> = []
    @State private var worldWrongFlashID: String? = nil
    @State private var worldTargetCountry: WorldCountry? = nil

    init() {
        let store = PassportStore()
        _passport = State(initialValue: store)
        _engine = State(initialValue: GameEngine(passport: store))
    }

    private var isWorldMode: Bool {
        engine.mode.isWorldGlobeMode
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.03, green: 0.06, blue: 0.13),
                        Color(red: 0.06, green: 0.11, blue: 0.21)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 10) {
                    ZStack(alignment: .topLeading) {
                        if !isWorldMode {
                            TurkeyMapView(
                                provinces: TurkeyData.provinces,
                                foundIDs: engine.foundIDs,
                                wrongFlashID: engine.wrongFlashID,
                                highlightedID: engine.lastFoundID,
                                isTapMode: true
                            ) { province in
                                engine.handleMapTap(province)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }

                        if hasOpenedWorld {
                            WorldGlobeView(
                                countries: worldCountries,
                                foundIDs: worldFoundIDs,
                                wrongFlashID: worldWrongFlashID
                            ) { tappedCountry in
                                handleWorldCountryTap(tappedCountry)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .opacity(isWorldMode ? 1 : 0)
                            .allowsHitTesting(isWorldMode)
                            .accessibilityHidden(!isWorldMode)
                        }

                        floatingTargetCard
                            .padding(10)

                        if !isWorldMode && engine.mode == .blitz && engine.isWaitingToStart {
                            Color.black.opacity(0.42)
                                .clipShape(
                                    RoundedRectangle(
                                        cornerRadius: 20,
                                        style: .continuous
                                    )
                                )
                                .onTapGesture {
                                    engine.triggerBlitzStart()
                                }

                            VStack(spacing: 8) {
                                Image(systemName: "hand.tap.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.cyan)

                                Text("60 Saniye")
                                    .font(.headline.bold())
                                    .foregroundStyle(.white)

                                Text("Başlamak için haritaya dokun")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .padding(20)
                            .background(
                                .ultraThinMaterial,
                                in: RoundedRectangle(cornerRadius: 20)
                            )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .allowsHitTesting(false)
                        }

                        if let banner = engine.feedbackBanner {
                            VStack {
                                Spacer()

                                HStack {
                                    Spacer()

                                    Text(banner)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            .ultraThinMaterial,
                                            in: Capsule()
                                        )
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(
                                                    .white.opacity(0.2),
                                                    lineWidth: 1
                                                )
                                        )
                                        .foregroundStyle(.white)
                                }
                            }
                            .padding(12)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                        }
                    }

                    statsBar
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .navigationTitle("ilRadar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showPassport = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "globe.europe.africa.fill")

                            Text(
                                isWorldMode
                                    ? "\(passport.masteredWorldCount(in: worldCountries))/\(worldCountries.count)"
                                    : "\(passport.masteredIDs.count)/81"
                            )
                            .font(.caption.bold())
                        }
                        .foregroundStyle(.cyan)
                    }
                    .accessibilityLabel("Ustalık Pasaportu")
                }

                ToolbarItem(placement: .principal) {
                    modeSelectorMenu
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if isWorldMode {
                            worldFoundIDs.removeAll()
                            pickNextWorldTarget()
                        } else {
                            engine.startNewGame(mode: engine.mode)
                        }
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundStyle(.white)
                    }
                }
            }
            .sheet(isPresented: $showPassport) {
                PassportView(passport: passport, worldCountries: worldCountries)
            }
            .sheet(isPresented: $engine.isGameOver) {
                gameOverSheet
                    .presentationDetents([.medium])
            }
        }
        .preferredColorScheme(.dark)
    }

    private func pickNextWorldTarget() {
        let remaining = worldCountries.filter {
            !worldFoundIDs.contains($0.id)
        }

        worldTargetCountry = remaining.randomElement()
            ?? worldCountries.randomElement()
    }

    private func handleWorldCountryTap(_ tapped: WorldCountry) {
        guard let target = worldTargetCountry else { return }

        if tapped.id == target.id {
            worldFoundIDs.insert(tapped.id)
            passport.markWorldMastered(tapped.id)
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
            pickNextWorldTarget()
        } else {
            worldWrongFlashID = tapped.id
            UINotificationFeedbackGenerator()
                .notificationOccurred(.error)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if worldWrongFlashID == tapped.id {
                    worldWrongFlashID = nil
                }
            }
        }
    }

    private var modeSelectorMenu: some View {
        Menu {
            ForEach(GameModeGroup.allCases) { group in
                if group == .challenge {
                    Menu {
                        ForEach(group.modes) { mode in
                            modeMenuButton(mode)
                        }
                    } label: {
                        Label(
                            engine.mode.group == group ? "✓ \(group.rawValue)" : group.rawValue,
                            systemImage: group.icon
                        )
                    }
                } else if let mode = group.modes.first {
                    modeMenuButton(mode)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: engine.mode.group.icon)
                    .font(.caption.bold())
                    .foregroundStyle(.cyan)

                Text(engine.mode.group.rawValue)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(.white.opacity(0.10), in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(.cyan.opacity(0.35), lineWidth: 1)
            )
        }
    }

    private func modeMenuButton(_ mode: GameMode) -> some View {
        Button {
            guard mode != engine.mode else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            engine.startNewGame(mode: mode)

            if mode.isWorldGlobeMode {
                hasOpenedWorld = true
                pickNextWorldTarget()
            }
        } label: {
            Text(engine.mode == mode ? "✓ \(mode.rawValue)" : mode.rawValue)
            Text(modeDescription(for: mode))
            Image(systemName: mode.icon)
        }
    }

    private func modeDescription(for mode: GameMode) -> String {
        switch mode {
        case .classic:
            return "81 ili plaka kodu ve adıyla keşfet"
        case .detective:
            return "Coğrafi, tarihi ve kültürel ipuçlarından ili bul"
        case .blitz:
            return "60 saniye içinde en yüksek skoru yap"
        case .survival:
            return "Sadece 3 hata hakkıyla ilerle"
        default:
            return "Dünya haritasında ülkeyi bul"
        }
    }

    private var floatingTargetCard: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(isWorldMode ? "HEDEF ÜLKE" : engine.promptBadge)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.cyan)

                Text(
                    isWorldMode
                        ? (worldTargetCountry?.name ?? "Ülke Seç")
                        : engine.promptTitle
                )
                .font(
                    engine.mode == .detective
                        ? .caption.bold()
                        : .headline.bold()
                )
                .foregroundStyle(.white)
                .lineLimit(2)
            }

            if !engine.isGameOver
                && !(engine.mode == .blitz && engine.isWaitingToStart) {
                Button {
                    if isWorldMode {
                        pickNextWorldTarget()
                    } else {
                        engine.skipCurrent()
                    }
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.caption.bold())
                        .padding(7)
                        .background(.white.opacity(0.15), in: Circle())
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.cyan.opacity(0.45), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
        .frame(maxWidth: 260, alignment: .leading)
    }

    private var statsBar: some View {
        HStack(spacing: 10) {
            statPill(
                title: "BULUNAN",
                value: isWorldMode
                    ? "\(worldFoundIDs.count)/\(worldCountries.count)"
                    : "\(engine.foundIDs.count)/81",
                color: .mint
            )

            statPill(
                title: "SKOR",
                value: "\(engine.score)",
                color: .cyan
            )

            if engine.mode == .blitz {
                statPill(
                    title: "SÜRE",
                    value: "\(engine.timeRemaining)s",
                    color: engine.timeRemaining <= 10 ? .red : .orange
                )
            } else if engine.mode == .survival {
                statPill(
                    title: "CAN",
                    value: String(
                        repeating: "❤️",
                        count: max(0, engine.lives)
                    ),
                    color: .pink
                )
            } else {
                statPill(
                    title: "SERİ",
                    value: "x\(engine.combo)",
                    color: .yellow
                )
            }
        }
    }

    private func statPill(
        title: String,
        value: String,
        color: Color
    ) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.55))

            Text(value)
                .font(
                    .system(
                        size: 14,
                        weight: .bold,
                        design: .rounded
                    )
                )
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            .white.opacity(0.06),
            in: RoundedRectangle(
                cornerRadius: 12,
                style: .continuous
            )
        )
    }

    private var gameOverSheet: some View {
        let shareText = """
        🧭 ilRadar (\(engine.mode.rawValue))
        Skor: \(engine.score) • Bulunan: \(engine.foundIDs.count)/81
        """

        return VStack(spacing: 18) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 46))
                .foregroundStyle(.yellow)

            Text("Tur Tamamlandı!")
                .font(.title2.bold())

            Text(
                "Skor: \(engine.score) • Bulunan İl: \(engine.foundIDs.count)/81"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                ShareLink(item: shareText) {
                    Label(
                        "Skoru Paylaş",
                        systemImage: "square.and.arrow.up"
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        .white.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }

                Button {
                    engine.startNewGame(mode: engine.mode)
                } label: {
                    Text("Tekrar Oyna")
                        .bold()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            .cyan,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                        .foregroundStyle(.black)
                }
            }
            .padding(.horizontal)
        }
        .padding()
    }
}

struct PassportView: View {
    let passport: PassportStore
    let worldCountries: [WorldCountry]
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirmation = false

    private struct RegionProgress: Identifiable {
        let name: String
        let countries: [WorldCountry]
        var id: String { name }
    }

    private var worldRegions: [RegionProgress] {
        let order = ["Avrupa", "Asya", "Afrika", "Kuzey Amerika", "Güney Amerika", "Okyanusya", "Antarktika", "Diğer Bölgeler"]
        let grouped = Dictionary(grouping: worldCountries) { country in
            switch country.region {
            case "Europe", "Avrupa": return "Avrupa"
            case "Asia", "Asya", "Avrasya": return "Asya"
            case "Africa", "Afrika": return "Afrika"
            case "North America", "Kuzey Amerika": return "Kuzey Amerika"
            case "South America", "Güney Amerika": return "Güney Amerika"
            case "Oceania", "Okyanusya": return "Okyanusya"
            case "Antarctica", "Antarktika": return "Antarktika"
            default: return "Diğer Bölgeler"
            }
        }
        return order.compactMap { name in
            guard let countries = grouped[name], !countries.isEmpty else { return nil }
            return RegionProgress(name: name, countries: countries)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Genel İlerleme") {
                    HStack {
                        Text("Uzmanlaşılan İl")
                        Spacer()
                        Text("\(passport.masteredIDs.count) / 81")
                            .bold()
                            .foregroundStyle(.cyan)
                    }

                    HStack {
                        Text("Uzmanlaşılan Ülke/Bölge")
                        Spacer()
                        Text("\(passport.masteredWorldCount(in: worldCountries)) / \(worldCountries.count)")
                            .bold()
                            .foregroundStyle(.mint)
                    }

                    HStack {
                        Text("En İyi 60 Saniye Skoru")
                        Spacer()
                        Text("\(passport.bestBlitzScore)")
                            .bold()
                    }

                    HStack {
                        Text("En Uzun 3 Can Serisi")
                        Spacer()
                        Text("\(passport.bestSurvivalStreak) il")
                            .bold()
                    }
                }

                Section("Türkiye · Bölge Bazlı Ustalık") {
                    ForEach(TurkeyRegion.allCases) { region in
                        let regionProvinces = TurkeyData.provinces.filter {
                            $0.region == region
                        }

                        let masteredCount = regionProvinces.filter {
                            passport.masteredIDs.contains($0.id)
                        }.count

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Circle()
                                    .fill(region.color)
                                    .frame(width: 10, height: 10)

                                Text(region.rawValue)
                                    .font(.subheadline.bold())

                                Spacer()

                                Text(
                                    "\(masteredCount)/\(regionProvinces.count)"
                                )
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            }

                            ProgressView(
                                value: Double(masteredCount),
                                total: Double(regionProvinces.count)
                            )
                            .tint(region.color)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Dünya · Kıta Bazlı Ustalık") {
                    ForEach(worldRegions) { region in
                        let mastered = passport.masteredWorldCount(in: region.countries)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(region.name)
                                    .font(.subheadline.bold())
                                Spacer()
                                Text("\(mastered)/\(region.countries.count)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                            }
                            ProgressView(value: Double(mastered), total: Double(region.countries.count))
                                .tint(.mint)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    Button("İlerlemeyi Sıfırla", role: .destructive) {
                        showResetConfirmation = true
                    }
                }
            }
            .navigationTitle("Ustalık Pasaportu")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Tüm ilerleme sıfırlansın mı?", isPresented: $showResetConfirmation, titleVisibility: .visible) {
                Button("İlerlemeyi Sıfırla", role: .destructive) {
                    passport.resetProgress()
                }
                Button("İptal", role: .cancel) {}
            } message: {
                Text("Türkiye ve Dünya ustalığı ile kişisel rekorların silinecek.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
