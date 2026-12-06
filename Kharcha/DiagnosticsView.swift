import SwiftUI

/// Shows the report left behind by the previous run, and is openable from
/// Settings at any time.
///
/// Deliberately self-contained: it is presented both from `KharchaApp` and from
/// `SettingsView`, and the app-level presentation sits outside the environment
/// that injects `ToastCenter`, so it must not depend on one.
struct DiagnosticsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var report: String?
    @State private var shareItem: ShareableFile?
    @State private var confirmation: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let confirmation {
                        Text(confirmation)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.khIncome)
                    }
                    if let report {
                        Text(report)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(Color.khText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        EmptyState(message: "No problems recorded")
                    }
                }
                .padding(16)
            }
            .background(Color.khBackground)
            .navigationTitle("Diagnostics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                if report != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button {
                                UIPasteboard.general.string = report
                                flash("Report copied")
                            } label: { Label("Copy", systemImage: "doc.on.doc") }
                            Button {
                                share(report ?? "")
                            } label: { Label("Share", systemImage: "square.and.arrow.up") }
                            Button(role: .destructive) {
                                Diagnostics.clearPendingReport()
                                self.report = nil
                                flash("Report cleared")
                            } label: { Label("Clear", systemImage: "trash") }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
        }
        .onAppear { report = Diagnostics.pendingReport() }
        .sheet(item: $shareItem) { file in ShareSheet(items: [file.url]) }
    }

    private func flash(_ text: String) {
        confirmation = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            if confirmation == text { confirmation = nil }
        }
    }

    private func share(_ text: String) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("kharcha-diagnostics.txt")
        guard let data = text.data(using: .utf8), (try? data.write(to: url, options: .atomic)) != nil else {
            flash("Could not prepare report")
            return
        }
        shareItem = ShareableFile(url: url)
    }
}
