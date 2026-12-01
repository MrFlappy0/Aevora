#if os(macOS)
import SwiftUI
import SwiftData

/// Query ownership stays outside the second-by-second timer rendering subtree.
struct MenuPreparationView: View {
    @Environment(\.aevoraPalette) private var palette
    @Binding var draft: FocusPreparationDraft
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("preferredFocusProfileID.v1") private var preferredProfileID = ""
    @AppStorage("focusDurationPresets.v1") private var presets = DurationPresets.defaultValue
    @Query(filter: #Predicate<FocusTask> { $0.completedAt == nil }, sort: \FocusTask.position)
    private var tasks: [FocusTask]
    @Query private var projects: [FocusProject]
    @State private var section: Section?
    @State private var search = ""
    @State private var durationText = ""
    @FocusState private var durationFocused: Bool

    enum Section { case duration, profiles, tasks }
    private var profiles: [FocusProfile] { FocusProfile.read(storedProfiles) }
    private var selectedProfile: FocusProfile? { profiles.first { $0.id == draft.profileID } }
    private var selectedTask: FocusTask? { tasks.first { $0.id == draft.taskID } }

    init(draft: Binding<FocusPreparationDraft>, initialSection: Section? = nil) {
        _draft = draft
        _section = State(initialValue: initialSection)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: AevoraSpacing.xs) {
                ForEach(DurationPresets.read(presets), id: \.self) { value in
                    Button("\(value)") { draft.minutes = value; draft.profileID = nil }
                        .buttonStyle(AevoraSecondaryButtonStyle())
                        .accessibilityLabel("\(value) minutes")
                }
                Button { durationText = String(draft.minutes); section = .duration; durationFocused = true } label: {
                    Label("Durée personnalisée", systemImage: "slider.horizontal.3").labelStyle(.iconOnly)
                }
                .buttonStyle(AevoraSecondaryButtonStyle())
                .help("Durée personnalisée")
            }
            if section == .duration {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Durée en minutes", text: $durationText)
                        .textFieldStyle(.roundedBorder)
                        .focused($durationFocused)
                        .onSubmit(applyDuration)
                    Text("Saisis une durée de 1 à 180 minutes.")
                        .font(.caption).foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Annuler") { section = nil }
                        Spacer()
                        Button("Appliquer", action: applyDuration)
                            .disabled(AevoraDurationInput.validatedMinutes(from: durationText) == nil)
                    }
                }
            }

            Button { section = section == .profiles ? nil : .profiles } label: {
                HStack {
                    Label("Profils de session", systemImage: "slider.horizontal.3")
                    Spacer()
                    if let profile = selectedProfile {
                        Text(verbatim: profile.name).lineLimit(1)
                    } else if draft.profileID != nil {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    Image(systemName: "chevron.down")
                }
            }
            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
            if section == .profiles {
                VStack(alignment: .leading, spacing: 4) {
                    Button("Sans profil") { draft.profileID = nil; section = nil }
                    ForEach(profiles) { profile in
                        Button {
                            draft.profileID = profile.id
                            draft.minutes = profile.focusMinutes
                            section = nil
                        } label: {
                            HStack {
                                if profile.id == draft.profileID { Image(systemName: "checkmark") }
                                Text(verbatim: profile.name).lineLimit(2)
                                if profile.id == preferredProfileID { Image(systemName: "star.fill") }
                                Spacer()
                                Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                                    .font(.caption.monospacedDigit())
                            }
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 5)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button { section = section == .tasks ? nil : .tasks } label: {
                HStack {
                    Label("Tâches", systemImage: "checklist")
                    Spacer()
                    Text(verbatim: selectedTask?.title ?? draft.title).lineLimit(1)
                    Image(systemName: "chevron.down")
                }
            }
            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
            if section == .tasks {
                TextField("Rechercher", text: $search)
                    .textFieldStyle(.roundedBorder)
                Button("Sans tâche") { draft.taskID = nil; draft.title = ""; section = nil }
                ForEach(tasks.filter { task in
                    search.isEmpty || task.title.localizedStandardContains(search)
                        || projects.first(where: { $0.id == task.projectID })?.name.localizedStandardContains(search) == true
                }.prefix(12)) { task in
                    Button {
                        draft.taskID = task.id; draft.title = task.title; section = nil
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: task.title).lineLimit(2)
                            if let project = projects.first(where: { $0.id == task.projectID }) {
                                Text(verbatim: project.name).font(.caption).foregroundStyle(palette.textSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
                TextField("Sur quoi veux-tu te concentrer ?", text: Binding(
                    get: { draft.title },
                    set: { draft.title = $0; draft.taskID = nil }
                ))
                .textFieldStyle(.roundedBorder)
                RecentTasksView(taskName: Binding(
                    get: { draft.title },
                    set: { draft.title = $0; draft.taskID = nil }
                ))
            }
        }
        .font(.subheadline)
    }

    private func applyDuration() {
        guard let value = AevoraDurationInput.validatedMinutes(from: durationText) else { return }
        draft.minutes = value
        draft.profileID = nil
        section = nil
    }
}
#endif
