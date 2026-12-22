import SwiftUI

// Selavu Diary — original free money diary. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

// MARK: - Model (unchanged data & storage)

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

func money(_ v: Double, symbol: String) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.maximumFractionDigits = v.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
    return symbol + (f.string(from: NSNumber(value: v)) ?? "\(v)")
}

// MARK: - Original premium design system

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

enum SD {
    static let ink = Color(hex: 0x0B1026)
    static let violet = Color(hex: 0x7C3AED)
    static let indigo = Color(hex: 0x4F46E5)
    static let teal = Color(hex: 0x14B8A6)
    static let cyan = Color(hex: 0x22D3EE)
    static let mint = Color(hex: 0x34D399)
    static let coral = Color(hex: 0xFB7185)
    static let pink = Color(hex: 0xEC4899)
    static let amber = Color(hex: 0xF59E0B)
    static let orange = Color(hex: 0xF97316)
    static let hero = LinearGradient(colors: [Color(hex: 0x0F766E), Color(hex: 0x2563EB), Color(hex: 0x7C3AED), Color(hex: 0xDB2777)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
    static let accent = LinearGradient(colors: [cyan, violet, pink], startPoint: .leading, endPoint: .trailing)
    static let income = LinearGradient(colors: [mint, teal], startPoint: .leading, endPoint: .trailing)
    static let expense = LinearGradient(colors: [amber, orange, coral], startPoint: .leading, endPoint: .trailing)
}

func categoryColors(_ c: String) -> [Color] {
    switch c {
    case "Food": return [Color(hex: 0xF97316), Color(hex: 0xEF4444)]
    case "Groceries": return [Color(hex: 0x22C55E), Color(hex: 0x14B8A6)]
    case "Travel": return [Color(hex: 0x38BDF8), Color(hex: 0x6366F1)]
    case "Bills": return [Color(hex: 0xFACC15), Color(hex: 0xF97316)]
    case "Shopping": return [Color(hex: 0xEC4899), Color(hex: 0xA855F7)]
    case "Health": return [Color(hex: 0xFB7185), Color(hex: 0xE11D48)]
    case "Education": return [Color(hex: 0x818CF8), Color(hex: 0x2563EB)]
    case "Entertainment": return [Color(hex: 0xC084FC), Color(hex: 0xEC4899)]
    case "Rent": return [Color(hex: 0x2DD4BF), Color(hex: 0x0EA5E9)]
    case "Salary": return [Color(hex: 0x34D399), Color(hex: 0x059669)]
    case "Business": return [Color(hex: 0x60A5FA), Color(hex: 0x7C3AED)]
    case "Freelance": return [Color(hex: 0x22D3EE), Color(hex: 0x3B82F6)]
    case "Interest": return [Color(hex: 0xA3E635), Color(hex: 0x16A34A)]
    case "Gift": return [Color(hex: 0xF472B6), Color(hex: 0xFB923C)]
    default: return [Color(hex: 0x94A3B8), Color(hex: 0x64748B)]
    }
}
func categoryGradient(_ c: String) -> LinearGradient {
    LinearGradient(colors: categoryColors(c), startPoint: .topLeading, endPoint: .bottomTrailing)
}
func accountIcon(_ a: String) -> String {
    switch a {
    case "Cash": return "banknote.fill"
    case "UPI": return "qrcode"
    case "Bank": return "building.columns.fill"
    case "Card": return "creditcard.fill"
    default: return "wallet.pass.fill"
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x070B1E), Color(hex: 0x131038), Color(hex: 0x0B2B33), Color(hex: 0x2A1030)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(SD.violet.opacity(0.55)).frame(width: 340, height: 340)
                .blur(radius: 90).offset(x: -150, y: -320)
            Circle().fill(SD.teal.opacity(0.45)).frame(width: 300, height: 300)
                .blur(radius: 95).offset(x: 170, y: -120)
            Circle().fill(SD.pink.opacity(0.35)).frame(width: 280, height: 280)
                .blur(radius: 100).offset(x: 140, y: 360)
            Circle().fill(SD.amber.opacity(0.22)).frame(width: 220, height: 220)
                .blur(radius: 90).offset(x: -170, y: 300)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard: ViewModifier {
    var radius: CGFloat = 24
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(LinearGradient(colors: [Color.white.opacity(0.14), Color.white.opacity(0.06)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(LinearGradient(colors: [Color.white.opacity(0.45), Color.white.opacity(0.08), SD.cyan.opacity(0.35)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }
}
extension View {
    func glassCard(radius: CGFloat = 24) -> some View { modifier(GlassCard(radius: radius)) }
}

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        HStack {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(.white)
            Spacer()
            if let trailing {
                Text(trailing).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.65))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.12)))
            }
        }
    }
}

struct GradientBar: View {
    let fraction: Double
    let gradient: LinearGradient
    var height: CGFloat = 10
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.14))
                Capsule().fill(gradient)
                    .frame(width: max(height, geo.size.width * min(max(fraction, 0), 1)))
                    .shadow(color: .white.opacity(0.25), radius: 6)
            }
        }
        .frame(height: height)
    }
}

