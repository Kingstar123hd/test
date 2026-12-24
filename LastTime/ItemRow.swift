import SwiftUI

/// The row is the progress bar: it fills as the due date gets closer.
struct ItemRow: View {
    let name: String
    let note: String
    let status: DueStatus
    let onOpen: () -> Void
    let onDone: () -> Void

    private var isLate: Bool { status.level == .late }
    private var doneToday: Bool { status.daysSince == 0 }
    private var textColor: Color { isLate ? .onLate : .ink }

    private var fillColor: Color {
        switch status.level {
        case .late: return .late
        case .soon: return .soon
        case .fresh, .untimed: return .fresh
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onOpen) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(name)
                            .font(.title3.weight(.bold))
                            .multilineTextAlignment(.leading)
                        Text(note.isEmpty ? status.text : "\(status.text) · \(note)")
                            .font(.subheadline)
                            .lineLimit(1)
                            .foregroundStyle(isLate || status.level == .soon ? textColor : Color.softInk)
                    }
                    Spacer(minLength: 8)
                    dayCount
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows history and settings")

            Button(action: onDone) {
                Image(systemName: doneToday ? "checkmark.circle.fill" : "checkmark.circle")
                    .font(.system(size: 42, weight: .light))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(doneToday ? "\(name), done today" : "I did this today: \(name)")
        }
        .foregroundStyle(textColor)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(minHeight: 86)
        .background {
            ZStack {
                Color.track
                fillColor.scaleEffect(x: CGFloat(max(status.progress, 0.0001)), y: 1, anchor: .leading)
            }
        }
        .animation(.easeOut(duration: 0.5), value: status.progress)
    }

    @ViewBuilder
    private var dayCount: some View {
        if let days = status.daysSince {
            if days <= 0 {
                Text("Today").font(.title3.weight(.heavy))
            } else {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(days)")
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(days == 1 ? "day ago" : "days ago").font(.footnote)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
