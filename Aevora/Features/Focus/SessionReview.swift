import SwiftData
import SwiftUI

/// Optional questions after a session, and the interruption counter while it runs.
/// Everything lives in the session's detail sidecar, so it is saved, backed up and synced with it.
struct SessionReviewBar: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("sessionReview.closedID.v1") private var closedID = ""
    @State private var detail: WorkspaceArchive.Detail?
    @State private var resumeNote = ""
    @State private var saveFailed = false

    let runningID: UUID?
    let completion: CompletedFocusInterval?

    private var reviewID: UUID? {
        guard runningID == nil, let completion, completion.completedAt > .now.addingTimeInterval(-12 * 3600) else { return nil }
        return completion.id
    }

    var body: some View {
        Group {
            if let runningID {
                Button { record(runningID) { $0.interruptions = min(($0.interruptions ?? 0) + 1, 999) } } label: {
                    Label("Interruption : \(detail?.interruptions ?? 0)", systemImage: "bell.badge")
                        .monospacedDigit()
                }
                .buttonStyle(.bordered)
                .keyboardShortcut("i", modifiers: .command)
            } else if let id = reviewID, closedID != id.uuidString {
                review(id)
            } else if reviewID != nil, let note = detail?.resumeNote, !note.isEmpty {
                Text("Pour reprendre : \(note)")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: 420)
        .padding(.horizontal, AevoraSpacing.md)
        .padding(.bottom, AevoraSpacing.xs)
        .task(id: runningID ?? reviewID) { load(runningID ?? reviewID) }
    }

    private func review(_ id: UUID) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            HStack {
                Text("Comment c’était ?").font(.headline)
                Spacer()
                Button("Fermer", systemImage: "xmark") { close(id) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
            }
            Picker("Ressenti", selection: binding(id, \.focusRating)) {
                Text("Difficile").tag(Int?.some(1))
                Text("Correct").tag(Int?.some(2))
                Text("Fluide").tag(Int?.some(3))
            }
            .pickerStyle(.segmented)
            Picker("Terminé ?", selection: binding(id, \.finished)) {
                Text("Terminé").tag(Bool?.some(true))
                Text("À continuer").tag(Bool?.some(false))
            }
            .pickerStyle(.segmented)
            Stepper("Interruptions : \(detail?.interruptions ?? 0)", value: Binding(
                get: { detail?.interruptions ?? 0 },
                set: { value in record(id) { $0.interruptions = value } }
            ), in: 0...999)
            TextField("Note pour reprendre", text: $resumeNote)
                .textFieldStyle(.roundedBorder)
                .onSubmit { close(id) }
            if saveFailed {
                Text("Enregistrement impossible. Réessaie.").font(.footnote).foregroundStyle(.red)
            }
            Button("Enregistrer") { close(id) }
                .buttonStyle(.borderedProminent)
        }
        .padding(AevoraSpacing.md)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func binding<Value>(_ id: UUID, _ key: WritableKeyPath<WorkspaceArchive.Detail, Value>) -> Binding<Value> where Value: ExpressibleByNilLiteral {
        Binding(get: { detail?[keyPath: key] ?? nil }, set: { value in record(id) { $0[keyPath: key] = value } })
    }

    private func close(_ id: UUID) {
        let note = String(resumeNote.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        if note != (detail?.resumeNote ?? "") { record(id) { $0.resumeNote = note.isEmpty ? nil : note } }
        if !saveFailed { closedID = id.uuidString }
    }

    private func load(_ id: UUID?) {
        saveFailed = false
        detail = id.flatMap { try? WorkspaceStore.detail($0, in: modelContext) }
        resumeNote = detail?.resumeNote ?? ""
    }

    private func record(_ id: UUID, _ change: (inout WorkspaceArchive.Detail) -> Void) {
        do {
            var value = try WorkspaceStore.detail(id, in: modelContext)
            change(&value)
            try WorkspaceStore.stage(value, in: modelContext)
            try modelContext.save()
            detail = value
            saveFailed = false
            CloudSyncService.shared.scheduleSync()
        } catch {
            saveFailed = true
        }
    }
}
