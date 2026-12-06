import SwiftUI

final class ToastCenter: ObservableObject {
    @Published var message: String?
    @Published var undo: (() -> Void)?

    func show(_ message: String, undo: (() -> Void)? = nil) {
        self.message = message
        self.undo = undo
        let shown = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            guard let self, self.message == shown else { return }
            self.message = nil
            self.undo = nil
        }
    }
}

struct ToastView: View {
    @EnvironmentObject private var toast: ToastCenter

    var body: some View {
        if let message = toast.message {
            HStack(spacing: 14) {
                Text(message).font(.subheadline.weight(.medium))
                Spacer(minLength: 8)
                if let undo = toast.undo {
                    Button("Undo") {
                        undo()
                        toast.message = nil
                        toast.undo = nil
                    }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.khPrimary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.horizontal, 20)
            .padding(.bottom, 92)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .animation(.spring(response: 0.3), value: toast.message)
        }
    }
}

struct TransactionRow: View {
    let tx: Tx

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: Bdt.symbol(tx.category))
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Color.khCategory(tx.category), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(tx.category)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.khText)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.khSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Text(tx.signedAmount)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tx.isIncome ? Color.khIncome : Color.khExpense)
        }
        .padding(.vertical, 4)
    }

    private var subtitle: String {
        var parts: [String] = []
        if !tx.note.isEmpty { parts.append(tx.note) }
        if !tx.paymentMethod.isEmpty { parts.append(tx.paymentMethod) }
        return parts.isEmpty ? "No note" : parts.joined(separator: " • ")
    }
}

struct DayHeader: View {
    let date: Date
    let total: Int64

    var body: some View {
        HStack {
            Text(Dates.label(date))
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.khSecondary)
            Spacer()
            Text(Bdt.fmt(total, grouping: Bdt.grouping))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.khSecondary)
        }
        .padding(.top, 6)
    }
}

struct CategoryGrid: View {
    let categories: [String]
    @Binding var selected: String

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 10)], spacing: 10) {
            ForEach(categories, id: \.self) { category in
                Button {
                    selected = category
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: Bdt.symbol(category))
                            .font(.system(size: 19, weight: .semibold))
                            .frame(width: 38, height: 38)
                            .foregroundStyle(selected == category ? .white : Color.khCategory(category))
                            .background(
                                selected == category
                                    ? Color.khCategory(category)
                                    : Color.khSurfaceVariant,
                                in: Circle()
                            )
                        Text(category)
                            .font(.caption2)
                            .lineLimit(1)
                            .foregroundStyle(Color.khText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.khSurfaceVariant.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(selected == category ? Color.khPrimary : Color.clear, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct EmptyState: View {
    let message: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "circle.dashed")
                .font(.system(size: 38))
                .foregroundStyle(Color.khPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.khSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
    }
}
