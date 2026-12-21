import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

struct HistoryCSV: Transferable {
    let makeRecords: @MainActor () -> [HistoryExport.Record]

    init(records: [HistoryExport.Record]) {
        self.makeRecords = { records }
    }

    init(makeRecords: @escaping @MainActor () -> [HistoryExport.Record]) {
        self.makeRecords = makeRecords
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { item in
            let records = await MainActor.run { item.makeRecords() }
            return await Task.detached(priority: .userInitiated) {
                Data(HistoryExport.csv(records: records).utf8)
            }.value
        }
        .suggestedFileName("Aevora.csv")
    }
}

struct HistoryReportDocument: Transferable {
    let makeReport: @MainActor () -> String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { item in
            let report = await MainActor.run { item.makeReport() }
            return Data(report.utf8)
        }
        .suggestedFileName("Aevora-Bilan.txt")
    }
}

struct HistoryReportSheet: View {
    let reportText: String
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
                        Text(verbatim: reportText)
                            .font(.callout)
                            .foregroundStyle(palette.textPrimary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("Bilan généré localement à partir des mêmes filtres et totaux que l’écran Historique.")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(AevoraSpacing.md)
            }
            .background(palette.canvas.ignoresSafeArea())
            .navigationTitle("Bilan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Terminé") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ShareLink(item: reportText, preview: SharePreview("Bilan Aevora")) {
                        Label("Partager", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .frame(minWidth: 320, minHeight: 360)
    }
}