struct Chip: View {
    let label: String
    var icon: String? = nil
    let selected: Bool
    var gradient: LinearGradient = SD.accent
    var fill: Bool = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon).font(.caption.weight(.bold)) }
                Text(label).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(selected ? Color.white : Color.white.opacity(0.75))
            .frame(maxWidth: fill ? .infinity : nil)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background {
                if selected { Capsule().fill(gradient) }
                else { Capsule().fill(Color.white.opacity(0.10)) }
            }
            .overlay(Capsule().stroke(Color.white.opacity(selected ? 0 : 0.18), lineWidth: 1))
            .shadow(color: selected ? SD.violet.opacity(0.5) : .clear, radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }
}

struct CategoryAvatar: View {
    let category: String
    var size: CGFloat = 48
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                .fill(categoryGradient(category))
                .shadow(color: categoryColors(category)[0].opacity(0.55), radius: 8, y: 4)
            RoundedRectangle(cornerRadius: size * 0.34, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center))
            Image(systemName: categoryIcon(category))
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct TxRow: View {
    let tx: Transaction
    let symbol: String
    var body: some View {
        HStack(spacing: 14) {
            CategoryAvatar(category: tx.category)
            VStack(alignment: .leading, spacing: 3) {
                Text(tx.title).font(.body.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                HStack(spacing: 5) {
                    Text(tx.category).font(.caption.weight(.bold))
                        .foregroundStyle(categoryColors(tx.category)[0])
                    Text("• \(tx.account)").font(.caption).foregroundStyle(.white.opacity(0.6))
                    if tx.recurring {
                        Label("Monthly", systemImage: "repeat")
                            .font(.caption2.weight(.bold)).foregroundStyle(SD.cyan)
                    }
                }
                Text(tx.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2).foregroundStyle(.white.opacity(0.45))
            }
            Spacer(minLength: 8)
            Text((tx.type == .income ? "+" : "−") + money(tx.amount, symbol: symbol))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(tx.type == .income ? SD.mint : SD.coral)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Capsule().fill((tx.type == .income ? SD.mint : SD.coral).opacity(0.16)))
        }
        .padding(14)
        .glassCard(radius: 20)
    }
}

struct EmptyState: View {
    let title: String
    let icon: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(SD.accent).frame(width: 72, height: 72)
                    .shadow(color: SD.violet.opacity(0.6), radius: 16, y: 8)
                Image(systemName: icon).font(.title).foregroundStyle(.white)
            }
            Text(title).font(.headline).foregroundStyle(.white)
            Text(message).font(.subheadline).foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(28).glassCard()
    }
}

