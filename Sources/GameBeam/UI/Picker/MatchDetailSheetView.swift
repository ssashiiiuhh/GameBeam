import SwiftUI

/// Detail view for a single match, presented inside a `HalfSheet`.
public struct MatchDetailSheetView: View {
    public let match: Match
    public var onPin: () -> Void

    @ObservedObject var memoryStore = MemoryStore.shared

    public init(match: Match, onPin: @escaping () -> Void = {}) {
        self.match = match
        self.onPin = onPin
    }

    private var isPinned: Bool {
        memoryStore.memory.pinnedMatchId == match.id
    }

    private var statusText: String {
        if match.statusDisplay.isEmpty {
            return match.isFinal ? "Final" : "Scheduled"
        }
        return match.statusDisplay
    }

    public var body: some View {
        VStack(spacing: 14) {
            // Scores
            HStack(spacing: 16) {
                teamColumn(team: match.awayTeam, alignment: .trailing)

                // Center status
                VStack(spacing: 6) {
                    HStack(spacing: 5) {
                        if match.isLive {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 6, height: 6)
                        }
                        Text(statusText)
                            .font(.scaled(11, weight: .bold, design: .monospaced, relativeTo: .footnote))
                            .foregroundColor(match.isLive ? .red : .white.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Image(systemName: match.sport.systemIcon)
                        .font(.scaled(14, weight: .semibold))
                        .foregroundColor(.cyan.opacity(0.9))
                }

                teamColumn(team: match.homeTeam, alignment: .leading)
            }
            .padding(.top, 8)

            Divider()
                .background(Color.white.opacity(0.1))

            // Facts
            VStack(spacing: 10) {
                factRow(icon: "trophy", label: "Competition", value: match.competitionName)
                factRow(icon: "clock", label: "Start Time", value: match.formattedStartTime)
                factRow(icon: "radio", label: "Provider", value: match.provider.uppercased())
            }

            Spacer(minLength: 0)

            // Pin action — 44pt target
            Button(action: {
                Haptics.confirm()
                onPin()
            }) {
                HStack(spacing: 6) {
                    Image(systemName: isPinned ? "pin.slash.fill" : "pin.fill")
                        .font(.scaled(12, weight: .semibold))
                    Text(isPinned ? "Unpin from HUD" : "Pin to HUD")
                        .font(.scaled(13, weight: .bold, relativeTo: .footnote))
                }
                .foregroundColor(isPinned ? .black : .white)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isPinned ? Color.cyan : Color.white.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(16)
    }

    // MARK: - Pieces
    private func teamColumn(team: Team, alignment: Alignment) -> some View {
        VStack(alignment: alignment == .trailing ? .trailing : .leading, spacing: 6) {
            TeamLogoView(url: team.logoUrl, size: 44)

            Text(team.name)
                .font(.scaled(13, weight: .semibold, relativeTo: .subheadline))
                .foregroundColor(.white)
                .lineLimit(2)
                .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)

            Text("\(team.score ?? 0)")
                .font(.scaled(28, weight: .heavy, design: .rounded, relativeTo: .title))
                .foregroundColor(.white)
                .contentTransition(.numericText())
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: team.score ?? 0)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            if let record = team.record, !record.isEmpty {
                Text(record)
                    .font(.scaled(10, weight: .medium, design: .monospaced, relativeTo: .caption))
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment)
    }

    private func factRow(icon: String, label: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.scaled(11, weight: .semibold))
                .foregroundColor(.cyan.opacity(0.85))
                .frame(width: 18)

            Text(label)
                .font(.scaled(11, weight: .medium, relativeTo: .caption))
                .foregroundColor(.white.opacity(0.6))

            Spacer()

            Text(value)
                .font(.scaled(12, weight: .semibold, relativeTo: .subheadline))
                .foregroundColor(.white.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(minHeight: 24)
    }
}

/// Shared team logo tile used across the picker surfaces.
struct TeamLogoView: View {
    var url: String
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.12))
                .frame(width: size, height: size)

            if let u = URL(string: url), !url.isEmpty {
                AsyncImage(url: u) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: size * 0.75, height: size * 0.75)
                    default:
                        Circle()
                            .fill(Color.white.opacity(0.10))
                            .frame(width: size * 0.75, height: size * 0.75)
                    }
                }
            }
        }
    }
}