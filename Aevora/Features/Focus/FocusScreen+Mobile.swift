import SwiftUI
import SwiftData

extension FocusScreen {
    #if !os(macOS)
    private var showsMobileActiveMetaRow: Bool {
        guard isIntervalStarted && !hasPendingCompletion else { return false }
        if !isBreak { return true }
        return !isImmersed && ((deadline != nil && isRunning) || isPaused)
    }

    var mobileWorkspace: some View {
        GeometryReader { geometry in
            let isAXLinearDial = dynamicTypeSize >= .accessibility3
            let usesCompactTimer = geometry.size.height > 10 && geometry.size.height < 430
            let isLandscapeNow = usesCompactTimer && geometry.size.width > geometry.size.height && !dynamicTypeSize.isAccessibilitySize
            let hasStackedBottomControls = presentation.primaryAction != nil && presentation.canAbandonOrFinish
            let measuredControlsHeight = hasStackedBottomControls ? mobileStackedControlsHeight : mobileSingleControlHeight
            let fallbackControlsHeight: CGFloat = isTaskFocused ? 0 : (hasStackedBottomControls ? 130 : 74)
            let effectiveControlsHeight: CGFloat = isTaskFocused
                ? 0
                : (measuredControlsHeight > 0 ? measuredControlsHeight : fallbackControlsHeight)
            let availableViewportHeight = max(0, geometry.size.height - effectiveControlsHeight)
            let hasCompletionBanner = !isImmersed && isBreak && !hasPendingCompletion && completion != nil
            let hasCycleSection = !isImmersed && cycle != nil
            let isSmallHeight = availableViewportHeight > 10 && availableViewportHeight < 520
            let isTightLayout = availableViewportHeight > 10 && (
                availableViewportHeight < 540
                || (hasCompletionBanner && availableViewportHeight < 620)
                || (hasCycleSection && availableViewportHeight < 600)
            )
            let stackSpacing: CGFloat = isImmersed
                ? (isSmallHeight ? AevoraSpacing.lg : AevoraSpacing.xl + 4)
                : (isTightLayout ? AevoraSpacing.sm : AevoraSpacing.md)
            let verticalPadding: CGFloat = isTightLayout ? AevoraSpacing.xs : (isSmallHeight ? AevoraSpacing.sm : AevoraSpacing.md)
            let availableWidth = max(200, geometry.size.width - 48)
            let referenceHeight = availableViewportHeight > 10 ? availableViewportHeight : geometry.size.height
            let rawDialTarget: CGFloat = {
                if isImmersed {
                    return min(308, max(204, referenceHeight * 0.56))
                }
                if isIntervalStarted {
                    if hasPendingCompletion {
                        return min(244, max(180, referenceHeight - 280))
                    }
                    if hasCompletionBanner && hasCycleSection {
                        return min(220, max(172, referenceHeight * 0.34))
                    }
                    if hasCompletionBanner {
                        let cardReserve: CGFloat = (!isRunning && !isPaused) ? 325 : 270
                        return min(248, max(180, referenceHeight - cardReserve))
                    }
                    if hasCycleSection {
                        return min(244, max(180, referenceHeight * 0.42))
                    }
                    return min(274, max(192, referenceHeight * 0.48))
                }
                let readyReserve: CGFloat = (showDurationPresets ? 210 : 160) + (hasCycleSection ? 96 : 0)
                return min(260, max(184, referenceHeight - readyReserve))
            }()
            let dialSize = max(172, min(rawDialTarget, availableWidth))
            let requiresVerticalScroll: Bool = {
                guard geometry.size.height > 10 else { return false }
                if isAXLinearDial {
                    return mobileContentHeight == 0 || mobileContentHeight > availableViewportHeight + 1
                }
                return mobileContentHeight > availableViewportHeight + 1
            }()

            let usesPadWorkspace = keepsInlinePreparation
                || (geometry.size.width >= 760 && geometry.size.height >= 500 && !dynamicTypeSize.isAccessibilitySize)

            Group {
                if usesPadWorkspace {
                    padWorkspace(size: geometry.size)
                } else if isLandscapeNow {
                    mobileLandscapeBody(geometry: geometry)
                } else {
                    ScrollViewReader { scrollProxy in
                        ScrollView {
                            VStack(spacing: stackSpacing) {
                                sharedFocusAttention
                                if !usesCompactTimer { header }
                                if hasPendingCompletion {
                                    AevoraErrorBanner(
                                        message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                        role: .attention
                                    )
                                }
                                DurationDial(
                                    minutes: $focusMinutes,
                                    displayedSeconds: displayedSeconds,
                                    isAdjustable: presentation.isFocusDurationAdjustable,
                                    isBreak: isBreak,
                                    isIntervalStarted: isIntervalStarted,
                                    isPaused: isPaused,
                                    hasPendingCompletion: hasPendingCompletion,
                                    activeProgress: activeProgress,
                                    prominence: 1.15,
                                    compact: usesCompactTimer,
                                    liveTimer: liveTimer,
                                    breakMinutes: breakMinutes
                                )
                                .frame(
                                    width: isAXLinearDial || usesCompactTimer ? nil : dialSize,
                                    height: isAXLinearDial || usesCompactTimer ? nil : dialSize
                                )
                                .frame(maxWidth: isAXLinearDial ? .infinity : nil)

                                if showsMobileActiveMetaRow {
                                    activeMetaRow(includeExtendButton: true)
                                }
                                if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                    completionCard(completion, compactPadding: isTightLayout)
                                }
                                if !isIntervalStarted {
                                    if showDurationPresets {
                                        mobilePresetsGrid(availableWidth: geometry.size.width - (AevoraPlatformMetrics.contentHorizontalMargin * 2))
                                    }
                                    mobilePreparationSummaryCard
                                    if !onboardingGuideDismissed && showFocusTips && !usesCompactTimer && !dynamicTypeSize.isAccessibilitySize && !isTightLayout && !hasCycleSection && availableViewportHeight >= 565 {
                                        mobileOnboardingStrip
                                    }
                                }
                                if !isImmersed, let cycle {
                                    cycleProgress(cycle)
                                }
                            }
                            .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                            .padding(.vertical, verticalPadding)
                            .frame(maxWidth: 460)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                proxy.size.height
                            } action: { newHeight in
                                if abs(mobileContentHeight - newHeight) > 0.5 {
                                    mobileContentHeight = newHeight
                                }
                            }
                            .frame(minHeight: requiresVerticalScroll ? 0 : availableViewportHeight,
                                   alignment: isIntervalStarted ? .center : .top)
                            .frame(maxWidth: .infinity)
                            .id("focusTopAnchor")
                            .animation(stateAnimation, value: transitionToken)
                        }
                        .scrollDisabled(!requiresVerticalScroll)
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(requiresVerticalScroll ? .automatic : .hidden)
                        .clipped()
                        .scrollDismissesKeyboard(.interactively)
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            if !isTaskFocused {
                                controls(fullWidth: true)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .frame(maxWidth: 460)
                                    .frame(maxWidth: .infinity)
                                    .onGeometryChange(for: CGFloat.self) { proxy in
                                        proxy.size.height
                                    } action: { newHeight in
                                        guard newHeight > 0 else { return }
                                        if hasStackedBottomControls {
                                            if abs(mobileStackedControlsHeight - newHeight) > 0.5 {
                                                mobileStackedControlsHeight = newHeight
                                            }
                                        } else if abs(mobileSingleControlHeight - newHeight) > 0.5 {
                                            mobileSingleControlHeight = newHeight
                                        }
                                    }
                                    .background {
                                        if palette.reduceTransparency || palette.increasedContrast {
                                            palette.surfacePrimary
                                        } else {
                                            Rectangle().fill(.bar)
                                        }
                                    }
                                    .overlay(alignment: .top) {
                                        if palette.reduceTransparency || palette.increasedContrast {
                                            Rectangle()
                                                .fill(palette.borderSubtle)
                                                .frame(height: 0.75)
                                                .allowsHitTesting(false)
                                        }
                                    }
                                    .buttonBorderShape(.capsule)
                                    .animation(stateAnimation, value: transitionToken)
                            }
                        }
                        .onChange(of: requiresVerticalScroll) { _, needed in
                            if !needed {
                                scrollProxy.scrollTo("focusTopAnchor", anchor: .top)
                            }
                        }
                        .onChange(of: geometry.size.height) { _, _ in
                            if isTaskFocused { scrollProxy.scrollTo("focusTaskField", anchor: .bottom) }
                        }
                        .onChange(of: isTaskFocused) { _, focused in
                            if focused { scrollProxy.scrollTo("focusTaskField", anchor: .center) }
                        }
                    }
                }
            }
        }
    }

    /// One structural editor survives width and keyboard changes while its layout reflows.
    private func padWorkspace(size: CGSize) -> some View {
        let hasRemoteContext = CalendarCoordinator.shared.sharedFocus?.enabled == true
        let hasContext = (!isIntervalStarted && !showsMobilePreparation) || hasPendingCompletion || cycle != nil
            || (isBreak && completion != nil) || hasRemoteContext
        let isWide = size.width >= 760 && !dynamicTypeSize.isAccessibilitySize
        let isExpandedPad = size.width >= 960 && size.height >= 760 && !dynamicTypeSize.isAccessibilitySize
        let showsImmersedStage = isImmersed && !keepsInlinePreparation
        let showsContextPanel = hasContext && !showsImmersedStage
        let panelWidth: CGFloat = if isWide && showsContextPanel {
            isExpandedPad
                ? min(420, max(350, size.width * 0.37))
                : min(380, max(310, size.width * 0.38))
        } else {
            0
        }
        let horizontalOverhead: CGFloat = (isWide && showsContextPanel) ? 96 : 80
        let standardDialCap: CGFloat = isExpandedPad
            ? (showsContextPanel ? 420 : 450)
            : (isWide ? 390 : 360)
        let immersedDialCap: CGFloat = isExpandedPad ? 460 : 420
        let diameter: CGFloat = showsImmersedStage
            ? min(immersedDialCap, max(200, min(size.width - 120, size.height - 290)))
            : min(standardDialCap, max(172, min(size.width - panelWidth - horizontalOverhead, size.height - 230)))
        let dialProminence: Double = showsImmersedStage
            ? (isExpandedPad ? 1.7 : 1.55)
            : (isExpandedPad ? 1.5 : (isWide ? 1.4 : 1.3))
        let primaryColumnMaxWidth: CGFloat = showsImmersedStage ? (isExpandedPad ? 680 : 640) : (isExpandedPad ? 560 : 480)
        let layout = isWide && showsContextPanel
            ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
            : AnyLayout(VStackLayout(spacing: AevoraSpacing.lg))
        let needsScroll = padContentHeight > size.height + 1
        return ScrollViewReader { proxy in
            ScrollView {
                layout {
                    VStack(spacing: showsImmersedStage ? 18 : AevoraSpacing.lg) {
                        if !showsImmersedStage {
                            sharedFocusAttention
                        }
                        if showsImmersedStage {
                            HStack {
                                statusPill
                                Spacer(minLength: AevoraSpacing.sm)
                                Button {
                                    immersionOverride = false
                                } label: {
                                    Label("Quitter l’immersion", systemImage: "arrow.down.right.and.arrow.up.left")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(palette.textPrimary)
                                        .padding(.horizontal, 13)
                                        .padding(.vertical, 7)
                                        .aevoraFloatingChrome(in: Capsule())
                                }
                                .buttonStyle(.plain)
                                #if os(iOS)
                                .hoverEffect(.highlight)
                                #endif
                            }
                            Spacer(minLength: 0)
                        }
                        header
                        DurationDial(
                            minutes: $focusMinutes,
                            displayedSeconds: displayedSeconds,
                            isAdjustable: presentation.isFocusDurationAdjustable,
                            isBreak: isBreak,
                            isIntervalStarted: isIntervalStarted,
                            isPaused: isPaused,
                            hasPendingCompletion: hasPendingCompletion,
                            activeProgress: activeProgress,
                            prominence: dialProminence,
                            liveTimer: liveTimer,
                            breakMinutes: breakMinutes
                        )
                        .frame(width: dynamicTypeSize >= .accessibility3 ? nil : diameter,
                               height: dynamicTypeSize >= .accessibility3 ? nil : diameter)
                        if isIntervalStarted && !hasPendingCompletion {
                            activeMetaRow(includeExtendButton: false)
                        }
                        controls(fullWidth: !isWide, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                        if showsImmersedStage {
                            Spacer(minLength: 0)
                            Text("Échap pour quitter l’immersion")
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        } else {
                            padKeyboardHints
                        }
                    }
                    .frame(maxWidth: primaryColumnMaxWidth)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: showsImmersedStage ? max(0, size.height - 32) : nil)
                    .padding(.vertical, AevoraSpacing.sm)

                    if showsContextPanel {
                        VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                            if hasPendingCompletion {
                                AevoraErrorBanner(
                                    message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                    role: .attention
                                )
                            } else if !isIntervalStarted {
                                AevoraSectionHeader(title: "Préparation")
                                preparationView(isDesktopPanel: false)
                                onboardingBannerCard
                            } else if isBreak, let completion {
                                completionCard(completion)
                            }
                            if let cycle { cycleProgress(cycle) }
                            sessionNotesCard
                        }
                        .padding(AevoraSpacing.lg)
                        .frame(width: isWide ? panelWidth : nil)
                        .frame(maxWidth: isWide ? nil : .infinity)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
                    }
                }
                .padding(.horizontal, AevoraSpacing.xl)
                .padding(.vertical, AevoraSpacing.md)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { padContentHeight = $0 }
                .frame(minHeight: isTaskFocused ? nil : max(0, size.height),
                       alignment: needsScroll ? .top : .center)
                .id("padFocusTop")
            }
            .scrollDisabled(!needsScroll && !isTaskFocused)
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: size) { _, _ in
                if isTaskFocused { proxy.scrollTo("focusTaskField", anchor: .center) }
            }
            .onChange(of: isTaskFocused) { _, focused in
                if focused { proxy.scrollTo("focusTaskField", anchor: .center) }
            }
            .onChange(of: needsScroll) { _, needed in
                if !needed && !isTaskFocused { proxy.scrollTo("padFocusTop", anchor: .top) }
            }
        }
    }

    @ViewBuilder
    private var padKeyboardHints: some View {
        if !hasPendingCompletion {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AevoraSpacing.md) {
                    Label { Text(actionTitle) } icon: { Text(verbatim: "⌘↩") }
                    if presentation.canAbandonOrFinish {
                        Label { Text("Terminer") } icon: { Text(verbatim: "⌘R") }
                    } else if presentation.isFocusDurationAdjustable {
                        Label { Text("Durée") } icon: { Text(verbatim: "↑/↓") }
                    }
                }
                Label { Text(actionTitle) } icon: { Text(verbatim: "⌘↩") }
            }
            .font(.caption)
            .foregroundStyle(palette.textTertiary)
            .accessibilityElement(children: .combine)
        }
    }

    private func mobileLandscapeBody(geometry: GeometryProxy) -> some View {
        let trailingWidth = min(360, max(260, geometry.size.width * 0.43))
        let requiresLandscapeScroll = landscapeTrailingViewportHeight > 10
            && landscapeTrailingContentHeight > landscapeTrailingViewportHeight + 1
        return HStack(spacing: 0) {
            VStack(spacing: AevoraSpacing.sm) {
                sharedFocusAttention
                Spacer(minLength: 4)
                header
                DurationDial(
                    minutes: $focusMinutes,
                    displayedSeconds: displayedSeconds,
                    isAdjustable: presentation.isFocusDurationAdjustable,
                    isBreak: isBreak,
                    isIntervalStarted: isIntervalStarted,
                    isPaused: isPaused,
                    hasPendingCompletion: hasPendingCompletion,
                    activeProgress: activeProgress,
                    prominence: 1.0,
                    compact: true,
                    liveTimer: liveTimer,
                    breakMinutes: breakMinutes
                )
                if isIntervalStarted && !hasPendingCompletion {
                    LiveFocusProgressTrack(
                        liveTimer: liveTimer,
                        isRunning: isRunning,
                        breakMinutes: breakMinutes,
                        fallbackProgress: activeProgress,
                        role: semanticRole,
                        height: 6
                    )
                    .frame(maxWidth: 220)
                    if showsMobileActiveMetaRow {
                        activeMetaRow(includeExtendButton: false)
                    }
                }
                Spacer(minLength: 4)
            }
            .padding(.horizontal, AevoraSpacing.lg)
            .padding(.vertical, AevoraSpacing.sm)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Rectangle()
                .fill(palette.borderSubtle)
                .frame(width: 0.75)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ScrollViewReader { landscapeScrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                            if hasPendingCompletion {
                                AevoraErrorBanner(
                                    message: String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. Enregistre cette session avant d’en démarrer une autre.", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                    role: .attention
                                )
                            }
                            if !isIntervalStarted {
                                if showDurationPresets {
                                    mobilePresetsGrid(availableWidth: trailingWidth - (AevoraSpacing.md * 2))
                                }
                                mobilePreparationSummaryCard
                            } else if !isImmersed, isBreak, !hasPendingCompletion, let completion {
                                completionCard(completion, compactPadding: true)
                            }
                            if !isImmersed, let cycle {
                                cycleProgress(cycle)
                            }
                        }
                        .padding(.horizontal, AevoraSpacing.md)
                        .padding(.vertical, AevoraSpacing.sm)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { newHeight in
                            if abs(landscapeTrailingContentHeight - newHeight) > 0.5 {
                                landscapeTrailingContentHeight = newHeight
                            }
                        }
                        .id("focusLandscapeTopAnchor")
                    }
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        max(0, proxy.size.height - proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom)
                    } action: { newHeight in
                        if abs(landscapeTrailingViewportHeight - newHeight) > 0.5 {
                            landscapeTrailingViewportHeight = newHeight
                        }
                    }
                    .scrollDisabled(!requiresLandscapeScroll)
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollIndicators(requiresLandscapeScroll ? .automatic : .hidden)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: requiresLandscapeScroll) { _, needed in
                        if !needed {
                            landscapeScrollProxy.scrollTo("focusLandscapeTopAnchor", anchor: .top)
                        }
                    }
                }

                Rectangle()
                    .fill(palette.borderSubtle)
                    .frame(height: 0.75)
                    .allowsHitTesting(false)

                controls(fullWidth: true, includeExtendButton: isIntervalStarted && !hasPendingCompletion && !isBreak)
                    .padding(.horizontal, AevoraSpacing.md)
                    .padding(.vertical, AevoraSpacing.sm)
                    .background((palette.reduceTransparency || palette.increasedContrast) ? palette.surfacePrimary : palette.surfacePrimary.opacity(0.65))
            }
            .frame(width: trailingWidth)
            .background((palette.reduceTransparency || palette.increasedContrast) ? palette.surfaceSecondary : palette.surfaceSecondary.opacity(0.35))
        }
        .animation(stateAnimation, value: transitionToken)
    }

    @ViewBuilder
    private func mobilePresetsGrid(availableWidth: CGFloat) -> some View {
        let presets = DurationPresets.read(durationPresets)
        let usesSingleRow = !dynamicTypeSize.isAccessibilitySize && presets.count <= 4 && availableWidth >= 276
        let gridColumns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.adaptive(minimum: 120), spacing: 8)]
            : [GridItem(.adaptive(minimum: 74), spacing: 8)]

        Group {
            if usesSingleRow {
                HStack(spacing: availableWidth >= 300 ? 8 : 6) {
                    ForEach(presets, id: \.self) { value in
                        mobilePresetPill(value)
                    }
                }
            } else {
                LazyVGrid(columns: gridColumns, spacing: 8) {
                    ForEach(presets, id: \.self) { value in
                        mobilePresetPill(value)
                    }
                }
            }
        }
        .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: focusMinutes)
    }

    private func mobilePresetPill(_ value: Int) -> some View {
        let isSelected = focusMinutes == value
        let isAX = dynamicTypeSize.isAccessibilitySize
        let label = Text("\(value) min")
            .font(.subheadline.weight(isSelected ? .semibold : .medium).monospacedDigit())
            .lineLimit(isAX ? nil : 1)
            .minimumScaleFactor(isAX ? 1.0 : 0.78)
            .fixedSize(horizontal: false, vertical: isAX)
            .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textPrimary)
            .padding(.horizontal, isAX ? AevoraSpacing.sm : 6)
            .padding(.vertical, isAX ? AevoraSpacing.xs : 0)
            .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)

        return Button {
            focusMinutes = value
            commandHapticTick += 1
        } label: {
            if isAX {
                label
                    .background(
                        isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                        in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                    )
                    .overlay {
                        if !isSelected {
                            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: 0.85)
                        }
                    }
            } else {
                label
                    .background(
                        isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                        in: Capsule()
                    )
                    .overlay {
                        if !isSelected {
                            Capsule()
                                .strokeBorder(palette.border, lineWidth: 0.85)
                        }
                    }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    private var mobilePreparationSummaryCard: some View {
        let hasAttribution = selectedTask != nil || !trimmedDraftTitle.isEmpty
        let isAX = dynamicTypeSize.isAccessibilitySize
        let iconName = selectedTask != nil
            ? "checklist"
            : (!trimmedDraftTitle.isEmpty ? "text.cursor" : "slider.horizontal.3")

        return AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: isAX ? AevoraSpacing.sm : AevoraSpacing.sm) {
            HStack(spacing: AevoraSpacing.xs) {
                Button {
                    commandHapticTick += 1
                    showsMobilePreparation = true
                } label: {
                    HStack(spacing: AevoraSpacing.sm) {
                        if !isAX {
                            Image(systemName: iconName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.symbolColor(for: .focus))
                                .frame(width: 34, height: 34)
                                .background(palette.badgeFill(for: .focus), in: Circle())
                                .accessibilityHidden(true)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Group {
                                if let selectedTask {
                                    Text(verbatim: selectedTask.title)
                                } else if !trimmedDraftTitle.isEmpty {
                                    Text(verbatim: trimmedDraftTitle)
                                } else {
                                    Text("Préparation")
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(isAX ? nil : 2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)

                            VStack(alignment: .leading, spacing: 2) {
                                if selectedTask != nil {
                                    let subtitleContent = Group {
                                        if let project = selectedProject {
                                            Text(verbatim: project.name)
                                                .foregroundStyle(palette.statusText(for: .focus))
                                        } else {
                                            Text("Tâche liée")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                        }
                                    }
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            subtitleContent
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            subtitleContent.lineLimit(1)
                                            Text(verbatim: "·")
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                                Text(verbatim: "·")
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else if !trimmedDraftTitle.isEmpty {
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Titre libre")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            Text("Titre libre")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: "·")
                                            if let profile = activeMatchingProfile {
                                                Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                                Text(verbatim: "·")
                                            }
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else if let profile = activeMatchingProfile {
                                    if isAX {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Profil actif")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles))
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    } else {
                                        HStack(spacing: 4) {
                                            Text("Profil actif")
                                                .foregroundStyle(palette.statusText(for: .focus))
                                            Text(verbatim: "·")
                                            Text(verbatim: profile.localizedName(locale: locale, storedData: storedProfiles)).lineLimit(1)
                                            Text(verbatim: "·")
                                            Text("\(focusMinutes)/\(breakMinutes) min")
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                    }
                                } else {
                                    Text("\(focusMinutes) min de concentration · \(breakMinutes) min de pause")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(isAX ? nil : 1)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if !hasAttribution {
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.textTertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Préparation")

                if hasAttribution {
                    Button {
                        commandHapticTick += 1
                        clearDraftAndSelection()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.body)
                            .foregroundStyle(palette.textTertiary)
                            .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Effacer le brouillon")
                }
            }
        }
    }

    private var mobileOnboardingStrip: some View {
        HStack(spacing: AevoraSpacing.xs) {
            Button {
                commandHapticTick += 1
                showOnboardingGuide = true
            } label: {
                HStack(spacing: AevoraSpacing.xs) {
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.symbolColor(for: .focus))
                        .accessibilityHidden(true)
                    Text("Bien démarrer · Guide rapide")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text("Ouvrir")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.statusText(for: .focus))
                }
                .padding(.leading, AevoraSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                commandHapticTick += 1
                onboardingGuideDismissed = true
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                    .frame(width: AevoraPlatformMetrics.minimumHitTarget, height: AevoraPlatformMetrics.minimumHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ignorer le guide")
        }
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.borderSubtle, lineWidth: 0.75)
        }
    }
    #endif
}
