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
    @State private var showBudgets = false
    @State private var shareFile: ShareableFile?
    @State private var showImporter = false
    @State private var pendingRestore: [Tx]?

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
                        showBudgets = true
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
                            shareFile = writeFile(named: "kharcha-transactions.csv", text: store.exportCSV())
                        } label: {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        Spacer()
                        Button {
                            shareFile = writeFile(named: "kharcha-backup.json", text: store.backupJSON())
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

                Text("খরচ Kharcha · version 2.0\nOffline-first · Made in Bangladesh")
                    .font(.caption)
                    .foregroundStyle(Color.khSecondary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
            }
            .padding(16)
        }
        .background(Color.khBackground)
        .sheet(isPresented: $showBudgets) { BudgetView(store: store) }
        .sheet(item: $shareFile) { file in ShareSheet(items: [file.url]) }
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

    private func writeFile(named name: String, text: String) -> ShareableFile? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        guard let data = text.data(using: .utf8), (try? data.write(to: url, options: .atomic)) != nil else {
            toast.show("Could not prepare file")
            return nil
        }
        return ShareableFile(url: url)
    }
}
