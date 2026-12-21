import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

@MainActor
enum ManualSessionStore {
    static func save(id: UUID, title: String, start: Date, minutes: Int, projectID: UUID?, notes: String,
                     container: ModelContainer, now: Date = .now,
                     save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        let title = try TitleValidation.validateRequired(title).get()
        guard (1...100_000).contains(minutes), start.timeIntervalSince1970.isFinite,
              start.addingTimeInterval(Double(minutes) * 60) <= now, notes.utf8.count <= 32_768 else {
            throw LocalBackup.BackupError.invalid(String(localized: "Vérifie la date, la durée et la longueur des notes."))
        }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        do {
            let existing = try context.fetch(FetchDescriptor<PomodoroSession>(predicate: #Predicate { $0.sessionID == id }))
            if !existing.isEmpty { return }
            var project: FocusProject?
            if let projectID {
                project = try context.fetch(FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })).first
                guard project != nil else { throw FocusStartPreparationError.projectMissing }
            }
            context.insert(PomodoroSession(title: title, startedAt: start, durationMinutes: minutes, sessionID: id))
            if let project {
                context.insert(SessionOrganization(sessionID: id, projectID: project.id, projectName: project.name))
            }
            var detail = WorkspaceArchive.Detail(id: id)
            detail.notes = notes
            try WorkspaceStore.stage(detail, in: context)
            try save(context)
        } catch {
            context.rollback()
            throw error
        }
    }
}

struct ManualSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @State private var id = UUID()
    @State private var title = ""
    @State private var start = Date().addingTimeInterval(-1500)
    @State private var minutes = 25
    @State private var projectID: UUID?
    @State private var notes = ""
    @State private var saved = false
    @State private var error: String?
    @Environment(\.aevoraPalette) private var palette

    #if os(macOS)
    @MainActor
    private var macSheetHeight: CGFloat {
        let visibleHeight = NSScreen.main?.visibleFrame.height ?? 760
        return min(700, max(400, visibleHeight - 120))
    }
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    if saved {
                        AevoraCardSurface {
                            Label("Session enregistrée.", systemImage: "checkmark.circle.fill")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }
                        if let session = sessions.first(where: { $0.sessionID == id }) {
                            CalendarSessionPanel(session: session)
                        }
                    } else {
                        sessionDetails
                        organizationDetails
                        notesDetails
                        if let error {
                            Label(error, systemImage: "exclamationmark.circle.fill")
                                .foregroundStyle(palette.statusText(for: .attention))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .padding(.horizontal, AevoraSpacing.lg)
                .padding(.vertical, AevoraSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Ajouter une session")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: AevoraSpacing.sm) {
                    if !saved {
                        Button("Annuler", role: .cancel) { dismiss() }
                            .keyboardShortcut(.cancelAction)
                    }
                    Spacer()
                    Button(saved ? "Terminer" : "Enregistrer") {
                        if saved { dismiss() } else { save() }
                    }
                    .disabled(!saved && (TitleValidation.normalize(title).isEmpty || start > .now || notes.utf8.count > 32_768))
                    .buttonStyle(AevoraPrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.horizontal, AevoraSpacing.xl)
                .padding(.vertical, AevoraSpacing.sm)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .background(palette.surfacePrimary)
                .overlay(alignment: .top) { palette.borderSubtle.frame(height: 1) }
            }
        }
        #if os(macOS)
        .frame(width: 720, height: macSheetHeight)
        #else
        .presentationDetents([.large])
        #endif
    }

    private var sessionDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                AevoraSectionHeader(title: "Session")
                TextField("Titre", text: $title)
                    .font(.title3.weight(.medium))
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("history.manualSession.title")
                Group {
                    #if os(macOS)
                    HStack(spacing: AevoraSpacing.md) {
                        DatePicker("Date", selection: $start, in: ...Date.now, displayedComponents: .date)
                        DatePicker("Heure", selection: $start, in: ...Date.now, displayedComponents: .hourAndMinute)
                    }
                    #else
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        DatePicker("Date", selection: $start, in: ...Date.now, displayedComponents: .date)
                        DatePicker("Heure", selection: $start, in: ...Date.now, displayedComponents: .hourAndMinute)
                    }
                    #endif
                }
                .datePickerStyle(.compact)
            }
        }
    }

    private var organizationDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                AevoraSectionHeader(title: "Détails de la session")
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                        Text("Durée").font(.subheadline).foregroundStyle(palette.textSecondary)
                        Text("\(minutes) min").font(.title2.weight(.semibold)).monospacedDigit()
                    }
                    Spacer()
                    Stepper("Durée", value: $minutes, in: 1...100_000)
                        .labelsHidden()
                        .accessibilityLabel("Durée")
                        .accessibilityIdentifier("history.manualSession.duration")
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), alignment: .leading)],
                          alignment: .leading, spacing: AevoraSpacing.xs) {
                    ForEach([25, 50, 90, 120], id: \.self) { preset in
                        Button("\(preset) min") { minutes = preset }
                            .buttonStyle(.bordered)
                            .tint(minutes == preset ? palette.identityAccent : palette.textSecondary)
                    }
                }
                Picker("Projet", selection: $projectID) {
                    Text("Sans projet").tag(nil as UUID?)
                    ForEach(projects) { project in Text(project.name).tag(Optional(project.id)) }
                }
                .accessibilityIdentifier("history.manualSession.project")
            }
        }
    }

    private var notesDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraSectionHeader(title: "Notes")
                TextEditor(text: $notes)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 112)
                    .padding(AevoraSpacing.xs)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
                    .overlay(RoundedRectangle(cornerRadius: AevoraRadius.compact).stroke(palette.borderSubtle, lineWidth: 1))
                    .accessibilityIdentifier("history.manualSession.notes")
            }
        }
    }

    private func save() {
        do {
            try ManualSessionStore.save(id: id, title: title, start: start, minutes: minutes,
                                        projectID: projectID, notes: notes, container: context.container)
            CloudSyncService.shared.scheduleSync()
            saved = true
        } catch { self.error = error.localizedDescription }
    }
}
