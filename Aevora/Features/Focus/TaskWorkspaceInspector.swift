import SwiftUI
import SwiftData

/// Read-only inspection has no draft or persistence owner; editing stays in TaskEditor.
struct TaskWorkspaceInspector: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    let task: FocusTask
    let projectName: String?
    let completedSessions: Int
    let recordedMinutes: Int
    let canPrepare: Bool
    var isPrepared: Bool = false
    var lastSessionDate: Date? = nil
    var onPrepare: () -> Void
    var onEdit: () -> Void
    var onToggleCompleted: () -> Void
    var onMoveUp: (() -> Void)? = nil
    var onMoveDown: (() -> Void)? = nil

    private var isCompleted: Bool { task.completedAt != nil }
    private var statusRole: AevoraSemanticRole {
        if isCompleted { return .recovery }
        return isPrepared ? .focus : .neutral
    }
    private var statusTitle: LocalizedStringKey {
        if isCompleted { return "Terminée" }
        return isPrepared ? "Préparée" : "Active"
    }
    private var statusSymbol: String {
        if isCompleted { return "checkmark.circle.fill" }
        return isPrepared ? "record.circle.fill" : "circle"
    }
    private var progress: Double {
        guard task.estimatedSessions > 0 else { return 0 }
        return Double(min(completedSessions, task.estimatedSessions)) / Double(task.estimatedSessions)
    }
    private var formattedDurationKey: LocalizedStringKey {
        if recordedMinutes < 60 { return "\(recordedMinutes) min" }
        return recordedMinutes % 60 == 0
            ? "\(recordedMinutes / 60) h"
            : "\(recordedMinutes / 60) h \(recordedMinutes % 60) min"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        AevoraSectionHeader(title: "Détails de la tâche")
                        Spacer(minLength: AevoraSpacing.xs)
                        AevoraStatusPill(title: statusTitle, systemImage: statusSymbol, role: statusRole)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        AevoraSectionHeader(title: "Détails de la tâche")
                        AevoraStatusPill(title: statusTitle, systemImage: statusSymbol, role: statusRole)
                    }
                }

                Text(task.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)

                AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: 12, secondary: true) {
                    VStack(alignment: .leading, spacing: 10) {
                        inspectorRow("Projet") {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(projectName == nil
                                          ? palette.textTertiary.opacity(0.45)
                                          : task.projectID.map { TaskQueueMetrics.projectColor(for: $0) } ?? palette.textTertiary.opacity(0.45))
                                    .frame(width: 6, height: 6)
                                Group {
                                    if let projectName, !projectName.isEmpty {
                                        Text(verbatim: projectName)
                                    } else {
                                        Text("Sans projet")
                                    }
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(projectName == nil ? palette.textSecondary : palette.textPrimary)
                            }
                        }

                        Rectangle()
                            .fill(palette.borderSubtle)
                            .frame(height: 0.6)

                        inspectorRow("Sessions") {
                            VStack(alignment: .leading, spacing: 5) {
                                if task.estimatedSessions > 0 {
                                    Text("\(completedSessions) réalisées · \(task.estimatedSessions) prévues")
                                        .font(.subheadline.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                    AevoraProgressTrack(progress: progress, role: isCompleted ? .recovery : .focus, height: 5)
                                } else {
                                    Text("\(completedSessions) sessions · Sans estimation")
                                        .font(.subheadline.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                }
                            }
                        }

                        Rectangle()
                            .fill(palette.borderSubtle)
                            .frame(height: 0.6)

                        inspectorRow("Concentration") {
                            Text(formattedDurationKey)
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                        }

                        if let lastSessionDate {
                            Rectangle()
                                .fill(palette.borderSubtle)
                                .frame(height: 0.6)
                            inspectorRow("Dernière session") {
                                Text(lastSessionDate.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                                    .font(.caption.weight(.medium).monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    AevoraSectionHeader(title: "Préparation")
                    Button(action: onPrepare) {
                        Label(isPrepared ? "Préparer à nouveau" : "Préparer", systemImage: "timer")
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true, minHeight: max(38, AevoraPlatformMetrics.minimumHitTarget)))
                    .disabled(!canPrepare || isCompleted)

                    Text("Choisir prépare la tâche sans démarrer le minuteur.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)

                VStack(alignment: .leading, spacing: 8) {
                    AevoraSectionHeader(title: "Actions")
                    let actionsLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 8))
                    actionsLayout {
                        Button(action: onEdit) {
                            Label("Modifier", systemImage: "pencil")
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))

                        Button(action: onToggleCompleted) {
                            Label(
                                isCompleted ? "Rouvrir" : "Terminer",
                                systemImage: isCompleted ? "arrow.uturn.backward" : "checkmark"
                            )
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                    }

                    if onMoveUp != nil || onMoveDown != nil {
                        let moveLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(spacing: 8))
                            : AnyLayout(HStackLayout(spacing: 8))
                        moveLayout {
                            if let onMoveUp {
                                Button(action: onMoveUp) {
                                    Label("Monter", systemImage: "arrow.up")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                            }
                            if let onMoveDown {
                                Button(action: onMoveDown) {
                                    Label("Descendre", systemImage: "arrow.down")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(palette.surfacePrimary)
    }

    private func inspectorRow<Value: View>(_ label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
            value()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
