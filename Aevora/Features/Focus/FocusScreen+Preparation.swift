import SwiftUI
import SwiftData

extension FocusScreen {
    private var preparation: some View {
        preparationView(isDesktopPanel: false)
    }

    func preparationView(isDesktopPanel: Bool, includesDurationPresets: Bool = true) -> some View {
        let presets = DurationPresets.read(durationPresets)
        return VStack(alignment: .leading, spacing: isDesktopPanel ? 18 : AevoraSpacing.lg) {
            if WorkspaceStore.supported(in: modelContext) {
                ActivitySuggestionsView(title: $taskName, onChoose: { selectedTaskID = "" })
            }

            if isDesktopPanel {
                HStack {
                    AevoraSectionHeader(title: "Préparation")
                    Spacer(minLength: AevoraSpacing.xs)
                    Text("\(focusMinutes) min")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.statusText(for: .focus))
                }
            }

            if showDurationPresets && includesDurationPresets {
                if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Durée (1–180 min)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text("Pivot 60 min")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                        if presets.count <= 5 {
                            HStack(spacing: 5) {
                                ForEach(presets, id: \.self) { value in
                                    desktopPresetTile(value)
                                }
                            }
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 5) {
                                ForEach(presets, id: \.self) { value in
                                    desktopPresetTile(value)
                                }
                            }
                        }
                    }
                    .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
                } else {
                    let chipMinWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 110 : 72
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: chipMinWidth))], spacing: AevoraSpacing.xs) {
                        ForEach(presets, id: \.self) { value in
                            let isSelected = focusMinutes == value
                            let label = Text("\(value) min")
                                .font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
                                .padding(.horizontal, AevoraSpacing.xs)
                                .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? AevoraSpacing.xs : 0)
                                .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)
                                .foregroundStyle(isSelected ? palette.selectionForeground : palette.textPrimary)

                            Button { focusMinutes = value } label: {
                                if dynamicTypeSize.isAccessibilitySize {
                                    label
                                        .background(
                                            isSelected ? palette.selectionFill : palette.surfacePrimary,
                                            in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                        )
                                        .overlay {
                                            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                                .strokeBorder(
                                                    isSelected ? palette.selectionBorder : palette.borderSubtle,
                                                    lineWidth: isSelected ? 1.25 : 0.85
                                                )
                                        }
                                } else {
                                    label
                                        .background(
                                            isSelected ? palette.selectionFill : palette.surfacePrimary,
                                            in: Capsule()
                                        )
                                        .overlay {
                                            Capsule()
                                                .strokeBorder(
                                                    isSelected ? palette.selectionBorder : palette.borderSubtle,
                                                    lineWidth: isSelected ? 1.25 : 0.85
                                                )
                                        }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                    .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
                }
            }

            if isDesktopPanel {
                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)
            }

            if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Profil actif")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Spacer(minLength: AevoraSpacing.xs)
                        Text("\(breakMinutes) min")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(palette.textTertiary)
                        Button("Gérer") { showProfiles = true }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .focus))
                    }

                    VStack(spacing: 5) {
                        ForEach(profiles.prefix(4)) { profile in
                            let isSelected = activeMatchingProfile?.id == profile.id
                            let isPreferred = profile.id == preferredProfileID
                            Button {
                                onSelectProfile(profile)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isPreferred ? "star.fill" : "slider.horizontal.3")
                                        .font(.caption2)
                                        .foregroundStyle(isPreferred ? palette.symbolColor(for: .attention) : (isSelected ? palette.statusText(for: .focus) : palette.textTertiary))
                                        .frame(width: 14)
                                    Text(profile.name)
                                        .font(.caption.weight(isSelected ? .semibold : .regular))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text("\(profile.focusMinutes)/\(profile.breakMinutes) min")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textSecondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(
                                    isSelected ? palette.selectionFill : palette.surfaceSecondary,
                                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                )
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                            .strokeBorder(palette.selectionBorder, lineWidth: 0.9)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }

                    if profiles.count > 4 {
                        Menu {
                            ForEach(profiles) { profile in
                                Button("\(profile.id == preferredProfileID ? "★ " : "")\(profile.name) · \(profile.focusMinutes)/\(profile.breakMinutes) min") {
                                    onSelectProfile(profile)
                                }
                            }
                            Divider()
                            Button("Gérer les profils") { showProfiles = true }
                        } label: {
                            Label("Profils et pause", systemImage: "ellipsis.circle")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)
            }

            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                let isAXMobileSheet = !isDesktopPanel && dynamicTypeSize.isAccessibilitySize
                let headerTools = HStack(spacing: AevoraSpacing.xs) {
                    if isDesktopPanel && !selectedTaskID.isEmpty {
                        Button("Détacher") { selectedTaskID = "" }
                            .buttonStyle(.plain)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                    }
                    if showFocusTips {
                        Button {
                            showFocusGuidance = true
                        } label: {
                            Image(systemName: "info.circle")
                                .foregroundStyle(palette.textSecondary)
                                .frame(minWidth: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget,
                                       minHeight: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Bien démarrer")
                        .popover(isPresented: $showFocusGuidance) {
                            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                                Text("Choisis une durée, nomme ta tâche et accorde-lui toute ton attention.")
                                    .font(.body)
                                    .foregroundStyle(palette.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Button("Ouvrir le guide complet") {
                                    showFocusGuidance = false
                                    showOnboardingGuide = true
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                                .buttonStyle(.plain)
                            }
                            .padding(AevoraSpacing.xl)
                            .frame(idealWidth: 280, maxWidth: 320)
                            .presentationCompactAdaptation(.popover)
                        }
                    }
                    Menu {
                        Button("Choisir dans ma file", systemImage: "checklist") {
                            showsMobilePreparation = false
                            onOpenTasks()
                        }
                        if !selectedTaskID.isEmpty {
                            Button("Détacher de la file") { selectedTaskID = "" }
                        }
                        if !taskName.isEmpty || !selectedTaskID.isEmpty {
                            Button("Effacer le brouillon", role: .destructive) { clearDraftAndSelection() }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .foregroundStyle(palette.textSecondary)
                            .frame(minWidth: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget,
                                   minHeight: isDesktopPanel ? 26 : AevoraPlatformMetrics.minimumHitTarget)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Toutes les tâches")
                }

                if isAXMobileSheet {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tâche")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        headerTools
                    }
                } else {
                    HStack(spacing: AevoraSpacing.xs) {
                        if isDesktopPanel {
                            Text("Tâche liée & file")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                        } else {
                            Label("Tâche", systemImage: "pencil.line")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                        }
                        Spacer(minLength: AevoraSpacing.xs)
                        headerTools
                    }
                }

                HStack(spacing: 6) {
                    if isDesktopPanel {
                        Image(systemName: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(palette.textTertiary)
                            .accessibilityHidden(true)
                    }
                    TextField("Sur quoi souhaites-tu avancer ?", text: $taskName, axis: .vertical)
                        .font(isDesktopPanel ? .subheadline : .body)
                        .foregroundStyle(palette.textPrimary)
                        .accessibilityLabel("Tâche")
                        .focused($isTaskFocused)
                        .submitLabel(.done)
                        .onSubmit { isTaskFocused = false }
                        .textFieldStyle(.plain)
                        .id("focusTaskField")
                    if !taskName.isEmpty {
                        Button {
                            clearDraftAndSelection()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .frame(
                            minWidth: isDesktopPanel ? nil : AevoraPlatformMetrics.minimumHitTarget,
                            minHeight: isDesktopPanel ? nil : AevoraPlatformMetrics.minimumHitTarget
                        )
                        .contentShape(Rectangle())
                        .accessibilityLabel("Effacer le brouillon")
                    }
                }
                .padding(isDesktopPanel ? 9 : 0)
                .padding(.bottom, isDesktopPanel ? 0 : AevoraSpacing.xs)
                .background(
                    isDesktopPanel ? palette.surfaceSecondary : Color.clear,
                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                )
                .overlay {
                    if isDesktopPanel {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(isTaskFocused ? palette.focusRing : palette.borderSubtle, lineWidth: isTaskFocused ? 1.1 : 0.6)
                    }
                }

                if let taskTitleValidationError {
                    AevoraErrorBanner(message: taskTitleValidationError)
                }

                if isDesktopPanel && !dynamicTypeSize.isAccessibilitySize {
                    if !filteredDesktopTasks.isEmpty {
                        VStack(spacing: 4) {
                            ForEach(filteredDesktopTasks) { task in
                                let isSelected = selectedTask?.id == task.id
                                let project = projects.first(where: { $0.id == task.projectID })
                                Button {
                                    selectTask(task)
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: isSelected ? "record.circle.fill" : "circle")
                                            .font(.caption)
                                            .foregroundStyle(isSelected ? palette.symbolColor(for: .focus) : palette.textTertiary)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(task.title)
                                                .font(.caption.weight(isSelected ? .semibold : .regular))
                                                .foregroundStyle(palette.textPrimary)
                                                .lineLimit(1)
                                            Group {
                                                if let project {
                                                    Text(verbatim: project.name)
                                                } else {
                                                    Text("Sans projet")
                                                }
                                            }
                                            .font(.caption2)
                                            .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                                            .lineLimit(1)
                                        }
                                        Spacer(minLength: 4)
                                        if task.estimatedSessions > 0 {
                                            Text(verbatim: "\(task.estimatedSessions)")
                                                .font(.caption2.monospacedDigit())
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 7)
                                    .background(
                                        isSelected ? palette.selectionFill : Color.clear,
                                        in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                    )
                                    .overlay {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                                                .strokeBorder(palette.selectionBorder, lineWidth: 0.9)
                                        }
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(isSelected ? .isSelected : [])
                            }
                        }
                    } else if !trimmedDraftTitle.isEmpty && selectedTask == nil {
                        Label("Titre libre", systemImage: "text.cursor")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                    }
                }

                RecentTasksView(taskName: $taskName)

                if !isDesktopPanel || dynamicTypeSize.isAccessibilitySize {
                    Divider()
                        .overlay(palette.separator)
                    Menu {
                        if let preferred = profiles.first(where: { $0.id == preferredProfileID }) {
                            Button("Appliquer \(preferred.localizedName(locale: locale, storedData: storedProfiles))") { onSelectProfile(preferred) }
                        }
                        ForEach(profiles) { profile in
                            Button("\(profile.id == preferredProfileID ? "★ " : "")\(profile.localizedName(locale: locale, storedData: storedProfiles)) · \(profile.focusMinutes)/\(profile.breakMinutes) min") {
                                onSelectProfile(profile)
                            }
                        }
                        Divider()
                        Button("Gérer les profils") { showProfiles = true }
                    } label: {
                        Group {
                            if dynamicTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Profils et pause")
                                        .fontWeight(.medium)
                                        .foregroundStyle(palette.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text("\(breakMinutes) min")
                                        .foregroundStyle(palette.textSecondary)
                                }
                            } else {
                                HStack(spacing: AevoraSpacing.sm) {
                                    Image(systemName: "slider.horizontal.3")
                                        .foregroundStyle(palette.textSecondary)
                                    Text("Profils et pause")
                                        .fontWeight(.medium)
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                    Spacer(minLength: AevoraSpacing.xxs)
                                    Text("\(breakMinutes) min")
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                        }
                        .font(.subheadline)
                        .padding(.vertical, AevoraSpacing.xs)
                        .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minimumHitTarget, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(isDesktopPanel ? 0 : (dynamicTypeSize.isAccessibilitySize ? AevoraSpacing.sm : AevoraPlatformMetrics.cardPadding))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isDesktopPanel ? Color.clear : palette.surfacePrimary,
                in: RoundedRectangle(cornerRadius: AevoraRadius.prominentCard, style: .continuous)
            )
            .overlay {
                if !isDesktopPanel {
                    RoundedRectangle(cornerRadius: AevoraRadius.prominentCard, style: .continuous)
                        .strokeBorder(
                            palette.increasedContrast ? palette.border : palette.borderSubtle,
                            lineWidth: palette.increasedContrast ? 1.25 : 0.85
                        )
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func desktopPresetTile(_ value: Int) -> some View {
        let isSelected = focusMinutes == value
        return Button {
            focusMinutes = value
        } label: {
            Text("\(value) min")
                .font(.caption2.weight(isSelected ? .semibold : .medium).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textPrimary)
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(
                    isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfaceSecondary,
                    in: RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                )
                .overlay {
                    if !isSelected {
                        RoundedRectangle(cornerRadius: AevoraRadius.field, style: .continuous)
                            .strokeBorder(palette.borderSubtle, lineWidth: 0.6)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
