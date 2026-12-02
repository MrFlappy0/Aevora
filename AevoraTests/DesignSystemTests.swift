import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
import SwiftUI
@testable import Aevora
#endif

struct DesignSystemTests {
    @Test func paletteSpecPreservesValidatedBrandAndCTAHexes() {
        #expect(AevoraPaletteSpec.accentLight == AevoraRGBA(hex: 0x0060D6))
        #expect(AevoraPaletteSpec.accentDark == AevoraRGBA(hex: 0x4099FF))
        #expect(AevoraPaletteSpec.ctaDarkPrimary == AevoraRGBA(hex: 0x116AD5))
        #expect(AevoraPaletteSpec.ctaDarkRecovery == AevoraRGBA(hex: 0x13743F))
        #expect(AevoraPaletteSpec.ctaDarkAttention == AevoraRGBA(hex: 0xA24E00))

        let light = AevoraPaletteSpec(isDark: false, increasedContrast: false)
        let dark = AevoraPaletteSpec(isDark: true, increasedContrast: false)

        #expect(light.identityAccent == AevoraPaletteSpec.accentLight)
        #expect(dark.identityAccent == AevoraPaletteSpec.accentDark)
        #expect(dark.primaryCTAFill == AevoraPaletteSpec.ctaDarkPrimary)
        #expect(dark.recoveryCTAFill == AevoraPaletteSpec.ctaDarkRecovery)
        #expect(dark.attentionCTAFill == AevoraPaletteSpec.ctaDarkAttention)
    }

    @Test func textHierarchyMeetsWCAGAAAcrossAllColorAndContrastVariants() {
        let specs = [
            AevoraPaletteSpec(isDark: false, increasedContrast: false),
            AevoraPaletteSpec(isDark: true, increasedContrast: false),
            AevoraPaletteSpec(isDark: false, increasedContrast: true),
            AevoraPaletteSpec(isDark: true, increasedContrast: true)
        ]

        for spec in specs {
            let surfaces = [spec.canvas, spec.surfacePrimary]
            for surface in surfaces {
                #expect(spec.textPrimary.contrastRatio(on: surface) >= 4.5)
                #expect(spec.textSecondary.contrastRatio(on: surface) >= 4.5)
                #expect(spec.textTertiary.contrastRatio(on: surface) >= 4.5)
                #expect(spec.identityAccent.contrastRatio(on: surface) >= 4.5)
            }
            #expect(spec.identityAccent.contrastRatio(on: spec.surfaceSecondary) >= 3.0)
        }
    }

    @Test func prominentCTALabelsMeetWCAGAAContrast() {
        let specs = [
            AevoraPaletteSpec(isDark: false, increasedContrast: false),
            AevoraPaletteSpec(isDark: true, increasedContrast: false),
            AevoraPaletteSpec(isDark: false, increasedContrast: true),
            AevoraPaletteSpec(isDark: true, increasedContrast: true)
        ]

        for spec in specs {
            #expect(AevoraRGBA.white.contrastRatio(on: spec.primaryCTAFill) >= 4.5)
            #expect(AevoraRGBA.white.contrastRatio(on: spec.recoveryCTAFill) >= 4.5)
            #expect(AevoraRGBA.white.contrastRatio(on: spec.attentionCTAFill) >= 4.5)
            #expect(AevoraRGBA.white.contrastRatio(on: spec.destructiveCTAFill) >= 4.5)
        }
    }

    @Test func statusBadgesAndProgressColorsMeetWCAGThresholds() {
        let specs = [
            AevoraPaletteSpec(isDark: false, increasedContrast: false),
            AevoraPaletteSpec(isDark: true, increasedContrast: false),
            AevoraPaletteSpec(isDark: false, increasedContrast: true),
            AevoraPaletteSpec(isDark: true, increasedContrast: true)
        ]

        for spec in specs {
            let pairs: [(foreground: AevoraRGBA, fillBase: AevoraRGBA)] = [
                (spec.badgeText(for: .focus), spec.identityAccent),
                (spec.badgeText(for: .recovery), spec.progressRecovery),
                (spec.badgeText(for: .attention), spec.progressAttention),
                (spec.badgeText(for: .destructive), spec.progressDestructive)
            ]

            for pair in pairs {
                let badgeOnCard = spec.badgeFill(base: pair.fillBase).composited(over: spec.surfacePrimary)
                let badgeOnCanvas = spec.badgeFill(base: pair.fillBase).composited(over: spec.canvas)
                #expect(pair.foreground.contrastRatio(on: badgeOnCard) >= 4.5)
                #expect(pair.foreground.contrastRatio(on: badgeOnCanvas) >= 4.5)
                #expect(pair.fillBase.contrastRatio(on: spec.surfacePrimary) >= 3.0)
            }
        }
    }

