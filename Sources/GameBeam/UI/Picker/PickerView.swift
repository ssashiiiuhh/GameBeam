import SwiftUI

public struct PickerView: View {
    @ObservedObject var sportsService = SportsService.shared
    @ObservedObject var memoryStore = MemoryStore.shared
    @ObservedObject var autoPin = AutoPinManager.shared

    @State private var searchText: String = ""
    @State private var showingSettings: Bool = false
    @State private var showingDetail: Bool = false
    @State private var detailMatch: Match? = nil

    public var onClose: () -> Void

    public init(onClose: @escaping () -> Void = {}) {
        self.onClose = onClose
    }

    private var displayedMatches: [Match] {
        sportsService.filterMatches(
            sportFilter: memoryStore.memory.selectedSport,
            dateTab: memoryStore.memory.selectedDateTab,
            searchQuery: searchText,
            memoryStore: memoryStore
        )
    }

    private var liveMatchesCount: Int {
        sportsService.allMatches.filter { $0.isLive }.count
    }

    private func relativeTimeString(from date: Date) -> String {
        let diff = max(0, Int(Date().timeIntervalSince(date)))
        if diff < 15 {
            return "Updated just now"
        } else if diff < 60 {
            return "Updated \(diff)s ago"
        } else if diff < 3600 {
            return "Updated \(diff / 60)m ago"
        } else {
            return "Updated \(diff / 3600)h ago"
        }
    }

