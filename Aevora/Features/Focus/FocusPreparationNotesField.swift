import SwiftUI
import SwiftData

struct FocusPreparationNotesField: View {
    @AppStorage("focusPreparationNote.v1") private var note = ""
    var body: some View {
        TextField("Note de la session", text: $note, axis: .vertical)
            .lineLimit(3...5)
            .textFieldStyle(.roundedBorder)
            .accessibilityIdentifier("focus.notes")
    }
}