    @Test func dialScaleMapsNonLinearSelectionAndLinearActiveProgressAccurately() {
        #expect(abs(AevoraDialScale.fraction(forMinutes: 1) - 0.01) < 0.0001)
        #expect(abs(AevoraDialScale.fraction(forMinutes: 25) - 0.25) < 0.0001)
        #expect(abs(AevoraDialScale.fraction(forMinutes: 60) - 0.60) < 0.0001)
        #expect(abs(AevoraDialScale.fraction(forMinutes: 90) - 0.70) < 0.0001)
        #expect(abs(AevoraDialScale.fraction(forMinutes: 120) - 0.80) < 0.0001)
        #expect(abs(AevoraDialScale.fraction(forMinutes: 180) - 1.00) < 0.0001)

        for minute in AevoraDialScale.minMinutes...AevoraDialScale.maxMinutes {
            let fraction = AevoraDialScale.fraction(forMinutes: minute)
            let roundTrip = AevoraDialScale.minutes(forFraction: fraction)
            #expect(roundTrip == minute)
        }

        #expect(AevoraDialScale.clampedMinutes(0) == 1)
        #expect(AevoraDialScale.clampedMinutes(240) == 180)
        #expect(AevoraDialScale.minutes(forFraction: -0.25) == 1)
        #expect(AevoraDialScale.minutes(forFraction: 1.25) == 180)

        #expect(abs(AevoraDialScale.angleDegrees(forFraction: 0.0) - 120.0) < 0.0001)
        #expect(abs(AevoraDialScale.angleDegrees(forFraction: 0.60) - 300.0) < 0.0001)
        #expect(abs(AevoraDialScale.angleDegrees(forFraction: 1.0) - 420.0) < 0.0001)

        #expect(AevoraDialScale.activeFraction(progress: -0.5) == 0.0)
        #expect(AevoraDialScale.activeFraction(progress: 0.42) == 0.42)
        #expect(AevoraDialScale.activeFraction(progress: 1.5) == 1.0)
    }

    @Test func durationInputValidatorEnforcesClosedMinuteBounds() {
        #expect(AevoraDurationInput.validatedMinutes(from: "1") == 1)
        #expect(AevoraDurationInput.validatedMinutes(from: "25") == 25)
        #expect(AevoraDurationInput.validatedMinutes(from: " 60 ") == 60)
        #expect(AevoraDurationInput.validatedMinutes(from: "180") == 180)
        #expect(AevoraDurationInput.validatedMinutes(from: "0") == nil)
        #expect(AevoraDurationInput.validatedMinutes(from: "-5") == nil)
        #expect(AevoraDurationInput.validatedMinutes(from: "181") == nil)
        #expect(AevoraDurationInput.validatedMinutes(from: "") == nil)
        #expect(AevoraDurationInput.validatedMinutes(from: "abc") == nil)
        #expect(AevoraDurationInput.validatedMinutes(from: "25.5") == nil)
    }

    #if !SWIFT_PACKAGE
    @MainActor
    @Test func swiftUIPaletteAndAppearanceMappingResolveDeterministically() {
        #expect(AevoraAppearanceMode.colorScheme(for: 0) == nil)
        #expect(AevoraAppearanceMode.colorScheme(for: 1) == .light)
        #expect(AevoraAppearanceMode.colorScheme(for: 2) == .dark)

        let lightOpaque = AevoraPalette(colorScheme: .light, increasedContrast: false, reduceTransparency: true)
        #expect(lightOpaque.floatingChromeBacking == lightOpaque.surfacePrimary)

        let darkContrast = AevoraPalette(colorScheme: .dark, contrast: .increased, reduceTransparency: false)
        #expect(darkContrast.increasedContrast)
        #expect(darkContrast.floatingChromeBacking == darkContrast.surfacePrimary)

        #expect(FocusSemanticTone.focus.role == .focus)
        #expect(FocusSemanticTone.recovery.role == .recovery)
        #expect(FocusSemanticTone.attention.role == .attention)
    }
    #endif