    private var spotlightMatch: Match? {
        // Priority 1: Currently pinned match
        if let pinnedId = memoryStore.memory.pinnedMatchId,
           let m = sportsService.allMatches.first(where: { $0.id == pinnedId }) {
            return m
        }
        // Priority 2: Any live match for a favourite team
        if let liveFav = sportsService.allMatches.first(where: { $0.isLive && memoryStore.isMatchFavoured(match: $0) }) {
            return liveFav
        }
        // Priority 3: Any live match
        if let live = sportsService.allMatches.first(where: { $0.isLive }) {
            return live
        }
        return displayedMatches.first
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            headerBar
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

            // Search Bar Capsule
            searchBarCapsule
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            // Sport Filter Pills
            sportFilterPills
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            // Date Tabs
            dateTabsRow
                .padding(.horizontal, 16)
                .padding(.bottom, liveMatchesCount > 0 && memoryStore.memory.selectedDateTab != "today" ? 6 : 12)

            // Prominent banner if games are live but user is on another tab
            if liveMatchesCount > 0 && memoryStore.memory.selectedDateTab != "today" {
                liveBanner
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
            }

            Divider()
                .background(Color.white.opacity(0.08))

            // Scrollable Match List
            ScrollView {
                VStack(spacing: 12) {
                    // Spotlight Hero Card (if live/featured)
                    if let hero = spotlightMatch {
                        spotlightHeroSection(match: hero)
                    }

                    // Match Feed Header
                    HStack {
                        Text("SCHEDULE & SCORES")
                            .font(.scaled(10, weight: .bold, design: .rounded, relativeTo: .caption))
                            .foregroundColor(.white.opacity(0.5))

                        Spacer()

                        Text("\(displayedMatches.count) matches")
                            .font(.scaled(10, weight: .medium, design: .monospaced, relativeTo: .caption))
                            .foregroundColor(.cyan.opacity(0.8))
                    }
                    .padding(.top, 6)

                    // Match Cards
                    if displayedMatches.isEmpty {
                        emptyMatchesView
                    } else {
                        LazyVStack(spacing: 8) {
                            ForEach(displayedMatches) { match in
                                MatchCardView(match: match) {
                                    togglePin(match: match)
                                } onOpenDetail: {
                                    detailMatch = match
                                    Haptics.tap()
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                        showingDetail = true
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .frame(width: 440, height: 640)
        .liquidGlassCapsule(cornerRadius: 22, theme: memoryStore.memory.theme)
        .padding(18)
        .overlay {
            // Half sheets slide up from the bottom edge, clipped to the glass silhouette
            ZStack(alignment: .bottom) {
                HalfSheet(isPresented: $showingSettings, title: "Preferences & Teams", icon: "gearshape", panelHeight: 470) {
                    SettingsSheetView(onDone: { dismissHalfSheet($showingSettings) })
                }

                HalfSheet(isPresented: $showingDetail, title: "Match Details", icon: "list.bullet", panelHeight: 380) {
                    if let match = detailMatch {
                        MatchDetailSheetView(match: match) {
                            togglePin(match: match)
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .onChange(of: sportsService.isLoading) {
            // Refresh finished — acknowledge with a haptic
            if !sportsService.isLoading {
                Haptics.tap()
            }
        }
    }

    private func dismissHalfSheet(_ binding: Binding<Bool>) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.88)) {
            binding.wrappedValue = false
        }
    }

    private func presentHalfSheet(_ binding: Binding<Bool>) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            binding.wrappedValue = true
        }
    }

    // MARK: - Header
    private var headerBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "bolt.fill")
                .foregroundColor(.cyan)
                .font(.scaled(14, relativeTo: .headline))

            Text("GameBeam")
                .font(.scaled(15, weight: .heavy, design: .rounded, relativeTo: .title3))
                .foregroundColor(.white)

            if sportsService.isLoading {
                ProgressView()
                    .scaleEffect(0.6)
                    .frame(width: 14, height: 14)
            }

            Spacer()

            if let last = sportsService.lastFetchDate {
                Text(relativeTimeString(from: last))
                    .font(.scaled(10, weight: .medium, design: .rounded, relativeTo: .caption))
                    .foregroundColor(.white.opacity(0.40))
                    .padding(.trailing, 2)
            }

            headerIconButton(systemName: "arrow.clockwise", help: "Refresh Scores Now") {
                sportsService.fetchAllSports(force: true)
            }
            .rotationEffect(.degrees(sportsService.isLoading ? 360 : 0))
            .animation(sportsService.isLoading ? Animation.linear(duration: 0.85).repeatForever(autoreverses: false) : .default, value: sportsService.isLoading)

            headerIconButton(systemName: "gearshape", help: "Preferences & Teams") {
                Haptics.selection()
                presentHalfSheet($showingSettings)
            }

            headerIconButton(systemName: "xmark", help: "Close") {
                Haptics.tap()
                onClose()
            }
        }
    }

    private func headerIconButton(systemName: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.scaled(11, weight: .bold))
                .foregroundColor(.white.opacity(0.85))
                .frame(width: 24, height: 24)
                .background(Color.white.opacity(0.1))
                .clipShape(Circle())
                // 44pt minimum tap target (visual circle stays 24pt)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - Search
    private var searchBarCapsule: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.white.opacity(0.5))
                .font(.scaled(12, relativeTo: .footnote))

            TextField("Search teams, leagues, matchups...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.scaled(12, relativeTo: .footnote))
                .foregroundColor(.white)

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.white.opacity(0.5))
                        .font(.scaled(11, relativeTo: .caption))
                        // 44pt minimum tap target
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        // Layered material surface instead of a flat fill
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    // MARK: - Sport Pills
    private var sportFilterPills: some View {
        HStack(spacing: 8) {
            sportPill(id: "favs", label: "My Teams", systemImage: "star.fill")
            sportPill(id: "all", label: "All")
            sportPill(id: "mlb", label: "MLB")
            sportPill(id: "nfl", label: "NFL")
            sportPill(id: "nba", label: "NBA")
        }
    }

    private func sportPill(id: String, label: String, systemImage: String? = nil) -> some View {
        let isSelected = memoryStore.memory.selectedSport == id
        return Button(action: {
            Haptics.selection()
            memoryStore.setSelectedSport(id)
        }) {
            HStack(spacing: 4) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.scaled(9, weight: .bold))
                }
                Text(label)
                    .font(.scaled(11, weight: isSelected ? .bold : .medium, relativeTo: .footnote))
            }
            .foregroundColor(isSelected ? .black : .white.opacity(0.85))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(isSelected ? Color.cyan : Color.white.opacity(0.07))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isSelected ? Color.cyan : Color.white.opacity(0.12), lineWidth: 1)
            )
            // 44pt minimum tap target (visual pill stays compact)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Date Tabs
    private var dateTabsRow: some View {
        HStack(spacing: 6) {
            dateTabButton(id: "yesterday", label: "Yesterday")
            dateTabButton(id: "today", label: "Today")
            dateTabButton(id: "tomorrow", label: "Tomorrow")
            dateTabButton(id: "upcoming", label: "Upcoming")
        }
    }

    private func dateTabButton(id: String, label: String) -> some View {
        let isSelected = memoryStore.memory.selectedDateTab == id
        let isTodayWithLive = (id == "today" && liveMatchesCount > 0)

        return Button(action: {
            Haptics.selection()
            memoryStore.setSelectedDateTab(id)
        }) {
            HStack(spacing: 4) {
                if isTodayWithLive {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 5, height: 5)
                }
                Text(isTodayWithLive ? "\(label) (\(liveMatchesCount))" : label)
                    .font(.scaled(10, weight: isSelected ? .bold : .medium, relativeTo: .caption))
            }
            .foregroundColor(isSelected ? (isTodayWithLive ? .white : .cyan) : (isTodayWithLive ? .white : .white.opacity(0.6)))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(isSelected ? (isTodayWithLive ? Color.red.opacity(0.4) : Color.cyan.opacity(0.12)) : (isTodayWithLive ? Color.red.opacity(0.12) : Color.clear))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected ? (isTodayWithLive ? Color.red.opacity(0.6) : Color.cyan.opacity(0.3)) : Color.clear, lineWidth: 1)
            )
            // 44pt minimum tap target
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var liveBanner: some View {
        Button(action: {
            Haptics.selection()
            memoryStore.setSelectedDateTab("today")
        }) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.red)
                    .frame(width: 6, height: 6)
                Text("\(liveMatchesCount) match\(liveMatchesCount > 1 ? "es are" : " is") LIVE right now in Today")
                    .font(.scaled(10.5, weight: .bold, relativeTo: .caption))
                    .foregroundColor(.white)
                Spacer()
                HStack(spacing: 3) {
                    Text("Switch to Today")
                        .font(.scaled(10.5, weight: .bold, relativeTo: .caption))
                        .foregroundColor(.cyan)
                    Image(systemName: "arrow.right")
                        .font(.scaled(9, weight: .bold))
                        .foregroundColor(.cyan)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(Color.red.opacity(0.18))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.red.opacity(0.40), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Spotlight Hero
    private func spotlightHeroSection(match: Match) -> some View {
        let isPinned = memoryStore.memory.pinnedMatchId == match.id

        return VStack(spacing: 10) {
            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(match.isLive ? Color.red : Color.cyan)
                        .frame(width: 6, height: 6)
                    Text(match.isLive ? "LIVE SPOTLIGHT" : "FEATURED MATCH")
                        .font(.scaled(9, weight: .heavy, design: .rounded, relativeTo: .caption2))
                        .foregroundColor(match.isLive ? .red : .cyan)
                }

                Spacer()

                Text(match.competitionName)
                    .font(.scaled(10, weight: .bold, relativeTo: .caption))
                    .foregroundColor(.white.opacity(0.6))
            }

            HStack(spacing: 16) {
                // Away
                VStack(spacing: 4) {
                    TeamLogoView(url: match.awayTeam.logoUrl, size: 32)
                    Text(match.awayTeam.shortName)
                        .font(.scaled(12, weight: .bold, relativeTo: .subheadline))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    heroScore(value: match.awayTeam.score ?? 0)
                }
                .frame(maxWidth: .infinity)

                // Center Status
                VStack(spacing: 4) {
                    Text(match.statusDisplay)
                        .font(.scaled(11, weight: .bold, design: .monospaced, relativeTo: .footnote))
                        .foregroundColor(match.isLive ? .red : .white.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                    Button(action: {
                        togglePin(match: match)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: isPinned ? "pin.slash.fill" : "pin.fill")
                                .font(.scaled(9, relativeTo: .caption2))
                            Text(isPinned ? "HUD Pinned" : "Pin to HUD")
                                .font(.scaled(10, weight: .bold, relativeTo: .caption))
                        }
                        .foregroundColor(isPinned ? .black : .white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(isPinned ? Color.cyan : Color.white.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        // 44pt minimum tap target
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                // Home
                VStack(spacing: 4) {
                    TeamLogoView(url: match.homeTeam.logoUrl, size: 32)
                    Text(match.homeTeam.shortName)
                        .font(.scaled(12, weight: .bold, relativeTo: .subheadline))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    heroScore(value: match.homeTeam.score ?? 0)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(14)
        // Layered material surface with spotlight tint
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color.cyan.opacity(0.08))
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.cyan.opacity(0.3), lineWidth: 1)
        )
    }

    /// Hero score numerals with an odometer-style rolling transition.
    @ViewBuilder
    private func heroScore(value: Int) -> some View {
        Text("\(value)")
            .font(.scaled(24, weight: .heavy, design: .rounded, relativeTo: .title))
            .foregroundColor(.white)
            .contentTransition(.numericText())
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: value)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }

    @ViewBuilder
    private var emptyMatchesView: some View {
        VStack(spacing: 8) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.scaled(28, relativeTo: .title))
                .foregroundColor(.white.opacity(0.3))
            Text("No Matches Found")
                .font(.scaled(13, weight: .bold, relativeTo: .subheadline))
                .foregroundColor(.white.opacity(0.8))
            Text("Try switching the sport filter or selecting 'Upcoming'")
                .font(.scaled(11, relativeTo: .footnote))
                .foregroundColor(.white.opacity(0.5))
        }
        .padding(.vertical, 40)
    }

    private func togglePin(match: Match) {
        if memoryStore.memory.pinnedMatchId == match.id {
            AutoPinManager.shared.userDidUnpinMatch(id: match.id)
        } else {
            AutoPinManager.shared.userDidPinMatch(match)
            FloatingHUDWindowController.shared.showHUD()
        }
        Haptics.confirm()
    }
}