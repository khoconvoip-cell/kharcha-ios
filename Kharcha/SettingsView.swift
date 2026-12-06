import SwiftUI
import UniformTypeIdentifiers

struct ShareableFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SettingsView: View {
    @ObservedObject var store: ExpenseStore
    @EnvironmentObject private var toast: ToastCenter

    @State private var newCategory = ""
    /// One sheet binding for the whole screen: stacking several `.sheet`
    /// modifiers on one view makes presentation order unreliable.
    @State private var sheet: SettingsSheet?
    @State private var showImporter = false
    @State private var pendingRestore: [Tx]?
    @State private var hasReport = false

    private enum SettingsSheet: Identifiable {
        case budgets
        case diagnostics
        case share(URL)

        var id: String {
            switch self {
            case .budgets: return "budgets"
            case .diagnostics: return "diagnostics"
            case .share(let url): return "share-\(url.lastPathComponent)"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Settings")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.khText)

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Appearance")
                    Picker("Theme", selection: $store.themeMode) {
                        Text("Follow system").tag(0)
                        Text("Light").tag(1)
                        Text("Dark").tag(2)
                    }
                    .pickerStyle(.segmented)
                    Toggle("Group large amounts (1,234)", isOn: $store.grouping)
                        .tint(Color.khPrimary)
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Budgets & categories")
                    Text("Daily \(Bdt.fmt(store.dailyBudgetPaisa, grouping: Bdt.grouping)) · Monthly \(Bdt.fmt(store.monthlyBudgetPaisa, grouping: Bdt.grouping)) · Warn at \(store.threshold)%")
                        .font(.caption)
                        .foregroundStyle(Color.khSecondary)
                    Button {
                        sheet = .budgets
                    } label: {
                        Label("Configure budgets", systemImage: "banknote")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color.khPrimary)

                    HStack {
                        TextField("New category", text: $newCategory)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") { addCategory() }
                            .buttonStyle(.borderedProminent)
                            .tint(Color.khPrimary)
                    }
                    if store.customCategories.isEmpty {
                        Text("No custom categories yet")
                            .font(.caption)
                            .foregroundStyle(Color.khSecondary)
                    } else {
                        ForEach(store.customCategories, id: \.self) { category in
                            HStack {
                                Image(systemName: Bdt.symbol(category)).foregroundStyle(Color.khPrimary)
                                Text(category).font(.subheadline)
                                Spacer()
                            }
                            .swipeActions {
                                Button(role: .destructive) { store.removeCategory(category) } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Your data")
                    Text("Everything stays on this device. Export or back up whenever you like.")
                        .font(.caption)
                        .foregroundStyle(Color.khSecondary)
                    HStack {
                        Button {
                            share(named: "kharcha-transactions.csv", text: store.exportCSV())
                        } label: {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        Spacer()
                        Button {
                            share(named: "kharcha-backup.json", text: store.backupJSON())
                        } label: {
                            Label("Back up", systemImage: "externaldrive")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("Restore from backup", systemImage: "arrow.uturn.down")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.khPrimary)
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: "heart.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.khPrimary)
                        SectionTitle(text: "Made with love")
                    }
                    Text("Made by Khokon with love for his wife, Hadia, and his beautiful daughter, Alin.")
                        .font(.subheadline)
                        .foregroundStyle(Color.khText)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("খরচ Kharcha v\(Diagnostics.appVersion) · offline-first · made in Bangladesh")
                        .font(.caption2)
                        .foregroundStyle(Color.khSecondary)
                }
                .padding(16)
                .khCard()

                Button {
                    sheet = .diagnostics
                } label: {
                    HStack {
                        Label("Diagnostics", systemImage: "stethoscope")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.khText)
                        Spacer()
                        if hasReport {
                            Text("1")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.khExpense, in: Capsule())
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.khSecondary)
                    }
                    .padding(16)
                }
                .buttonStyle(.plain)
                .khCard()
            }
            .padding(16)
        }
        .background(Color.khBackground)
        .sheet(item: $sheet) { which in
            switch which {
            case .budgets:
                BudgetView(store: store)
            case .diagnostics:
                DiagnosticsView()
            case .share(let url):
                ShareSheet(items: [url])
            }
        }
        .onChange(of: sheet == nil) { _, dismissed in
            // Refresh the badge once the diagnostics sheet closes, since the
            // user may have cleared the report from inside it.
            if dismissed { hasReport = Diagnostics.hasPendingReport() }
        }
        .onAppear { hasReport = Diagnostics.hasPendingReport() }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            guard let url = try? result.get(), url.startAccessingSecurityScopedResource() else { return }
            let text = try? String(contentsOf: url)
            url.stopAccessingSecurityScopedResource()
            guard let text, let restored = try? store.importBackup(text) else {
                toast.show("Backup file is invalid")
                return
            }
            pendingRestore = restored
        }
        .alert("Restore \(pendingRestore?.count ?? 0) transactions?",
               isPresented: Binding(
                   get: { pendingRestore != nil },
                   set: { if !$0 { pendingRestore = nil } }
               ),
               presenting: pendingRestore) { list in
            Button("Restore", role: .destructive) {
                store.replaceAll(list)
                toast.show("Backup restored")
                pendingRestore = nil
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This replaces all transactions currently on this device.")
        }
    }

    private func addCategory() {
        store.addCategory(newCategory)
        newCategory = ""
    }

    private func share(named name: String, text: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        guard let data = text.data(using: .utf8), (try? data.write(to: url, options: .atomic)) != nil else {
            toast.show("Could not prepare file")
            return
        }
        sheet = .share(url)
    }
}
