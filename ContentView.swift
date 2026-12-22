import SwiftUI

// Selavu Diary — original free money diary. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

enum TxType: String, Codable, CaseIterable, Identifiable {
    case expense = "Expense"
    case income = "Income"
    var id: String { rawValue }
}

struct Transaction: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var amount: Double
    var type: TxType
    var category: String
    var account: String
    var date: Date
    var note: String = ""
    var recurring: Bool = false
}

let expenseCategories = ["Food", "Groceries", "Travel", "Bills", "Shopping", "Health", "Education", "Entertainment", "Rent", "Other"]
let incomeCategories = ["Salary", "Business", "Freelance", "Interest", "Gift", "Other"]
let accountNames = ["Cash", "UPI", "Bank", "Card", "Wallet"]

func categoryIcon(_ c: String) -> String {
    switch c {
    case "Food": return "fork.knife"
    case "Groceries": return "cart.fill"
    case "Travel": return "bus.fill"
    case "Bills": return "bolt.fill"
    case "Shopping": return "bag.fill"
    case "Health": return "heart.fill"
    case "Education": return "book.fill"
    case "Entertainment": return "play.tv.fill"
    case "Rent": return "house.fill"
    case "Salary": return "briefcase.fill"
    case "Business": return "building.2.fill"
    case "Freelance": return "laptopcomputer"
    case "Interest": return "percent"
    case "Gift": return "gift.fill"
    default: return "tag.fill"
    }
}

final class MoneyStore: ObservableObject {
    @Published var items: [Transaction] = [] { didSet { save() } }
    private let key = "selavu-diary-transactions-v1"
    private var loading = false

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Transaction].self, from: data) {
            items = decoded.sorted { $0.date > $1.date }
        } else {
            loading = true
            let cal = Calendar.current
            let now = Date()
            func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now) ?? now }
            items = [
                Transaction(title: "Monthly salary", amount: 45000, type: .income, category: "Salary", account: "Bank", date: daysAgo(10), recurring: true),
                Transaction(title: "Groceries", amount: 1250, type: .expense, category: "Groceries", account: "UPI", date: daysAgo(1)),
                Transaction(title: "Bus pass", amount: 500, type: .expense, category: "Travel", account: "Cash", date: daysAgo(2)),
                Transaction(title: "Electricity bill", amount: 840, type: .expense, category: "Bills", account: "UPI", date: daysAgo(3), recurring: true),
                Transaction(title: "Lunch", amount: 220, type: .expense, category: "Food", account: "UPI", date: daysAgo(0)),
                Transaction(title: "Freelance work", amount: 6000, type: .income, category: "Freelance", account: "Bank", date: daysAgo(5))
            ]
            loading = false
            save()
        }
    }

    private func save() {
        guard !loading else { return }
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func add(_ t: Transaction) { items.insert(t, at: 0); items.sort { $0.date > $1.date } }
    func update(_ t: Transaction) {
        if let i = items.firstIndex(where: { $0.id == t.id }) { items[i] = t }
        items.sort { $0.date > $1.date }
    }
    func delete(at offsets: IndexSet, from list: [Transaction]) {
        let ids = offsets.map { list[$0].id }
        items.removeAll { ids.contains($0.id) }
    }
    func clearAll() { items = [] }

    var thisMonth: [Transaction] {
        items.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month) }
    }
    var monthIncome: Double { thisMonth.filter { $0.type == .income }.reduce(0) { $0 + $1.amount } }
    var monthExpense: Double { thisMonth.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount } }
    var balance: Double { items.reduce(0) { $0 + ($1.type == .income ? $1.amount : -$1.amount) } }
    var todayExpense: Double {
        items.filter { $0.type == .expense && Calendar.current.isDateInToday($0.date) }.reduce(0) { $0 + $1.amount }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }
            HistoryView().tabItem { Label("History", systemImage: "list.bullet") }
            StatsView().tabItem { Label("Stats", systemImage: "chart.bar.fill") }
            MoreView().tabItem { Label("More", systemImage: "gearshape.fill") }
        }
        .tint(.purple)
    }
}

func money(_ v: Double, symbol: String) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.maximumFractionDigits = v.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
    return symbol + (f.string(from: NSNumber(value: v)) ?? "\(v)")
}

