#if os(macOS)
import SwiftUI
import SwiftData

/// Query ownership stays outside the second-by-second timer rendering subtree.
struct MenuPreparationView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Binding var draft: FocusPreparationDraft
    var defaultFocusMinutes: Int = 25
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("preferredFocusProfileID.v1") private var preferredProfileID = ""
    @AppStorage("focusDurationPresets.v1") private var presets = DurationPresets.defaultValue
    @AppStorage("pinnedFocusTasks.v1") private var storedPins = Data()
    @Query(filter: #Predicate<FocusTask> { $0.completedAt == nil }, sort: \FocusTask.position)
    private var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var recentSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @State private var section: Section?
    @State private var search = ""
    @State private var projectFilterID: UUID?
    @State private var durationText = ""
    @State private var pinError: String?
    @FocusState private var durationFocused: Bool

    enum Section { case duration, profiles, tasks }

    private var presetValues: [Int] { DurationPresets.read(presets) }
    private var profiles: [FocusProfile] { FocusProfile.read(storedProfiles) }
    private var selectedProfile: FocusProfile? { profiles.first { $0.id == draft.profileID } }
    private var selectedTask: FocusTask? { tasks.first { $0.id == draft.taskID } }
    private var selectedProject: FocusProject? {
        if let selectedTask, let projectID = selectedTask.projectID {
            return projects.first { $0.id == projectID }
        }
        guard let projectID = draft.projectID else { return nil }
        return projects.first { $0.id == projectID }
    }
    private var isCustomDurationActive: Bool {
        draft.profileID == nil && !presetValues.contains(draft.minutes)
    }
    private var freeTitleValidationError: String? {
        guard case .failure(let issue) = TitleValidation.validateOptional(draft.title) else {
            return nil
        }
        return issue.localizedDescription
    }
    private var pinnedTitles: [String] { TaskSuggestions.readPins(storedPins) }
    private var recentTitles: [String] {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let candidates = recentSessions
            .filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
            .map(\.title)
        return TaskSuggestions.uniqueTitles(candidates, limit: 8)
    }

    init(draft: Binding<FocusPreparationDraft>, defaultFocusMinutes: Int = 25, initialSection: Section? = nil) {
        _draft = draft
        self.defaultFocusMinutes = defaultFocusMinutes
        _section = State(initialValue: initialSection)
        var descriptor = FetchDescriptor<PomodoroSession>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = 24
        _recentSessions = Query(descriptor)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            durationBar
            if section == .duration {
                customDurationEditor
            }
            profileSelectorRow
            if section == .profiles {
                profilesPanel
            }
            attributionSection
            if section == .tasks {
                tasksPanel
            }
        }
        .font(.subheadline)
        .onChange(of: draft.title) { _, _ in
            if pinError != nil { pinError = nil }
        }
    }

    // MARK: - Duration Presets & Custom Editor

    @ViewBuilder
    private var durationBar: some View {
        let useGrid = dynamicTypeSize.isAccessibilitySize || presetValues.count > 4
        if useGrid {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 96 : 62), spacing: 6)],
                spacing: 6
            ) {
                ForEach(presetValues, id: \.self) { value in
                    durationPresetButton(value)
                }
                customDurationButton(compactIconOnly: false)
            }
        } else {
            HStack(spacing: 6) {
                ForEach(presetValues, id: \.self) { value in
                    durationPresetButton(value)
                }
                customDurationButton(compactIconOnly: !isCustomDurationActive)
            }
        }
    }

    private func durationPresetButton(_ value: Int) -> some View {
        let isSelected = draft.profileID == nil && draft.minutes == value
        return Button {
            draft.minutes = value
            draft.profileID = nil
            if section == .duration { section = nil }
        } label: {
            Text("\(value) min")
                .font(.caption.weight(isSelected ? .semibold : .medium).monospacedDigit())
                .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity, minHeight: 28)
                .padding(.horizontal, 6)
                .background(
                    isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                )
                .overlay {
                    if !isSelected {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.1 : 0.75)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(value) minutes")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func customDurationButton(compactIconOnly: Bool) -> some View {
        let isSelected = isCustomDurationActive
        return Button {
            if section == .duration {
                section = nil
            } else {
                durationText = String(draft.minutes)
                section = .duration
                durationFocused = true
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "slider.horizontal.3")
                    .font(.caption2.weight(.semibold))
                if isSelected {
                    Text("\(draft.minutes) min")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .lineLimit(1)
                } else if !compactIconOnly {
                    Text("Durée personnalisée")
                        .font(.caption.weight(.medium))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textSecondary)
            .padding(.horizontal, isSelected || !compactIconOnly ? 10 : 9)
            .frame(minWidth: 32, minHeight: 28)
            .frame(maxWidth: compactIconOnly ? nil : .infinity)
            .background(
                isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfaceSecondary,
                in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
            )
            .overlay {
                if section == .duration && !isSelected {
                    RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                        .strokeBorder(palette.selectionBorder, lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
        .help("Durée personnalisée")
        .accessibilityLabel("Durée personnalisée")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var customDurationEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Durée en minutes", text: $durationText)
                .textFieldStyle(.roundedBorder)
                .focused($durationFocused)
                .onSubmit(applyDuration)
            Text("Saisis une durée de 1 à 180 minutes.")
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button("Annuler") { section = nil }
                    .buttonStyle(MacSecondaryControlButtonStyle())
                Spacer()
                Button("Appliquer", action: applyDuration)
                    .buttonStyle(MacSecondaryControlButtonStyle(role: .focus))
                    .disabled(AevoraDurationInput.validatedMinutes(from: durationText) == nil)
            }
        }
        .padding(10)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.borderSubtle, lineWidth: 0.75)
        }
    }

    // MARK: - Profile Selector

    private var profileSelectorRow: some View {
        Button {
            section = section == .profiles ? nil : .profiles
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "slider.horizontal.3")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(selectedProfile != nil ? palette.symbolColor(for: .focus) : palette.textSecondary)
                    .accessibilityHidden(true)
                if let profile = selectedProfile {
                    if profile.id == preferredProfileID {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(palette.statusText(for: .attention))
                            .accessibilityHidden(true)
                    }
                    Text(verbatim: profile.name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                } else if draft.profileID != nil {
                    Text("Profils de session")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                    Spacer(minLength: 4)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(palette.statusText(for: .attention))
                } else {
                    Text("Profil")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Spacer(minLength: 4)
                    Text("Sans profil")
                        .font(.caption)
                        .foregroundStyle(palette.textTertiary)
                }
                Image(systemName: section == .profiles ? "chevron.up" : "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                section == .profiles ? palette.selectionFill : palette.surfacePrimary,
                in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                    .strokeBorder(section == .profiles ? palette.selectionBorder : palette.border,
                                  lineWidth: palette.increasedContrast ? 1.1 : 0.75)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Profils de session")
    }

    private var profilesPanel: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button {
                draft.profileID = nil
                section = nil
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark")
                        .font(.caption2.weight(.semibold))
                        .opacity(draft.profileID == nil ? 1 : 0)
                    Text("Sans profil")
                        .font(.caption)
                    Spacer()
                }
                .foregroundStyle(draft.profileID == nil ? palette.selectionForeground : palette.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            ForEach(profiles) { profile in
                let isSelected = profile.id == draft.profileID
                Button {
                    draft.profileID = profile.id
                    draft.minutes = profile.focusMinutes
                    section = nil
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(palette.selectionForeground)
                            .opacity(isSelected ? 1 : 0)
                        Text(verbatim: profile.name)
                            .font(.caption.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(2)
                        if profile.id == preferredProfileID {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(palette.statusText(for: .attention))
                        }
                        Spacer(minLength: 4)
                        Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        isSelected ? palette.selectionFill : Color.clear,
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.1 : 0.75)
        }
    }

    // MARK: - Free Title, Attribution & Quick Actions

    private var attributionSection: some View {
        let normalizedTitle = TitleValidation.normalize(draft.title)
        let isPinned = !normalizedTitle.isEmpty && TaskSuggestions.contains(normalizedTitle, in: pinnedTitles)
        let combinedSuggestions = TaskSuggestions.uniqueTitles(pinnedTitles + recentTitles, limit: 28)
        let inlineSuggestions = TaskSuggestions.uniqueTitles(
            (pinnedTitles.prefix(2) + recentTitles.filter { !TaskSuggestions.contains($0, in: pinnedTitles) }.prefix(2))
                .map { $0 },
            limit: 3
        ).filter { TaskSuggestions.titleKey($0) != TaskSuggestions.titleKey(draft.title) }

        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Titre libre")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer(minLength: 4)
                if draft.hasPreparationOverride {
                    Button("Effacer") {
                        draft.reset(minutes: defaultFocusMinutes)
                        section = nil
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                    .buttonStyle(.plain)
                    .accessibilityLabel("Réinitialiser la préparation")
                }
            }

            if selectedTask != nil || selectedProject != nil {
                HStack(spacing: 6) {
                    Image(systemName: selectedTask != nil ? "checklist" : "folder.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.symbolColor(for: .focus))
                    Group {
                        if let selectedTask, let selectedProject {
                            Text(verbatim: "\(selectedTask.title) · \(selectedProject.name)")
                        } else if let selectedTask {
                            Text(verbatim: selectedTask.title)
                        } else if let selectedProject {
                            Text(verbatim: selectedProject.name)
                        }
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.selectionForeground)
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    Button {
                        if draft.taskID != nil {
                            draft.taskID = nil
                        } else {
                            draft.projectID = nil
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(palette.selectionForeground)
                            .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Détacher de la file")
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(palette.selectionFill, in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                        .strokeBorder(palette.selectionBorder, lineWidth: 0.75)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: selectedTask != nil ? "checklist" : (selectedProject != nil ? "folder" : "pencil.line"))
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
                    .accessibilityHidden(true)
                TextField("Sur quoi veux-tu te concentrer ?", text: Binding(
                    get: { draft.title },
                    set: {
                        draft.title = $0
                        draft.taskID = nil
                    }
                ))
                .font(.subheadline)
                .foregroundStyle(palette.textPrimary)
                .textFieldStyle(.plain)
                .accessibilityLabel("Titre libre")

                if !normalizedTitle.isEmpty {
                    Button {
                        togglePin(title: normalizedTitle)
                    } label: {
                        Image(systemName: isPinned ? "pin.fill" : "pin")
                            .font(.caption)
                            .foregroundStyle(isPinned ? palette.symbolColor(for: .focus) : palette.textTertiary)
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPinned ? "Désépingler la tâche" : "Épingler la tâche")
                }

                if !draft.title.isEmpty {
                    Button {
                        draft.title = ""
                        draft.taskID = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Effacer")
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                    .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.1 : 0.75)
            }

            if let freeTitleValidationError {
                AevoraErrorBanner(message: freeTitleValidationError)
            }
            if let pinError {
                AevoraErrorBanner(message: pinError)
            }

            HStack(spacing: 6) {
                Button {
                    section = section == .tasks ? nil : .tasks
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "checklist")
                            .font(.caption2.weight(.semibold))
                        Text("Tâches")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                        if !tasks.isEmpty {
                            Text("\(tasks.count)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }
                        Spacer(minLength: 2)
                        Image(systemName: section == .tasks ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(palette.textTertiary)
                    }
                    .foregroundStyle(section == .tasks ? palette.selectionForeground : palette.textPrimary)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 28)
                    .frame(maxWidth: .infinity)
                    .background(
                        section == .tasks ? palette.selectionFill : palette.surfacePrimary,
                        in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(section == .tasks ? palette.selectionBorder : palette.border, lineWidth: 0.75)
                    }
                }
                .buttonStyle(.plain)

                if !projects.isEmpty {
                    Menu {
                        Button("Sans projet") {
                            draft.projectID = nil
                            if selectedTask?.projectID != nil { draft.taskID = nil }
                        }
                        Divider()
                        ForEach(projects) { project in
                            Button {
                                draft.projectID = project.id
                                if let task = selectedTask, task.projectID != project.id {
                                    draft.taskID = nil
                                }
                            } label: {
                                if selectedProject?.id == project.id {
                                    Label(project.name, systemImage: "checkmark")
                                } else {
                                    Text(verbatim: project.name)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "folder")
                                .font(.caption2.weight(.semibold))
                            Text(verbatim: selectedProject?.name ?? String(localized: "Projet", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(selectedProject != nil ? palette.selectionForeground : palette.textPrimary)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 28)
                        .background(
                            selectedProject != nil ? palette.selectionFill : palette.surfacePrimary,
                            in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                .strokeBorder(selectedProject != nil ? palette.selectionBorder : palette.border, lineWidth: 0.75)
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize(horizontal: true, vertical: false)
                }

                if !combinedSuggestions.isEmpty {
                    Menu {
                        if !pinnedTitles.isEmpty {
                            SwiftUI.Section("Épinglées") {
                                ForEach(pinnedTitles, id: \.self) { value in
                                    Button(value) {
                                        draft.title = value
                                        draft.taskID = nil
                                    }
                                }
                            }
                        }
                        let nonPinnedRecents = recentTitles.filter { !TaskSuggestions.contains($0, in: pinnedTitles) }
                        if !nonPinnedRecents.isEmpty {
                            SwiftUI.Section("Récentes") {
                                ForEach(nonPinnedRecents, id: \.self) { value in
                                    Button(value) {
                                        draft.title = value
                                        draft.taskID = nil
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.caption2.weight(.semibold))
                            Text("À reprendre")
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 28)
                        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: 0.75)
                        }
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize(horizontal: true, vertical: false)
                }
            }

            if section == nil && !inlineSuggestions.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(inlineSuggestions, id: \.self) { item in
                        let itemPinned = TaskSuggestions.contains(item, in: pinnedTitles)
                        Button {
                            draft.title = item
                            draft.taskID = nil
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: itemPinned ? "pin.fill" : "clock")
                                    .font(.system(size: 10))
                                    .foregroundStyle(itemPinned ? palette.symbolColor(for: .focus) : palette.textTertiary)
                                Text(verbatim: item)
                                    .font(.caption)
                                    .foregroundStyle(itemPinned ? palette.textPrimary : palette.textSecondary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Searchable Tasks Panel

    private var tasksPanel: some View {
        let filteredTasks = tasks.filter { task in
            let matchesProject = projectFilterID == nil || task.projectID == projectFilterID
            guard matchesProject else { return false }
            if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
            return task.title.localizedStandardContains(search)
                || projects.first(where: { $0.id == task.projectID })?.name.localizedStandardContains(search) == true
        }

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
                TextField("Rechercher", text: $search)
                    .font(.caption)
                    .textFieldStyle(.plain)
                if !search.isEmpty {
                    Button { search = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous))

            if !projects.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        projectFilterChip(title: String(localized: "Tous", bundle: Bundle.aevoraLocalized(for: locale), locale: locale), id: nil)
                        ForEach(projects) { project in
                            projectFilterChip(title: project.name, id: project.id)
                        }
                    }
                }
            }

            if draft.taskID != nil || !draft.title.isEmpty {
                Button {
                    draft.taskID = nil
                    draft.title = ""
                    section = nil
                } label: {
                    Text("Sans tâche")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if filteredTasks.isEmpty {
                Text("Aucune tâche correspondante")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
            } else {
                ForEach(filteredTasks.prefix(12)) { task in
                    let isSelected = draft.taskID == task.id
                    Button {
                        draft.taskID = task.id
                        draft.projectID = task.projectID
                        draft.title = task.title
                        section = nil
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.caption)
                                .foregroundStyle(isSelected ? palette.selectionForeground : palette.textTertiary)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(verbatim: task.title)
                                    .font(.caption.weight(isSelected ? .semibold : .regular))
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(2)
                                if let project = projects.first(where: { $0.id == task.projectID }) {
                                    Text(verbatim: project.name)
                                        .font(.caption2)
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                            Spacer(minLength: 4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            isSelected ? palette.selectionFill : Color.clear,
                            in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(8)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.1 : 0.75)
        }
    }

    private func projectFilterChip(title: String, id: UUID?) -> some View {
        let selected = projectFilterID == id
        return Button {
            projectFilterID = selected && id != nil ? nil : id
        } label: {
            Text(verbatim: title)
                .font(.caption2.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? palette.selectionForeground : palette.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    selected ? palette.selectionFill : palette.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func togglePin(title: String) {
        do {
            let updated = try TaskSuggestions.togglePin(title, in: pinnedTitles)
            storedPins = try JSONEncoder().encode(TaskSuggestions.uniqueTitles(updated, limit: 20))
            pinError = nil
        } catch let issue as TitleValidation.Issue {
            pinError = issue.localizedDescription
        } catch {
            pinError = String(
                localized: "Impossible d’épingler la tâche.",
                bundle: Bundle.aevoraLocalized(for: locale),
                locale: locale
            )
        }
    }

    private func applyDuration() {
        guard let value = AevoraDurationInput.validatedMinutes(from: durationText) else { return }
        draft.minutes = value
        draft.profileID = nil
        section = nil
    }
}
#endif
