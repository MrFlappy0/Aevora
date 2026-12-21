import SwiftUI
import SwiftData

#Preview {
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: nil,
        presentation: FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1
        ),
        cycle: nil,
        completedFocusCount: 0,
        completion: nil,
        taskName: .constant(""),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    #if os(macOS)
    .frame(width: 900, height: 700)
    #else
    .frame(width: 400, height: 650)
    #endif
    .aevoraThemed()
}

#Preview("Petite fenêtre — grands textes") {
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: nil,
        presentation: FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1
        ),
        cycle: nil,
        completedFocusCount: 0,
        completion: nil,
        taskName: .constant("Préparer les questions pour demain"),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .environment(\.dynamicTypeSize, .accessibility5)
    .frame(width: 360, height: 480)
    .aevoraThemed()
}

#Preview("Session en cours") {
    let deadline = Date.now.addingTimeInterval(1125)
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: deadline,
        presentation: FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 1125,
            deadline: deadline,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.25,
            sessionTitle: "Préparer la présentation"
        ),
        cycle: TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStart: false),
        completedFocusCount: 1,
        completion: nil,
        taskName: .constant("Préparer la présentation"),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .frame(width: 400, height: 600)
    .aevoraThemed()
}

#if os(iOS)
#Preview("iPad portrait — Focus prêt") {
    FocusScreen(
        focusMinutes: .constant(25),
        deadline: nil,
        presentation: FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1_500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1
        ),
        cycle: nil,
        completedFocusCount: 0,
        completion: nil,
        taskName: .constant(""),
        onStartPause: {},
        onReset: {},
        onNewFocus: {},
        onSelectProfile: { _ in },
        onOpenSettings: {}
    )
    .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
    .frame(width: 1_032, height: 1_376)
    .aevoraThemed()
}
#endif
