import SwiftUI
import SwiftData

struct ActivitySuggestionsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FocusActivity.position) private var activities: [FocusActivity]
    @Query private var categories: [FocusCategory]
    @AppStorage("selectedFocusActivityID.v1") private var selection = ""
    @Binding var title: String
    var onChoose: () -> Void
    @State private var error: String?

    var body: some View {
        let archived = Set(categories.filter { $0.archivedAt != nil }.map(\.id))
        let candidates = WorkspaceStore.suggestions(title, activities: activities.filter {
            $0.categoryID.map { !archived.contains($0) } ?? true
        })
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(candidates.prefix(3))) { activity in
                Button {
                    let oldAliases = activity.aliases
                    do {
                        let query = try TitleValidation.validateOptional(title).get() ?? ""
                        if !query.isEmpty, TaskSuggestions.titleKey(query) != TaskSuggestions.titleKey(activity.name),
                           !TaskSuggestions.contains(query, in: activity.aliases), activity.aliases.count < 100 {
                            activity.aliases.append(query)
                            try context.save()
                        }
                        selection = activity.id.uuidString
                        title = activity.name
                        onChoose()
                    } catch { activity.aliases = oldAliases; self.error = error.localizedDescription }
                } label: {
                    HStack {
                        Image(systemName: selection == activity.id.uuidString ? "checkmark.circle.fill" : activity.favorite ? "star" : "circle")
                        Text(activity.name)
                        if let category = categories.first(where: { $0.id == activity.categoryID }) {
                            Text(category.name).foregroundStyle(.secondary)
                        }
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            if !selection.isEmpty {
                Button("Session libre") { selection = "" }
                    .font(.subheadline)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
        }
        .accessibilityElement(children: .contain)
    }
}