// MARK: - App shell

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }
            HistoryView().tabItem { Label("History", systemImage: "list.bullet") }
            StatsView().tabItem { Label("Stats", systemImage: "chart.bar.fill") }
            MoreView().tabItem { Label("More", systemImage: "gearshape.fill") }
        }
        .tint(SD.cyan)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: MoneyStore
    @AppStorage("monthlyBudget") private var budget: Double = 30000
    @AppStorage("currencySymbol") private var symbol: String = "₹"
    @State private var showingAdd = false

    var budgetProgress: Double { budget > 0 ? min(store.monthExpense / budget, 1) : 0 }
    var saved: Double { store.monthIncome - store.monthExpense }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroCard
                    budgetCard
                    HStack(spacing: 14) {
                        miniStat(title: "Today spent", value: money(store.todayExpense, symbol: symbol),
                                 icon: "sun.max.fill", gradient: SD.expense)
                        miniStat(title: "Saved / month", value: money(saved, symbol: symbol),
                                 icon: "leaf.fill", gradient: SD.income)
                    }
                    Button { showingAdd = true } label: {
                        Label("Add income / expense", systemImage: "plus.circle.fill")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(SD.accent))
                            .shadow(color: SD.violet.opacity(0.55), radius: 16, y: 8)
                    }
                    .buttonStyle(.plain)

                    SectionHeader(title: "Recent", trailing: "\(store.items.count) entries")
                    if store.items.isEmpty {
                        EmptyState(title: "No entries yet", icon: "indianrupeesign.circle",
                                   message: "Tap + to add your first income or expense.")
                    } else {
                        VStack(spacing: 12) {
                            ForEach(Array(store.items.prefix(8))) { tx in
                                TxRow(tx: tx, symbol: symbol)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            .background(AppBackground())
            .navigationTitle("Selavu Diary")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                Button { showingAdd = true } label: {
                    Image(systemName: "plus").font(.headline.weight(.bold)).foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(SD.accent))
                        .shadow(color: SD.pink.opacity(0.5), radius: 8, y: 4)
                }
            }
            .sheet(isPresented: $showingAdd) { EditorView(existing: nil) }
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .topLeading) {
            Circle().fill(Color.white.opacity(0.16)).frame(width: 190, height: 190).offset(x: 60, y: -80)
            Circle().fill(SD.cyan.opacity(0.35)).frame(width: 110, height: 110).blur(radius: 24).offset(x: -20, y: 90)
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 1.5).frame(width: 130, height: 130).offset(x: 40, y: -40)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("✦ SELAVU DIARY")
                        .font(.caption.weight(.heavy)).tracking(1.6).foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text(Date().formatted(.dateTime.month(.abbreviated).year()))
                        .font(.caption.weight(.bold)).foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.22)))
                }
                Text("Total balance").font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.85))
                Text(money(store.balance, symbol: symbol))
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white).minimumScaleFactor(0.6).lineLimit(1)
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                HStack(spacing: 12) {
                    heroPill(title: "Income", value: money(store.monthIncome, symbol: symbol),
                             icon: "arrow.down.left", tint: SD.mint)
                    heroPill(title: "Expense", value: money(store.monthExpense, symbol: symbol),
                             icon: "arrow.up.right", tint: Color(hex: 0xFDBA74))
                }
                Text("This month • Today spent \(money(store.todayExpense, symbol: symbol))")
                    .font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(SD.hero))
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous)
            .stroke(Color.white.opacity(0.35), lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(color: SD.violet.opacity(0.55), radius: 24, y: 14)
    }

    private func heroPill(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon).font(.caption.weight(.heavy)).foregroundStyle(tint)
                .frame(width: 28, height: 28).background(Circle().fill(Color.white.opacity(0.22)))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                Text(value).font(.subheadline.weight(.bold)).foregroundStyle(.white).lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.18)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.25), lineWidth: 1))
    }

    private var budgetCard: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.14), lineWidth: 11).frame(width: 96, height: 96)
                Circle().trim(from: 0, to: budgetProgress)
                    .stroke(budgetProgress > 0.9
                            ? LinearGradient(colors: [SD.coral, Color.red], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [SD.cyan, SD.teal, SD.mint], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 11, lineCap: .round))
                    .frame(width: 96, height: 96).rotationEffect(.degrees(-90))
                    .shadow(color: SD.teal.opacity(0.6), radius: 8)
                VStack(spacing: 0) {
                    Text("\(Int(budgetProgress * 100))%").font(.headline.weight(.heavy)).foregroundStyle(.white)
                    Text("used").font(.caption2).foregroundStyle(.white.opacity(0.6))
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Monthly budget").font(.headline).foregroundStyle(.white)
                Text("\(money(store.monthExpense, symbol: symbol)) of \(money(budget, symbol: symbol))")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                GradientBar(fraction: budgetProgress,
                            gradient: budgetProgress > 0.9 ? SD.expense : SD.income, height: 9)
                Text(budgetProgress >= 1 ? "Budget full — selavu careful!" :
                     "\(money(max(budget - store.monthExpense, 0), symbol: symbol)) left this month")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(budgetProgress >= 1 ? SD.coral : SD.mint)
            }
            Spacer(minLength: 0)
        }
        .padding(20).glassCard(radius: 28)
    }

    private func miniStat(title: String, value: String, icon: String, gradient: LinearGradient) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(gradient))
            Text(value).font(.title3.weight(.heavy)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.65)
            Text(title).font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).glassCard(radius: 22)
    }
}

