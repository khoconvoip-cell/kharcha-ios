import SwiftUI
import Charts

struct InsightsView: View {
    @ObservedObject var store: ExpenseStore
    @State private var period = 1 // 0 week, 1 month, 2 year

    private struct Point: Identifiable {
        let id = UUID()
        let label: String
        let value: Int64
    }

    private var dayCount: Int { period == 0 ? 7 : 30 }

    private var since: Date {
        if period == 2 { return Dates.monthsBack(11) }
        return Dates.daysBack(dayCount - 1)
    }

    private var dailyPoints: [Point] {
        if period == 2 {
            return (0..<12).map { i in
                let month = Dates.monthsBack(11 - i)
                let prefix = Dates.monthPrefix(month)
                let value = store.items.filter {
                    !$0.isIncome && Dates.monthPrefix($0.date) == prefix
                }.reduce(Int64(0)) { $0 + $1.amountPaisa }
                return Point(label: Dates.monthShort(month), value: value)
            }
        }
        return (0..<dayCount).map { i in
            let day = Dates.daysBack(dayCount - 1 - i)
            let value = store.items.filter { Dates.isSameDay($0.date, day) && !$0.isIncome }
                .reduce(Int64(0)) { $0 + $1.amountPaisa }
            return Point(label: Dates.shortLabel(day), value: value)
        }
    }

    private var trendPoints: [Point] {
        (0..<6).map { i in
            let month = Dates.monthsBack(5 - i)
            let prefix = Dates.monthPrefix(month)
            let value = store.items.filter {
                !$0.isIncome && Dates.monthPrefix($0.date) == prefix
            }.reduce(Int64(0)) { $0 + $1.amountPaisa }
            return Point(label: Dates.monthShort(month), value: value)
        }
    }

    private var categoryPoints: [Point] {
        store.categoryTotals(from: since).map { Point(label: $0.name, value: $0.value) }
    }

    private var total: Int64 { dailyPoints.reduce(Int64(0)) { $0 + $1.value } }
    private var activeCount: Int { dailyPoints.filter { $0.value > 0 }.count }
    private var average: Int64 { activeCount == 0 ? 0 : total / Int64(activeCount) }
    private var highest: Point? { dailyPoints.max { $0.value < $1.value } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Insights")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.khText)

                Picker("Period", selection: $period) {
                    Text("Week").tag(0)
                    Text("Month").tag(1)
                    Text("Year").tag(2)
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: period == 2 ? "Spending this year" :
                                 period == 1 ? "Spending this month" : "Spending this week")
                    Text(Bdt.fmt(total, grouping: Bdt.grouping))
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color.khText)
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Daily average").font(.caption).foregroundStyle(Color.khSecondary)
                            Text(Bdt.fmt(average, grouping: Bdt.grouping))
                                .font(.subheadline.weight(.bold)).foregroundStyle(Color.khText)
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Highest day").font(.caption).foregroundStyle(Color.khSecondary)
                            Text(highest.map { "\($0.label) · \(Bdt.fmt($0.value, grouping: Bdt.grouping))" } ?? "—")
                                .font(.subheadline.weight(.bold)).foregroundStyle(Color.khText)
                        }
                    }
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text(period == 2 ? "Monthly spending" : "Daily spending")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.khText)
                    if total == 0 {
                        EmptyState(message: "Not enough data yet")
                    } else {
                        Chart(dailyPoints) { point in
                            BarMark(
                                x: .value("Day", point.label),
                                y: .value("BDT", Double(point.value) / 100.0)
                            )
                            .foregroundStyle(Color.khPrimary)
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6))
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading)
                        }
                        .frame(height: 200)
                    }
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Monthly trend")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.khText)
                    Chart(trendPoints) { point in
                        LineMark(
                            x: .value("Month", point.label),
                            y: .value("BDT", Double(point.value) / 100.0)
                        )
                        .foregroundStyle(Color.khPrimary)
                        .symbol(Circle())
                    }
                    .chartYAxis { AxisMarks(position: .leading) }
                    .frame(height: 180)
                }
                .padding(16)
                .khCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Category breakdown")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.khText)
                    if categoryPoints.isEmpty {
                        EmptyState(message: "Add spending to see your categories")
                    } else {
                        Chart(categoryPoints) { point in
                            SectorMark(
                                angle: .value("Amount", Double(point.value) / 100.0),
                                innerRadius: .ratio(0.6),
                                angularInset: 2
                            )
                            .foregroundStyle(by: .value("Category", point.label))
                        }
                        .chartLegend(position: .bottom, spacing: 8)
                        .frame(height: 220)
                    }
                    if let top = categoryPoints.first {
                        Text("Highest spending: \(top.label) · \(Bdt.fmt(top.value, grouping: Bdt.grouping))")
                            .font(.caption)
                            .foregroundStyle(Color.khSecondary)
                    }
                }
                .padding(16)
                .khCard()
            }
            .padding(16)
        }
        .background(Color.khBackground)
    }
}
