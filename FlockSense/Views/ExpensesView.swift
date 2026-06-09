//
//  ExpensesView.swift
//  FlockSense
//
//  Flock expenses by category.
//

import SwiftUI

struct ExpensesView: View {
    @EnvironmentObject private var store: DataStore
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var vm = ExpensesViewModel()
    @State private var showAdd = false
    @State private var toastMessage: String?

    var body: some View {
        ScreenScaffold {
            PageHeader(title: "Expenses",
                       subtitle: Format.money(store.totalExpenses) + " total",
                       systemIcon: "dollarsign.circle.fill",
                       trailing: AnyView(CircleIconButton(icon: "plus") { showAdd = true }))

            // Category totals
            HStack(spacing: 10) {
                ForEach(ExpenseCategory.allCases) { cat in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(cat.color.opacity(0.16)).frame(width: 38, height: 38)
                            Image(systemName: cat.icon).font(.app(15, .bold)).foregroundColor(cat.color)
                        }
                        Text(Format.money(store.expenseTotal(cat)))
                            .font(.app(12, .bold)).foregroundColor(Palette.textPrimary)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Text(cat.title).font(.app(10)).foregroundColor(Palette.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.divider, lineWidth: 1))
                }
            }
            .padding(.horizontal, 16)

            // Filters
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "All", active: vm.category == nil) { vm.category = nil }
                    ForEach(ExpenseCategory.allCases) { cat in
                        FilterChip(title: cat.title, color: cat.color, active: vm.category == cat) {
                            vm.category = vm.category == cat ? nil : cat
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

            let expenses = vm.filtered(store)
            if expenses.isEmpty {
                EmptyStateView(icon: "dollarsign.circle",
                               title: "No expenses",
                               message: "Track feed, medicine, transport and equipment costs.",
                               actionTitle: "Add Expense") { showAdd = true }
            } else {
                VStack(spacing: 10) {
                    ForEach(expenses) { e in
                        DeletableCard(onDelete: { store.deleteExpense(e) }) { row(e) }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .toast($toastMessage)
        .sheet(isPresented: $showAdd) {
            AddExpenseView { toastMessage = "Expense added" }
                .environmentObject(store).environmentObject(settings)
        }
    }

    private func row(_ e: Expense) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(e.category.color.opacity(0.16)).frame(width: 42, height: 42)
                Image(systemName: e.category.icon).font(.app(16, .bold)).foregroundColor(e.category.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(e.title).font(.app(15, .semibold)).foregroundColor(Palette.textPrimary)
                Text("\(e.category.title) · \(Format.date(e.date))")
                    .font(.app(11)).foregroundColor(Palette.textMuted)
            }
            Spacer()
            Text(Format.money(e.amount)).font(.app(15, .bold)).foregroundColor(Palette.textPrimary)
        }
        .cardStyle()
    }
}

struct AddExpenseView: View {
    @EnvironmentObject private var store: DataStore
    @Environment(\.presentationMode) private var presentationMode
    var onSaved: () -> Void

    @State private var title = ""
    @State private var amountText = ""
    @State private var category: ExpenseCategory = .feed
    @State private var date = Date()

    private var amount: Double { Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0 }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        AppTextField(title: "Description", placeholder: "e.g. Layer pellets 25kg",
                                     icon: "cart.fill", text: $title)
                        AppTextField(title: "Amount", placeholder: "0.00", icon: "dollarsign",
                                     keyboard: .decimalPad, text: $amountText)
                        MenuPickerField(title: "Category", items: ExpenseCategory.allCases,
                                        selection: $category, label: { $0.title }, icon: { $0.icon })
                        DateField(title: "Date", date: $date)
                        PrimaryButton(title: "Add Expense", icon: "checkmark") { save() }
                            .opacity(isValid ? 1 : 0.5).disabled(!isValid)
                    }
                    .padding(20)
                }
            }
            .navigationBarTitle("Add Expense", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard isValid else { return }
        store.addExpense(Expense(title: title, amount: amount, category: category, date: date))
        Haptics.success(); onSaved(); presentationMode.wrappedValue.dismiss()
    }
}