struct TxRow: View {
    let tx: Transaction
    let symbol: String
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill((tx.type == .income ? Color.green : Color.orange).opacity(0.18)).frame(width: 42, height: 42)
                Image(systemName: categoryIcon(tx.category))
                    .foregroundStyle(tx.type == .income ? Color.green : Color.orange)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.title).font(.body.weight(.medium))
                Text("\(tx.category) • \(tx.account)\(tx.recurring ? " • Monthly" : "")")
                    .font(.caption).foregroundStyle(.secondary)
                Text(tx.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Text((tx.type == .income ? "+" : "−") + money(tx.amount, symbol: symbol))
                .font(.body.weight(.semibold))
                .foregroundStyle(tx.type == .income ? Color.green : Color.primary)
        }
        .padding(.vertical, 4)
    }
}

struct HomeView: View {
    @EnvironmentObject var store: MoneyStore
    @AppStorage("monthlyBudget") private var budget: Double = 30000
    @AppStorage("currencySymbol") private var symbol: String = "₹"
    @State private var showingAdd = false

    var budgetProgress: Double { budget > 0 ? min(store.monthExpense / budget, 1) : 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("SELAVU DIARY").font(.caption.bold()).foregroundStyle(.white.opacity(0.85))
                        Text("Balance").font(.subheadline).foregroundStyle(.white.opacity(0.85))
                        Text(money(store.balance, symbol: symbol)).font(.system(size: 38, weight: .bold)).foregroundStyle(.white)
                        HStack(spacing: 20) {
                            Label(money(store.monthIncome, symbol: symbol), systemImage: "arrow.down.circle.fill")
                            Label(money(store.monthExpense, symbol: symbol), systemImage: "arrow.up.circle.fill")
                        }
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        Text("This month • Today spent \(money(store.todayExpense, symbol: symbol))")
                            .font(.caption).foregroundStyle(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(LinearGradient(colors: [.teal, .cyan, .indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .shadow(color: .purple.opacity(0.35), radius: 18, y: 8)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Monthly budget").font(.headline)
                            Spacer()
                            Text("\(money(store.monthExpense, symbol: symbol)) / \(money(budget, symbol: symbol))")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        ProgressView(value: budgetProgress)
                            .tint(budgetProgress > 0.9 ? .red : .teal)
                        Text(budgetProgress >= 1 ? "Budget full — selavu careful!" :
                             "\(money(max(budget - store.monthExpense, 0), symbol: symbol)) left this month")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding().background(Color.white.opacity(0.85)).clipShape(RoundedRectangle(cornerRadius: 16))

                    HStack {
                        Text("Recent").font(.headline)
                        Spacer()
                        Text("\(store.items.count) entries").font(.caption).foregroundStyle(.secondary)
                    }
                    if store.items.isEmpty {
                        ContentUnavailableView("No entries yet", systemImage: "indianrupeesign.circle",
                                               description: Text("Tap + to add your first income or expense."))
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(store.items.prefix(8))) { tx in
                                TxRow(tx: tx, symbol: symbol)
                                Divider()
                            }
                        }
                        .padding(.horizontal).background(Color.white.opacity(0.85)).clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding()
            }
            .background(LinearGradient(colors: [Color.teal.opacity(0.18), Color.purple.opacity(0.18), Color.orange.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
            .navigationTitle("Selavu Diary")
            .toolbar {
                Button { showingAdd = true } label: { Image(systemName: "plus.circle.fill").font(.title2) }
            }
            .sheet(isPresented: $showingAdd) { EditorView(existing: nil) }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: MoneyStore
    @AppStorage("currencySymbol") private var symbol: String = "₹"
    @State private var search = ""
    @State private var filter: String = "All"
    @State private var editing: Transaction?
    @State private var showingAdd = false

    var filtered: [Transaction] {
        store.items.filter { tx in
            let matchFilter = filter == "All" || tx.type.rawValue == filter || tx.category == filter || tx.account == filter
            let q = search.lowercased()
            let matchSearch = q.isEmpty || tx.title.lowercased().contains(q) || tx.category.lowercased().contains(q) || tx.note.lowercased().contains(q)
            return matchFilter && matchSearch
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filtered.isEmpty {
                    ContentUnavailableView("Nothing found", systemImage: "magnifyingglass",
                                           description: Text("Try a different search or filter."))
                }
                ForEach(filtered) { tx in
                    Button { editing = tx } label: { TxRow(tx: tx, symbol: symbol) }
                        .buttonStyle(.plain)
                }
                .onDelete { store.delete(at: $0, from: filtered) }
            }
            .background(LinearGradient(colors: [Color.teal.opacity(0.16), Color.purple.opacity(0.16), Color.orange.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
            .navigationTitle("History")
            .searchable(text: $search, prompt: "Search title, category, note")
            .toolbar {
                Menu {
                    Picker("Filter", selection: $filter) {
                        Text("All").tag("All")
                        Text("Income").tag("Income")
                        Text("Expense").tag("Expense")
                        ForEach(expenseCategories + incomeCategories, id: \.self) { Text($0).tag($0) }
                        ForEach(accountNames, id: \.self) { Text($0).tag($0) }
                    }
                } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
                Button { showingAdd = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $showingAdd) { EditorView(existing: nil) }
            .sheet(item: $editing) { tx in EditorView(existing: tx) }
        }
    }
}

struct StatsView: View {
    @EnvironmentObject var store: MoneyStore
    @AppStorage("currencySymbol") private var symbol: String = "₹"

    var byCategory: [(String, Double)] {
        var dict: [String: Double] = [:]
        for tx in store.thisMonth where tx.type == .expense { dict[tx.category, default: 0] += tx.amount }
        return dict.sorted { $0.value > $1.value }.map { ($0.key, $0.value) }
    }
    var byAccount: [(String, Double)] {
        accountNames.map { name in
            (name, store.items.filter { $0.account == name }.reduce(0) { $0 + ($1.type == .income ? $1.amount : -$1.amount) })
        }
    }
    var lastSixMonths: [(String, Double, Double)] {
        let cal = Calendar.current
        let fmt = DateFormatter(); fmt.dateFormat = "MMM"
        return (0..<6).reversed().map { back in
            let d = cal.date(byAdding: .month, value: -back, to: Date()) ?? Date()
            let monthItems = store.items.filter { cal.isDate($0.date, equalTo: d, toGranularity: .month) }
            let inc = monthItems.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
            let exp = monthItems.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
            return (fmt.string(from: d), inc, exp)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("This month by category") {
                    if byCategory.isEmpty { Text("No expenses this month yet.").foregroundStyle(.secondary) }
                    ForEach(byCategory, id: \.0) { name, total in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label(name, systemImage: categoryIcon(name))
                                Spacer()
                                Text(money(total, symbol: symbol)).fontWeight(.semibold)
                                if store.monthExpense > 0 {
                                    Text("\(Int(total / store.monthExpense * 100))%").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            ProgressView(value: store.monthExpense > 0 ? total / store.monthExpense : 0).tint(.orange)
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section("Last 6 months") {
                    let maxVal = max(lastSixMonths.map { max($0.1, $0.2) }.max() ?? 1, 1)
                    ForEach(lastSixMonths, id: \.0) { month, inc, exp in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(month).font(.subheadline.weight(.semibold))
                            HStack(spacing: 6) {
                                Text("In").font(.caption2).frame(width: 26, alignment: .leading)
                                ProgressView(value: inc / maxVal).tint(.green)
                                Text(money(inc, symbol: symbol)).font(.caption)
                            }
                            HStack(spacing: 6) {
                                Text("Out").font(.caption2).frame(width: 26, alignment: .leading)
                                ProgressView(value: exp / maxVal).tint(.orange)
                                Text(money(exp, symbol: symbol)).font(.caption)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
                Section("Account balances") {
                    ForEach(byAccount, id: \.0) { name, total in
                        HStack {
                            Label(name, systemImage: "wallet.pass.fill")
                            Spacer()
                            Text(money(total, symbol: symbol))
                                .foregroundStyle(total < 0 ? Color.red : Color.primary)
                        }
                    }
                }
                Section("Summary") {
                    LabeledContent("Saved this month", value: money(store.monthIncome - store.monthExpense, symbol: symbol))
                    LabeledContent("Total entries", value: "\(store.items.count)")
                    LabeledContent("Monthly recurring", value: "\(store.items.filter { $0.recurring }.count)")
                }
            }
            .background(LinearGradient(colors: [Color.teal.opacity(0.16), Color.purple.opacity(0.16), Color.orange.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
            .navigationTitle("Stats")
        }
    }
}

struct MoreView: View {
    @EnvironmentObject var store: MoneyStore
    @AppStorage("monthlyBudget") private var budget: Double = 30000
    @AppStorage("currencySymbol") private var symbol: String = "₹"
    @State private var confirmClear = false

    var csvText: String {
        var lines = ["Date,Title,Type,Category,Account,Amount,Note,Recurring"]
        let fmt = DateFormatter(); fmt.dateFormat = "yyyy-MM-dd"
        for tx in store.items {
            let title = tx.title.replacingOccurrences(of: ",", with: " ")
            let note = tx.note.replacingOccurrences(of: ",", with: " ")
            lines.append("\(fmt.string(from: tx.date)),\(title),\(tx.type.rawValue),\(tx.category),\(tx.account),\(tx.amount),\(note),\(tx.recurring)")
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Monthly budget") {
                    Stepper(value: $budget, in: 1000...500000, step: 1000) {
                        Text(money(budget, symbol: symbol))
                    }
                }
                Section("Currency") {
                    Picker("Symbol", selection: $symbol) {
                        Text("₹ Rupee").tag("₹")
                        Text("$ Dollar").tag("$")
                        Text("€ Euro").tag("€")
                        Text("£ Pound").tag("£")
                    }
                }
                Section("Your data") {
                    ShareLink(item: csvText) {
                        Label("Export CSV", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { confirmClear = true } label: {
                        Label("Delete all entries", systemImage: "trash")
                    }
                }
                Section("About") {
                    LabeledContent("App", value: "Selavu Diary v1.0.0")
                    LabeledContent("By", value: "Workflow Tamizha")
                    Text("Free forever. No login, no payments, no tracking. Everything is stored only on this iPhone.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .background(LinearGradient(colors: [Color.teal.opacity(0.16), Color.purple.opacity(0.16), Color.orange.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
            .navigationTitle("More")
            .confirmationDialog("Delete all entries?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { store.clearAll() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}

struct EditorView: View {
    @EnvironmentObject var store: MoneyStore
    @Environment(\.dismiss) var dismiss
    let existing: Transaction?

    @State private var title = ""
    @State private var amountText = ""
    @State private var type: TxType = .expense
    @State private var category = "Food"
    @State private var account = "UPI"
    @State private var date = Date()
    @State private var note = ""
    @State private var recurring = false

    var categories: [String] { type == .expense ? expenseCategories : incomeCategories }
    var amount: Double { Double(amountText) ?? 0 }
    var valid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0 }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $type) {
                    ForEach(TxType.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: type) { _, newValue in
                    category = newValue == .expense ? "Food" : "Salary"
                }
                TextField("Title (e.g. Groceries)", text: $title)
                TextField("Amount", text: $amountText).keyboardType(.decimalPad)
                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { Label($0, systemImage: categoryIcon($0)).tag($0) }
                }
                Picker("Account", selection: $account) {
                    ForEach(accountNames, id: \.self) { Text($0).tag($0) }
                }
                DatePicker("Date", selection: $date, displayedComponents: .date)
                TextField("Note (optional)", text: $note)
                Toggle("Monthly recurring", isOn: $recurring)
            }
            .navigationTitle(existing == nil ? "Add entry" : "Edit entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tx = Transaction(id: existing?.id ?? UUID(),
                                             title: title.trimmingCharacters(in: .whitespaces),
                                             amount: amount, type: type, category: category,
                                             account: account, date: date, note: note, recurring: recurring)
                        if existing == nil { store.add(tx) } else { store.update(tx) }
                        dismiss()
                    }
                    .disabled(!valid)
                }
            }
            .onAppear {
                if let e = existing {
                    title = e.title; amountText = "\(e.amount)"; type = e.type
                    category = e.category; account = e.account; date = e.date
                    note = e.note; recurring = e.recurring
                }
            }
        }
    }
}