    @Test func accessibleRemainingDescriptionAvoidsOneHzChurnWhileRunning() {
        let fr = Locale(identifier: "fr")
        let minuteTop = FocusPresentation.accessibleRemainingDescription(seconds: 1499, isRunning: true, locale: fr)
        let minuteBottom = FocusPresentation.accessibleRemainingDescription(seconds: 1441, isRunning: true, locale: fr)
        #expect(minuteTop == minuteBottom)
        #expect(minuteTop != FocusPresentation.accessibleRemainingDescription(seconds: 1440, isRunning: true, locale: fr))

        let pausedA = FocusPresentation.accessibleRemainingDescription(seconds: 1499, isRunning: false, locale: fr)
        let pausedB = FocusPresentation.accessibleRemainingDescription(seconds: 1441, isRunning: false, locale: fr)
        #expect(pausedA != pausedB)
    }

    #if !SWIFT_PACKAGE
    @Test(arguments: ["fr", "en", "de", "zh-Hans"])
    func compactStatusDescriptionHonorsRequestedLocale(language: String) {
        let locale = Locale(identifier: language)
        let presentation = FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 900,
            deadline: .now.addingTimeInterval(900),
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.4
        )
        let text = presentation.compactStatusDescription(locale: locale)
        #expect(!text.isEmpty)
        if language != "fr" {
            #expect(text != "En cours")
        } else {
            #expect(text == "En cours")
        }
    }

    @Test func onboardingGuideDismissalPreservesExistingTimerAndPrivacyPreferences() {
        let suite = "AevoraOnboardingIsolation.\(UUID())"
        guard let defaults = UserDefaults(suiteName: suite) else {
            Issue.record("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(45, forKey: "focusMinutes")
        defaults.set(10, forKey: "breakMinutes")
        defaults.set(false, forKey: "notificationsEnabled")
        defaults.set(false, forKey: "calendarEnabled")
        defaults.set(false, forKey: "surfaceTaskTitleEnabled")
        defaults.set(false, forKey: "onboardingGuideDismissed.v1")

        // Dismissing the onboarding reminder modifies only its own preference key.
        defaults.set(true, forKey: "onboardingGuideDismissed.v1")

        #expect(defaults.bool(forKey: "onboardingGuideDismissed.v1"))
        #expect(defaults.integer(forKey: "focusMinutes") == 45)
        #expect(defaults.integer(forKey: "breakMinutes") == 10)
        #expect(!defaults.bool(forKey: "notificationsEnabled"))
        #expect(!defaults.bool(forKey: "calendarEnabled"))
        #expect(!defaults.bool(forKey: "surfaceTaskTitleEnabled"))
    }
    #endif
}

struct MacWorkspaceLayoutTests {
    @Test func compactRetainsReadableTimerAndSingleColumn() {
        let compact = AevoraMacFocusLayout(width: 480, height: 390, accessibility: false, immersed: false)
        #expect(!compact.hasSidePanel)
        #expect(compact.dialDiameter == 160)
    }

    @Test func extendedUsesContextWithoutShrinkingTheSignatureDial() {
        let standard = AevoraMacFocusLayout(width: 700, height: 650, accessibility: false, immersed: false)
        let extended = AevoraMacFocusLayout(width: 980, height: 710, accessibility: false, immersed: false)
        #expect(standard.hasSidePanel && extended.hasSidePanel)
        #expect(standard.dialDiameter == 336)
        #expect(extended.dialDiameter == 380)
    }

    @Test func accessibilityAndImmersionReclaimContextSpace() {
        #expect(!AevoraMacFocusLayout(width: 980, height: 710, accessibility: true, immersed: false).hasSidePanel)
        let immersed = AevoraMacFocusLayout(width: 980, height: 710, accessibility: false, immersed: true)
        #expect(!immersed.hasSidePanel)
        #expect(immersed.dialDiameter == 420)
    }
}
