import SwiftUI

extension EnvironmentValues {
    /// Fills the timer with a title and a duration, then shows Today. It never starts it.
    @Entry var prepareSession: ((String, Int) -> Void)? = nil
}

/// A calendar event becomes a session or a focus block. The event itself is never changed.
struct MeetingActions: ViewModifier {
    let entry: DayEntry

    @Environment(\.prepareSession) private var prepareSession
    @State private var isChoosing = false

    private var minutes: Int { min(180, max(1, entry.minutes)) }
    private var isPlanned: Bool {
        PlanStore.shared.blocks.contains { $0.title == entry.title && abs($0.start.timeIntervalSince(entry.start)) < 60 }
    }

    func body(content: Content) -> some View {
        if entry.kind == .meeting {
            content
                .contentShape(Rectangle())
                .onTapGesture { isChoosing = true }
                .contextMenu { actions }
                .confirmationDialog(Text(verbatim: entry.title), isPresented: $isChoosing, titleVisibility: .visible) {
                    actions
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { isChoosing = true }
                .accessibilityActions { actions }
        } else {
            content
        }
    }

    @ViewBuilder private var actions: some View {
        if let prepareSession {
            Button("Préparer une session de \(FocusHours.text(minutes))", systemImage: "timer") {
                prepareSession(entry.title, minutes)
            }
        }
        if !isPlanned {
            Button("Prévoir un bloc de focus", systemImage: "calendar.badge.plus") {
                PlanStore.shared.save(PlanBlock(start: entry.start, minutes: minutes, title: entry.title))
            }
        }
    }
}
