import SwiftUI
import SwiftData

struct FocusProfilesSettings: View {
    @Environment(\.modelContext) private var context
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("preferredFocusProfileID.v1") private var preferredProfileID = ""
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @State private var editingProfile: FocusProfile?
    @State private var saveError: String?
    private var profiles: [FocusProfile] { FocusProfile.read(storedProfiles) }

    var body: some View {
        Form {
            Section {
                ForEach(profiles) { profile in
                    let isPreferred = profile.id == preferredProfileID
                    HStack(spacing: 10) {
                        Button {
                            editingProfile = profile
                        } label: {
                            HStack(alignment: .top, spacing: AevoraSpacing.sm) {
                                Image(systemName: profile.symbolName)
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(palette.identityAccent)
                                    .frame(width: 24)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                                    HStack(spacing: AevoraSpacing.xs) {
                                        Text(profile.localizedName(locale: locale, storedData: storedProfiles))
                                            .font(.body.weight(isPreferred ? .semibold : .regular))
                                            .foregroundStyle(palette.textPrimary)
                                            .fixedSize(horizontal: false, vertical: true)
                                        if isPreferred {
                                            Image(systemName: "star.fill")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(palette.statusText(for: .attention))
                                                .accessibilityHidden(true)
                                        }
                                    }
                                    Text("\(profile.focusMinutes) min · pause \(profile.breakMinutes) min")
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    if let description = profile.recommendationDescription(locale: locale, storedData: storedProfiles) {
                                        Text(description)
                                            .font(.caption)
                                            .foregroundStyle(palette.textSecondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(profile.localizedName(locale: locale, storedData: storedProfiles))
                        .accessibilityHint(profile.recommendationDescription(locale: locale, storedData: storedProfiles)
                                           ?? String(localized: "Modifier", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                        .accessibilityValue(
                            isPreferred
                                ? String(localized: "Profil préféré, \(profile.focusMinutes) min · pause \(profile.breakMinutes) min", bundle: Bundle.aevoraLocalized(for: locale), locale: locale)
                                : String(localized: "\(profile.focusMinutes) min · pause \(profile.breakMinutes) min", bundle: Bundle.aevoraLocalized(for: locale), locale: locale)
                        )
                        Menu {
                            profileActions(profile)
                        } label: {
                            Label("Actions pour \(profile.name)", systemImage: "ellipsis")
                                .labelStyle(.iconOnly)
                                .frame(minWidth: max(36, AevoraPlatformMetrics.minimumHitTarget), minHeight: max(36, AevoraPlatformMetrics.minimumHitTarget))
                        }
                    }
                    .contextMenu { profileActions(profile) }
                }
                .onDelete { offsets in
                    var updated = profiles
                    updated.remove(atOffsets: offsets)
                    save(updated)
                }
                Button {
                    editingProfile = FocusProfile(id: UUID().uuidString, name: "", focusMinutes: 25, breakMinutes: 5)
                } label: {
                    Label("Ajouter un profil", systemImage: "plus")
                }
            } footer: {
                Text("Choisis un profil sur l’écran de concentration avant de démarrer. Le menu de chaque profil permet de le dupliquer, le déplacer ou le marquer comme préféré. Aucun changement n’est appliqué à une session active.")
            }
            if let saveError { AevoraErrorBanner(message: saveError) }
        }
        .formStyle(.grouped)
        .navigationTitle("Profils de session")
        .sheet(item: $editingProfile) { profile in
            FocusProfileEditor(profile: profile) { updated in
                var values = profiles
                if let index = values.firstIndex(where: { $0.id == updated.id }) {
                    values[index] = updated
                } else {
                    values.append(updated)
                }
                save(values)
            }
        }
    }

    @ViewBuilder
    private func profileActions(_ profile: FocusProfile) -> some View {
        Button(profile.id == preferredProfileID ? "Retirer le préféré" : "Définir comme préféré") {
            preferredProfileID = profile.id == preferredProfileID ? "" : profile.id
        }
        Button("Dupliquer") { save(profiles + [profile.duplicate()]) }
        Button("Monter") { move(profile, by: -1) }
            .disabled(profiles.first?.id == profile.id)
        Button("Descendre") { move(profile, by: 1) }
            .disabled(profiles.last?.id == profile.id)
        Button("Supprimer", role: .destructive) { save(profiles.filter { $0.id != profile.id }) }
    }

    private func move(_ profile: FocusProfile, by offset: Int) {
        var values = profiles
        guard let index = values.firstIndex(where: { $0.id == profile.id }),
              values.indices.contains(index + offset) else { return }
        values.swapAt(index, index + offset)
        save(values)
    }

    private func save(_ profiles: [FocusProfile]) {
        do {
            storedProfiles = try JSONEncoder().encode(profiles)
            if !profiles.contains(where: { $0.id == preferredProfileID }) { preferredProfileID = "" }
            TimerSurfaces.shared.publishProfiles()
            let enabled = spotlightIndexingEnabled
            let encodedProfiles = storedProfiles
            let modelContext = context
            Task {
                await SpotlightIndexer.sync(
                    enabled: enabled,
                    profilesData: encodedProfiles,
                    modelContext: modelContext,
                    skipIfAlreadyDisabled: true
                )
            }
            saveError = nil
        } catch {
            saveError = String(
                localized: "Le profil n’a pas pu être enregistré.",
                bundle: Bundle.aevoraLocalized(for: locale),
                locale: locale
            )
        }
    }
}

private struct FocusProfileEditor: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var profile: FocusProfile
    let onSave: (FocusProfile) -> Void

    init(profile: FocusProfile, onSave: @escaping (FocusProfile) -> Void) {
        _profile = State(initialValue: profile)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom du profil", text: $profile.name)
                if !TitleValidation.normalize(profile.name).isEmpty,
                   let issue = profile.nameValidationIssue {
                    Text(issue.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(palette.statusText(for: .destructive))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Stepper("Concentration : \(profile.focusMinutes) min", value: $profile.focusMinutes, in: 1...180)
                Stepper("Pause : \(profile.breakMinutes) min", value: $profile.breakMinutes, in: 1...30)
                Text("Le nom peut contenir jusqu’à 60 caractères.").font(.caption).foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .navigationTitle("Profil de session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        profile.name = TitleValidation.normalize(profile.name)
                        onSave(profile)
                        dismiss()
                    }
                    .disabled(!profile.isValid)
                }
            }
        }
        .frame(minWidth: 280, minHeight: 300)
    }
}

struct RecentTasksView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Binding var taskName: String
    @AppStorage("pinnedFocusTasks.v1") private var storedPins = Data()
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @State private var saveError: String?

    init(taskName: Binding<String>) {
        _taskName = taskName
        var descriptor = FetchDescriptor<PomodoroSession>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = 60
        _sessions = Query(descriptor)
    }

    private var pins: [String] { TaskSuggestions.readPins(storedPins) }

    var body: some View {
        let pinned = pins
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let recent = TaskSuggestions.uniqueTitles(sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }.map(\.title))
        let suggestions = TaskSuggestions.uniqueTitles(pinned + recent, limit: 28)
        let title = TitleValidation.normalize(taskName)
        let rowLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: 12))
        rowLayout {
            if !suggestions.isEmpty {
                Menu {
                    if !pinned.isEmpty {
                        Section("Épinglées") {
                            ForEach(pinned, id: \.self) { value in Button(value) { taskName = value } }
                        }
                    }
                    Section("Récentes") {
                        ForEach(recent.filter { !TaskSuggestions.contains($0, in: pinned) }, id: \.self) { value in
                            Button(value) { taskName = value }
                        }
                    }
                } label: {
                    Label("À reprendre", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 10)
                }
                .accessibilityHint("Choisir cette tâche pour la prochaine concentration")
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 0)
            }
            if !title.isEmpty {
                Button {
                    do {
                        let values = try TaskSuggestions.togglePin(title, in: pinned)
                        storedPins = try JSONEncoder().encode(TaskSuggestions.uniqueTitles(values, limit: 20))
                        saveError = nil
                    } catch let issue as TitleValidation.Issue {
                        saveError = issue.localizedDescription
                    } catch {
                        saveError = String(
                            localized: "Impossible d’épingler la tâche.",
                            bundle: Bundle.aevoraLocalized(for: locale),
                            locale: locale
                        )
                    }
                } label: {
                    let isPinned = TaskSuggestions.contains(title, in: pinned)
                    Image(systemName: isPinned ? "pin.fill" : "pin")
                        .foregroundStyle(isPinned ? palette.statusText(for: .focus) : palette.textSecondary)
                        .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                        .background(isPinned ? palette.selectionFill : palette.surfaceSecondary, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(TaskSuggestions.contains(title, in: pinned) ? "Désépingler la tâche" : "Épingler la tâche")
            }
        }
        .onChange(of: taskName) { _, _ in
            if saveError != nil { saveError = nil }
        }
        if let saveError { AevoraErrorBanner(message: saveError) }
    }
}
