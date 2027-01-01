import SwiftUI

public struct MatchCardView: View {
    public let match: Match
    @ObservedObject var memoryStore = MemoryStore.shared

    public var onPin: () -> Void
    public var onOpenDetail: () -> Void

    public init(match: Match, onPin: @escaping () -> Void, onOpenDetail: @escaping () -> Void = {}) {
        self.match = match
        self.onPin = onPin
        self.onOpenDetail = onOpenDetail
    }

    private var isPinned: Bool {
        memoryStore.memory.pinnedMatchId == match.id
    }

    private var cardStatusText: String {
        if match.isLive {
            return match.statusDisplay
        } else if match.isFinal {
            return match.statusDisplay.isEmpty ? "Final" : match.statusDisplay
        } else {
            return match.formattedStartTime
        }
    }

    public var body: some View {
        HStack(spacing: 12) {
            // Sport & Status Indicator
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: match.sport.systemIcon)
                        .font(.scaled(9, relativeTo: .caption2))
                        .foregroundColor(.cyan)

                    Text(match.competitionName)
                        .font(.scaled(10, weight: .bold, relativeTo: .caption))
                        .foregroundColor(.cyan.opacity(0.9))
                        .lineLimit(1)
                }

                HStack(spacing: 4) {
                    if match.isLive {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 5, height: 5)
                    }
                    Text(cardStatusText)
                        .font(.scaled(10, weight: .medium, design: .monospaced, relativeTo: .caption))
                        .foregroundColor(match.isLive ? .red : .white.opacity(0.65))
                        .lineLimit(1)
                }
            }
            .frame(width: 88, alignment: .leading)

            // Teams & Scores
            VStack(spacing: 5) {
                // Away Team
                HStack(spacing: 6) {
                    TeamLogoView(url: match.awayTeam.logoUrl, size: 20)
                    Text(match.awayTeam.name)
                        .font(.scaled(12, weight: .semibold, relativeTo: .subheadline))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if isTeamFav(match.awayTeam) {
                        Image(systemName: "star.fill")
                            .font(.scaled(8, relativeTo: .caption2))
                            .foregroundColor(.yellow)
                    }

                    Spacer()

                    scoreText(value: match.awayTeam.score ?? 0)
                }

                // Home Team
                HStack(spacing: 6) {
                    TeamLogoView(url: match.homeTeam.logoUrl, size: 20)
                    Text(match.homeTeam.name)
                        .font(.scaled(12, weight: .semibold, relativeTo: .subheadline))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    if isTeamFav(match.homeTeam) {
                        Image(systemName: "star.fill")
                            .font(.scaled(8, relativeTo: .caption2))
                            .foregroundColor(.yellow)
                    }

                    Spacer()

                    scoreText(value: match.homeTeam.score ?? 0)
                }
            }

            // Action Pin Button — 44pt target (visual circle stays 28pt)
            Button(action: {
                Haptics.confirm()
                onPin()
            }) {
                ZStack {
                    Circle()
                        .fill(isPinned ? Color.cyan : Color.white.opacity(0.12))
                        .frame(width: 28, height: 28)

                    Image(systemName: isPinned ? "pin.fill" : "pin")
                        .font(.scaled(11, weight: .semibold))
                        .foregroundColor(isPinned ? .black : .white.opacity(0.85))
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(isPinned ? "Pinned to Desktop HUD" : "Pin to Desktop HUD")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        // Layered material surface with pinned tint
        .background(
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color.cyan.opacity(isPinned ? 0.10 : 0.0))
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isPinned ? Color.cyan.opacity(0.5) : Color.white.opacity(0.08), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture {
            Haptics.tap()
            onOpenDetail()
        }
    }

    /// Score numerals with an odometer-style rolling transition when values change.
    @ViewBuilder
    private func scoreText(value: Int) -> some View {
        Text("\(value)")
            .font(.scaled(13, weight: .heavy, design: .rounded, relativeTo: .subheadline))
            .foregroundColor(.white)
            .contentTransition(.numericText())
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: value)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }

    private func isTeamFav(_ team: Team) -> Bool {
        let key = "\(match.sport.category):\(team.id)"
        return memoryStore.isFavourite(teamFavKey: key)
    }
}