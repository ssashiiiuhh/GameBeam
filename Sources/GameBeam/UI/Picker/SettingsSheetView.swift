import SwiftUI

public struct SettingsSheetView: View {
    @ObservedObject var memoryStore = MemoryStore.shared
    @Environment(\.dismiss) var dismiss

    public var onDone: (() -> Void)?

    @State private var teamSearchText = ""
    @State private var selectedSportTab: Sport = .mlb

    public init(onDone: (() -> Void)? = nil) {
        self.onDone = onDone
    }

    private func close() {
        if let onDone {
            onDone()
        } else {
            dismiss()
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Preferences & Teams")
                    .font(.scaled(16, weight: .bold, relativeTo: .title3))
                    .foregroundColor(.white)
                Spacer()
                Button("Done") {
                    Haptics.tap()
                    close()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
            }
            .padding(18)
            .background(Color.white.opacity(0.04))

            Divider()
                .background(Color.white.opacity(0.1))

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Automation Options
                    VStack(alignment: .leading, spacing: 12) {
                        Text("AUTOMATION")
                            .font(.scaled(11, weight: .bold, relativeTo: .caption))
                            .foregroundColor(.cyan)

                        Toggle("Auto-Pin Favourite Teams when Live", isOn: $memoryStore.memory.autoPinFavourites)
                            .onChange(of: memoryStore.memory.autoPinFavourites) {
                                Haptics.selection()
                                memoryStore.save()
                            }
                            .foregroundColor(.white)

                        Toggle("Auto-Hide Floating HUD when Game Ends", isOn: $memoryStore.memory.autoHideOnFinal)
                            .onChange(of: memoryStore.memory.autoHideOnFinal) {
                                Haptics.selection()
                                memoryStore.save()
                            }
                            .foregroundColor(.white)
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Menu Bar Options
                    VStack(alignment: .leading, spacing: 12) {
                        Text("MENU BAR")
                            .font(.scaled(11, weight: .bold, relativeTo: .caption))
                            .foregroundColor(.cyan)

                        Toggle("Show Live Scores in Menu Bar", isOn: $memoryStore.memory.showMenuBarScores)
                            .onChange(of: memoryStore.memory.showMenuBarScores) {
                                Haptics.selection()
                                memoryStore.save()
                            }
                            .foregroundColor(.white)

                        Toggle("Sport Icon Only (Compact)", isOn: $memoryStore.memory.menuBarIconOnly)
                            .onChange(of: memoryStore.memory.menuBarIconOnly) {
                                Haptics.selection()
                                memoryStore.save()
                            }
                            .foregroundColor(.white)

                        Text("Dynamic sport emoji (⚾ MLB, 🏈 NFL, 🏀 NBA) updates automatically based on the pinned match or selected league.")
                            .font(.scaled(10.5, relativeTo: .caption))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Theme Selector
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LIQUID GLASS THEME")
                            .font(.scaled(11, weight: .bold, relativeTo: .caption))
                            .foregroundColor(.cyan)

                        HStack(spacing: 8) {
                            ForEach(GlassTheme.allCases) { theme in
                                ThemeButton(
                                    theme: theme,
                                    isSelected: GlassTheme.from(memoryStore.memory.theme) == theme
                                ) {
                                    Haptics.selection()
                                    memoryStore.memory.theme = theme.rawValue
                                    memoryStore.save()
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Favourite Teams Selector
                    VStack(alignment: .leading, spacing: 12) {
                        Text("FAVOURITE TEAMS")
                            .font(.scaled(11, weight: .bold, relativeTo: .caption))
                            .foregroundColor(.cyan)

                        // Sport Segment
                        Picker("Sport", selection: $selectedSportTab) {
                            ForEach(Sport.allCases) { sport in
                                Text(sport.displayName).tag(sport)
                            }
                        }
                        .pickerStyle(.segmented)

                        // Search bar
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.white.opacity(0.5))
                            TextField("Search team name...", text: $teamSearchText)
                                .textFieldStyle(.plain)
                                .foregroundColor(.white)
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        // Team list
                        let filtered = TeamDirectory.search(query: teamSearchText, sport: selectedSportTab)
                        VStack(spacing: 4) {
                            ForEach(filtered) { team in
                                let isFav = memoryStore.isFavourite(teamFavKey: team.favKey)
                                HStack {
                                    TeamLogoView(url: team.logo, size: 20)

                                    Text(team.name)
                                        .font(.scaled(12, weight: .medium, relativeTo: .subheadline))
                                        .foregroundColor(.white)

                                    Spacer()

                                    Button(action: {
                                        Haptics.confirm()
                                        memoryStore.toggleFavourite(team: team)
                                    }) {
                                        Image(systemName: isFav ? "star.fill" : "star")
                                            .foregroundColor(isFav ? .yellow : .white.opacity(0.3))
                                            .font(.scaled(14, relativeTo: .body))
                                            // 44pt minimum tap target
                                            .frame(width: 44, height: 44)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(isFav ? Color.yellow.opacity(0.08) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            }
                        }
                    }
                    .padding(14)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(18)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct ThemeButton: View {
    let theme: GlassTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(theme == .clear ? Color.white : theme.accentColor)
                        .frame(width: 8, height: 8)
                        .shadow(color: (theme == .clear ? Color.white : theme.accentColor).opacity(0.6), radius: 3)

                    Text(theme.title)
                        .font(.scaled(11, weight: .bold, design: .rounded, relativeTo: .caption))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Spacer(minLength: 0)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(theme == .clear ? Color.white : theme.accentColor)
                            .font(.scaled(11, relativeTo: .caption))
                    }
                }

                Text(theme.subtitle)
                    .font(.scaled(8.5, relativeTo: .caption2))
                    .foregroundColor(.white.opacity(0.60))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(9)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .topLeading)
            .background(Color.white.opacity(isSelected ? 0.12 : 0.04))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? (theme == .clear ? Color.white.opacity(0.85) : theme.accentColor.opacity(0.85))
                            : Color.white.opacity(0.10),
                        lineWidth: isSelected ? 1.25 : 0.8
                    )
            )
        }
        .buttonStyle(.plain)
    }
}