// MARK: - History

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
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        Chip(label: "All", icon: "square.grid.2x2.fill", selected: filter == "All") { filter = "All" }
                        Chip(label: "Income", icon: "arrow.down.left", selected: filter == "Income", gradient: SD.income) { filter = "Income" }
                        Chip(label: "Expense", icon: "arrow.up.right", selected: filter == "Expense", gradient: SD.expense) { filter = "Expense" }
                        ForEach(expenseCategories, id: \.self) { c in
                            Chip(label: c, icon: categoryIcon(c), selected: filter == c, gradient: categoryGradient(c)) { filter = c }
                        }
                        ForEach(accountNames, id: \.self) { a in
                            Chip(label: a, icon: accountIcon(a), selected: filter == a) { filter = a }
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 12)
                }
                List {
                    if filtered.isEmpty {
                        EmptyState(title: "Nothing found", icon: "magnifyingglass",
                                   message: "Try a different search or filter.")
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 18, bottom: 8, trailing: 18))
                    }
                    ForEach(filtered) { tx in
                        Button { editing = tx } label: { TxRow(tx: tx, symbol: symbol) }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 18, bottom: 6, trailing: 18))
                    }
                    .onDelete { store.delete(at: $0, from: filtered) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .background(AppBackground())
            .navigationTitle("History")
            .toolbarColorScheme(.dark, for: .navigationBar)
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
                } label: { Image(systemName: "line.3.horizontal.decrease.circle.fill").foregroundStyle(SD.cyan) }
                Button { showingAdd = true } label: {
                    Image(systemName: "plus").font(.headline.weight(.bold)).foregroundStyle(.white)
                        .frame(width: 36, height: 36).background(Circle().fill(SD.accent))
                }
            }
            .sheet(isPresented: $showingAdd) { EditorView(existing: nil) }
            .sheet(item: $editing) { tx in EditorView(existing: tx) }
        }
    }
}

// MARK: - Stats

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
            ScrollView {
                VStack(spacing: 18) {
                    summaryStrip
                    SectionHeader(title: "This month by category")
                    VStack(spacing: 16) {
                        if byCategory.isEmpty {
                            Text("No expenses this month yet.").foregroundStyle(.white.opacity(0.65))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        ForEach(byCategory, id: \.0) { name, total in
                            VStack(spacing: 8) {
                                HStack(spacing: 12) {
                                    CategoryAvatar(category: name, size: 40)
                                    Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                    Spacer()
                                    if store.monthExpense > 0 {
                                        Text("\(Int(total / store.monthExpense * 100))%")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(categoryColors(name)[0])
                                            .padding(.horizontal, 8).padding(.vertical, 4)
                                            .background(Capsule().fill(categoryColors(name)[0].opacity(0.18)))
                                    }
                                    Text(money(total, symbol: symbol)).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                                }
                                GradientBar(fraction: store.monthExpense > 0 ? total / store.monthExpense : 0,
                                            gradient: categoryGradient(name), height: 9)
                            }
                        }
                    }
                    .padding(18).glassCard()

                    SectionHeader(title: "Last 6 months")
                    VStack(spacing: 16) {
                        let maxVal = max(lastSixMonths.map { max($0.1, $0.2) }.max() ?? 1, 1)
                        ForEach(Array(lastSixMonths.enumerated()), id: \.offset) { _, entry in
                            VStack(alignment: .leading, spacing: 7) {
                                Text(entry.0).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                                monthBar(label: "In", value: entry.1, maxVal: maxVal, gradient: SD.income)
                                monthBar(label: "Out", value: entry.2, maxVal: maxVal, gradient: SD.expense)
                            }
                        }
                    }
                    .padding(18).glassCard()

                    SectionHeader(title: "Account balances")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(byAccount, id: \.0) { name, total in
                            VStack(alignment: .leading, spacing: 10) {
                                Image(systemName: accountIcon(name))
                                    .font(.subheadline.weight(.bold)).foregroundStyle(.white)
                                    .frame(width: 38, height: 38)
                                    .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(SD.hero))
                                Text(money(total, symbol: symbol))
                                    .font(.headline.weight(.heavy))
                                    .foregroundStyle(total < 0 ? SD.coral : .white)
                                    .lineLimit(1).minimumScaleFactor(0.65)
                                Text(name).font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.65))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16).glassCard(radius: 22)
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            .background(AppBackground())
            .navigationTitle("Stats")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var summaryStrip: some View {
        HStack(spacing: 14) {
            summaryCell(title: "Saved this month",
                        value: money(store.monthIncome - store.monthExpense, symbol: symbol), gradient: SD.income)
            summaryCell(title: "Total entries", value: "\(store.items.count)", gradient: SD.accent)
            summaryCell(title: "Monthly recurring",
                        value: "\(store.items.filter { $0.recurring }.count)", gradient: SD.expense)
        }
    }
    private func summaryCell(title: String, value: String, gradient: LinearGradient) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Capsule().fill(gradient).frame(width: 34, height: 6)
            Text(value).font(.title3.weight(.heavy)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.55)
            Text(title).font(.caption2.weight(.medium)).foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).glassCard(radius: 20)
    }
    private func monthBar(label: String, value: Double, maxVal: Double, gradient: LinearGradient) -> some View {
        HStack(spacing: 8) {
            Text(label).font(.caption2.weight(.bold)).foregroundStyle(.white.opacity(0.6))
                .frame(width: 26, alignment: .leading)
            GradientBar(fraction: value / maxVal, gradient: gradient, height: 8)
            Text(money(value, symbol: symbol)).font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.85))
                .frame(minWidth: 62, alignment: .trailing)
        }
    }
}

