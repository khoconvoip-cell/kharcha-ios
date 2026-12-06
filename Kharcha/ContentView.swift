import SwiftUI

struct ContentView: View {
    @StateObject private var store = ExpenseStore()
    @StateObject private var toast = ToastCenter()
    @State private var tab = 0
    @State private var sheetRequest: SheetRequest?

    private struct SheetRequest: Identifiable {
        let id = UUID()
        let tx: Tx?
        let type: String?
    }

    var body: some View {
        TabView(selection: $tab) {
            HomeView(
                store: store,
                onAddExpense: { openSheet(type: Tx.expense) },
                onAddIncome: { openSheet(type: Tx.income) },
                onBudgets: { tab = 3 },
                onReports: { tab = 2 },
                onEdit: { openSheet(tx: $0) }
            )
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(0)

            ActivityView(store: store, onEdit: { openSheet(tx: $0) })
                .tabItem { Label("Activity", systemImage: "list.bullet.rectangle") }
                .tag(1)

            InsightsView(store: store)
                .tabItem { Label("Insights", systemImage: "chart.pie.fill") }
                .tag(2)

            SettingsView(store: store)
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(3)
        }
        .tint(Color.khPrimary)
        .environmentObject(toast)
        .overlay(alignment: .bottomTrailing) {
            if tab == 0 || tab == 1 {
                Button { openSheet(type: Tx.expense) } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.khPrimary, in: Circle())
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 82)
                .accessibilityLabel("Add transaction")
            }
        }
        .overlay(alignment: .bottom) { ToastView() }
        .sheet(item: $sheetRequest) { request in
            AddTransactionView(
                store: store,
                editing: request.tx,
                presetType: request.type
            ) { tx, isNew in
                toast.show(
                    isNew ? "Transaction saved" : "Changes saved",
                    undo: {
                        if isNew { store.delete(tx.id) } else { store.update(tx) }
                    }
                )
            }
        }
    }

    private func openSheet(tx: Tx? = nil, type: String? = nil) {
        sheetRequest = SheetRequest(tx: tx, type: type)
    }
}
