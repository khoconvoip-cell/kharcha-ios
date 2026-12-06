import SwiftUI

struct HomeView: View {
    @ObservedObject var store: ExpenseStore
    @EnvironmentObject private var toast: ToastCenter

    let onAddExpense: () -> Void
    let onAddIncome: () -> Void
    let onBudgets: () -> Void
    let onReports: () -> Void
    let onEdit: (Tx) -> Void

    private var todayTotal: Int64 { store.todayExpense() }
    private var monthExpense: Int64 { store.monthlyExpense() }
    private var monthIncome: Int64 { store.monthlyIncome() }
    private var previousExpense: Int64 {
        store.total(since: Dates.previousMonthStart(), type: Tx.expense)
            - store.total(since: Dates.startOfMonth(), type: Tx.expense)
    }
    private var remaining: Int64 { store.dailyBudgetPaisa - todayTotal }
    private var progress: Double {
        guard store.dailyBudgetPaisa > 0 else { return 0 }
        return min(1, Double(todayTotal) / Double(store.dailyBudgetPaisa))
    }
    private var topCategory: (name: String, value: Int64)? {
        store.categoryTotals(from: Dates.startOfMonth()).first
    }

    private var recentGroups: [(date: Date, items: [Tx], total: Int64)] {
        let recent = Array(store.items.prefix(6))
        let grouped = Dictionary(grouping: recent) { Dates.startOfDay($0.date) }
        return grouped.map { key, value in
            (date: key, items: value.sorted { $0.createdAt > $1.createdAt },
             total: value.reduce(Int64(0)) { $0 + ($1.isIncome ? $1.amountPaisa : -$1.amountPaisa) })
        }.sorted { $0.date > $1.date }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 17 { return "Good afternoon" }
        return "Good evening"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(greeting)
                            .font(.caption)
                            .foregroundStyle(Color.khSecondary)
                        Text("খরচ Kharcha")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Color.khText)
                        Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                            .font(.caption2)
                            .foregroundStyle(Color.khSecondary)
                    }
                    Spacer()
                    Button(action: onBudgets) {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(Color.khPrimary)
                            .frame(width: 42, height: 42)
                            .background(Color.khSurface, in: Circle())
                    }
                    .accessibilityLabel("Budgets")
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Today's spending")
                    Text(Bdt.fmt(todayTotal, grouping: Bdt.grouping))
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Color.khText)
                    HStack {
                        Text(store.dailyBudgetPaisa > 0
                             ? "Daily budget \(Bdt.fmt(store.dailyBudgetPaisa, grouping: Bdt.grouping))"
                             : "No daily budget set")
                            .font(.caption)
                            .foregroundStyle(Color.khSecondary)
                        Spacer()
                        if store.dailyBudgetPaisa > 0 {
                            Text(remaining >= 0
                                 ? "Left \(Bdt.fmt(remaining, grouping: Bdt.grouping))"
                                 : "Over \(Bdt.fmt(-remaining, grouping: Bdt.grouping))")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(remaining >= 0 ? Color.khIncome : Color.khExpense)
                        }
                    }
                    if store.dailyBudgetPaisa > 0 {
                        ProgressView(value: progress)
                            .tint(remaining >= 0 ? Color.khPrimary : Color.khExpense)
                        if Int(progress * 100) >= store.threshold {
                            Text(todayTotal > store.dailyBudgetPaisa
                                 ? "Over today's budget"
                                 : "\(Int(progress * 100))% of today's budget used")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color.khWarning)
                        }
                    }
                }
                .padding(18)
                .khCard()

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        SectionTitle(text: "Monthly overview")
                        Spacer()
                        Text(Dates.monthLabel(Date()))
                            .font(.caption2)
                            .foregroundStyle(Color.khSecondary)
                    }
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Expenses").font(.caption).foregroundStyle(Color.khSecondary)
                            Text(Bdt.fmt(monthExpense, grouping: Bdt.grouping))
                                .font(.headline).foregroundStyle(Color.khExpense)
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Income").font(.caption).foregroundStyle(Color.khSecondary)
                            Text(Bdt.fmt(monthIncome, grouping: Bdt.grouping))
                                .font(.headline).foregroundStyle(Color.khIncome)
                        }
                    }
                    Divider()
                    Text(previousExpense > 0
                         ? "\(Bdt.fmt(abs(monthExpense - previousExpense), grouping: Bdt.grouping)) \(monthExpense <= previousExpense ? "less" : "more") than last month"
                         : "No previous month data")
                        .font(.caption)
                        .foregroundStyle(Color.khSecondary)
                    if let top = topCategory {
                        Text("Highest spending: \(top.name) · \(Bdt.fmt(top.value, grouping: Bdt.grouping))")
                            .font(.caption)
                            .foregroundStyle(Color.khSecondary)
                    }
                }
                .padding(18)
                .khCard()

                SectionTitle(text: "Quick actions")
                HStack(spacing: 10) {
                    QuickAction(title: "Add expense", systemImage: "minus.circle.fill", action: onAddExpense)
                    QuickAction(title: "Add income", systemImage: "plus.circle.fill", action: onAddIncome)
                }
                HStack(spacing: 10) {
                    QuickAction(title: "Set budget", systemImage: "banknote", action: onBudgets)
                    QuickAction(title: "View reports", systemImage: "chart.pie.fill", action: onReports)
                }

                HStack {
                    SectionTitle(text: "Recent transactions")
                    Spacer()
                    Button("See all", action: onReports)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.khPrimary)
                }
                .padding(.top, 6)

                if recentGroups.isEmpty {
                    EmptyState(message: "No transactions yet\nUse + to add your first")
                        .khCard()
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(recentGroups, id: \.date) { group in
                            DayHeader(date: group.date, total: group.total)
                            ForEach(group.items) { tx in
                                Button { onEdit(tx) } label: { TransactionRow(tx: tx) }
                                    .buttonStyle(.plain)
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) { delete(tx) } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                    .padding(16)
                    .khCard()
                }
            }
            .padding(16)
        }
        .background(Color.khBackground)
    }

    private func delete(_ tx: Tx) {
        store.delete(tx.id)
        toast.show("Transaction deleted", undo: { store.add(tx) })
    }
}

struct QuickAction: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage).foregroundStyle(Color.khPrimary)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(Color.khText)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(Color.khSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