// MARK: - More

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
            ScrollView {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Monthly budget", systemImage: "target")
                            .font(.headline).foregroundStyle(.white)
                        HStack {
                            Text(money(budget, symbol: symbol))
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundStyle(SD.cyan)
                            Spacer()
                            Stepper("", value: $budget, in: 1000...500000, step: 1000)
                                .labelsHidden().tint(SD.teal)
                        }
                        GradientBar(fraction: budget > 0 ? min(store.monthExpense / budget, 1) : 0,
                                    gradient: SD.income)
                        Text("\(money(store.monthExpense, symbol: symbol)) spent this month")
                            .font(.caption).foregroundStyle(.white.opacity(0.65))
                    }
                    .padding(20).glassCard()

                    VStack(alignment: .leading, spacing: 14) {
                        Label("Currency", systemImage: "indianrupeesign.circle.fill")
                            .font(.headline).foregroundStyle(.white)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 10)], spacing: 10) {
                            ForEach([("₹", "Rupee"), ("$", "Dollar"), ("€", "Euro"), ("£", "Pound")], id: \.0) { sym, name in
                                Chip(label: "\(sym) \(name)", selected: symbol == sym, fill: true) { symbol = sym }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20).glassCard()

                    VStack(spacing: 12) {
                        ShareLink(item: csvText) {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                                .font(.headline).foregroundStyle(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 15)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(SD.accent))
                                .shadow(color: SD.violet.opacity(0.5), radius: 12, y: 6)
                        }
                        Button(role: .destructive) { confirmClear = true } label: {
                            Label("Delete all entries", systemImage: "trash.fill")
                                .font(.headline).foregroundStyle(SD.coral)
                                .frame(maxWidth: .infinity).padding(.vertical, 15)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(SD.coral.opacity(0.14)))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(SD.coral.opacity(0.45), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18).glassCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Image(systemName: "book.closed.fill").foregroundStyle(.white)
                                .frame(width: 42, height: 42)
                                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(SD.hero))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Selavu Diary v1.0.0").font(.headline).foregroundStyle(.white)
                                Text("By Workflow Tamizha").font(.caption).foregroundStyle(.white.opacity(0.65))
                            }
                        }
                        Text("Free forever. No login, no payments, no tracking. Everything is stored only on this iPhone.")
                            .font(.footnote).foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20).glassCard()
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            .background(AppBackground())
            .navigationTitle("More")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .confirmationDialog("Delete all entries?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) { store.clearAll() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}

// MARK: - Editor

struct EditorView: View {
    @EnvironmentObject var store: MoneyStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("currencySymbol") private var symbol: String = "₹"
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
    var typeGradient: LinearGradient { type == .income ? SD.income : SD.expense }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // Type switch
                    HStack(spacing: 6) {
                        ForEach(TxType.allCases) { t in
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    type = t
                                    category = t == .expense ? "Food" : "Salary"
                                }
                            } label: {
                                Label(t.rawValue, systemImage: t == .income ? "arrow.down.left" : "arrow.up.right")
                                    .font(.headline)
                                    .foregroundStyle(type == t ? .white : .white.opacity(0.65))
                                    .frame(maxWidth: .infinity).padding(.vertical, 13)
                                    .background {
                                        if type == t {
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .fill(t == .income ? SD.income : SD.expense)
                                                .shadow(color: (t == .income ? SD.teal : SD.orange).opacity(0.55), radius: 10, y: 5)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(6).glassCard(radius: 22)

                    // Amount hero
                    VStack(spacing: 6) {
                        Text(type == .income ? "AMOUNT RECEIVED" : "AMOUNT SPENT")
                            .font(.caption.weight(.heavy)).tracking(1.4).foregroundStyle(.white.opacity(0.7))
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(symbol).font(.title.weight(.bold)).foregroundStyle(.white.opacity(0.8))
                            TextField("0", text: $amountText)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 46, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .frame(minWidth: 170)
                                .tint(SD.cyan)
                        }
                        Capsule().fill(typeGradient).frame(width: 120, height: 5)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 22).padding(.horizontal, 18)
                    .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(SD.hero))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.3), lineWidth: 1))
                    .shadow(color: SD.violet.opacity(0.45), radius: 18, y: 10)

                    fieldCard(label: "Title", icon: "pencil.line") {
                        TextField("e.g. Groceries", text: $title)
                            .foregroundStyle(.white).tint(SD.cyan)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Category", systemImage: "square.grid.2x2.fill")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white.opacity(0.85))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                            ForEach(categories, id: \.self) { c in
                                Chip(label: c, icon: categoryIcon(c), selected: category == c,
                                     gradient: categoryGradient(c), fill: true) { category = c }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18).glassCard()

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Account", systemImage: "wallet.pass.fill")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.white.opacity(0.85))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                            ForEach(accountNames, id: \.self) { a in
                                Chip(label: a, icon: accountIcon(a), selected: account == a, fill: true) { account = a }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18).glassCard()

                    VStack(spacing: 14) {
                        HStack {
                            Label("Date", systemImage: "calendar")
                                .font(.subheadline.weight(.bold)).foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .labelsHidden().tint(SD.cyan).colorScheme(.dark)
                        }
                        Divider().background(Color.white.opacity(0.15))
                        HStack(spacing: 12) {
                            Image(systemName: "note.text").foregroundStyle(SD.amber)
                            TextField("Note (optional)", text: $note)
                                .foregroundStyle(.white).tint(SD.cyan)
                        }
                        Divider().background(Color.white.opacity(0.15))
                        Toggle(isOn: $recurring) {
                            Label("Monthly recurring", systemImage: "repeat")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                        }
                        .tint(SD.teal)
                    }
                    .padding(18).glassCard()

                    Button { save() } label: {
                        Label(existing == nil ? "Save entry" : "Update entry", systemImage: "checkmark.circle.fill")
                            .font(.headline).foregroundStyle(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(valid ? typeGradient : LinearGradient(colors: [.gray.opacity(0.5), .gray.opacity(0.35)], startPoint: .leading, endPoint: .trailing)))
                            .shadow(color: valid ? (type == .income ? SD.teal : SD.orange).opacity(0.55) : .clear, radius: 16, y: 8)
                    }
                    .buttonStyle(.plain)
                    .disabled(!valid)
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            .background(AppBackground())
            .navigationTitle(existing == nil ? "Add entry" : "Edit entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(.white.opacity(0.85))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.fontWeight(.bold).disabled(!valid)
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
        .preferredColorScheme(.dark)
    }

    private func save() {
        let tx = Transaction(id: existing?.id ?? UUID(),
                             title: title.trimmingCharacters(in: .whitespaces),
                             amount: amount, type: type, category: category,
                             account: account, date: date, note: note, recurring: recurring)
        if existing == nil { store.add(tx) } else { store.update(tx) }
        dismiss()
    }

    private func fieldCard<Content: View>(label: String, icon: String,
                                          @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(label, systemImage: icon)
                .font(.subheadline.weight(.bold)).foregroundStyle(.white.opacity(0.85))
            content().font(.body.weight(.medium))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).glassCard()
    }
}
