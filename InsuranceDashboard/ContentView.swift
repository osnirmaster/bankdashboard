import SwiftUI

struct AccountSummary: Decodable {
    let balance: Double
    let lastUpdate: String
    let availableLimit: Double
    let accounts: [BankAccount]
    let shortcuts: [ShortcutItem]
    let transactions: [TransactionItem]
    let futureCount: Int
}

struct BankAccount: Identifiable, Decodable {
    let id: UUID
    let name: String
    let badge: String
    let colorHex: String
}

struct ShortcutItem: Identifiable, Decodable {
    let id: UUID
    let title: String
    let systemImage: String
    let tag: String?
}

struct TransactionItem: Identifiable, Decodable {
    let id: UUID
    let title: String
    let subtitle: String
    let amount: Double
    let dateLabel: String
    let isFuture: Bool
}

enum TransactionFilter: String, CaseIterable {
    case recent = "Recentes"
    case future = "Futuros"
}

final class AccountViewModel: ObservableObject {
    @Published var summary: AccountSummary = AccountViewModel.fallback
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }

        do {
            if let remote = try await fetchFromMockServer() {
                await MainActor.run { summary = remote }
            } else {
                await MainActor.run {
                    summary = AccountViewModel.fallback
                    errorMessage = "Sem conexão com o mock server, usando dados locais."
                }
            }
        } catch {
            await MainActor.run {
                summary = AccountViewModel.fallback
                errorMessage = "Sem conexão com o mock server, usando dados locais."
            }
        }

        await MainActor.run { isLoading = false }
    }

    private func fetchFromMockServer() async throws -> AccountSummary? {
        guard let url = URL(string: "http://localhost:1080/account-summary") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 3
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
        return try JSONDecoder().decode(AccountSummary.self, from: data)
    }

    private static let fallback = AccountSummary(
        balance: 23491.06,
        lastUpdate: "19h16",
        availableLimit: 5000,
        accounts: [
            BankAccount(id: UUID(), name: "Itaú", badge: "itaú", colorHex: "0B4280"),
            BankAccount(id: UUID(), name: "XP", badge: "XP", colorHex: "34C1B5"),
            BankAccount(id: UUID(), name: "+5", badge: "+5", colorHex: "4A4A4A")
        ],
        shortcuts: [
            ShortcutItem(id: UUID(), title: "Pix e transferir", systemImage: "arrow.left.arrow.right", tag: nil),
            ShortcutItem(id: UUID(), title: "Cartões", systemImage: "creditcard", tag: nil),
            ShortcutItem(id: UUID(), title: "Conta Global", systemImage: "globe", tag: "Novo"),
            ShortcutItem(id: UUID(), title: "Investimentos", systemImage: "chart.bar.xaxis", tag: nil)
        ],
        transactions: [
            TransactionItem(
                id: UUID(),
                title: "Ontem, 24 de dezembro de 2025",
                subtitle: "Saldo do dia: R$ 23.491,06",
                amount: 0,
                dateLabel: "Ontem",
                isFuture: false
            ),
            TransactionItem(
                id: UUID(),
                title: "Pix recebido - João",
                subtitle: "R$ 350,00",
                amount: 350,
                dateLabel: "Ontem",
                isFuture: false
            ),
            TransactionItem(
                id: UUID(),
                title: "Assinatura streaming",
                subtitle: "R$ 59,90",
                amount: -59.9,
                dateLabel: "Hoje",
                isFuture: true
            )
        ],
        futureCount: 2
    )
}

struct ContentView: View {
    @StateObject private var viewModel = AccountViewModel()
    @State private var isHidden = true
    @State private var filter: TransactionFilter = .recent

    private let background = Color(.systemGray6)
    private let accent = Color(red: 1.0, green: 0.45, blue: 0.0)

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    balanceCard
                    shortcutsSection
                    transactionsSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            tabBar
        }
        .background(background)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    private var header: some View {
        HStack {
            Text("19:16")
                .font(.title2).bold()
            Spacer()
            Image(systemName: "eye\(isHidden ? ".slash" : "")")
                .font(.title3)
                .foregroundColor(.gray)
                .onTapGesture { isHidden.toggle() }
        }
        .padding(.vertical, 4)
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Saldo em conta")
                    .font(.title3.weight(.medium))
                if isHidden {
                    Text("••••")
                        .font(.title2.bold())
                } else {
                    Text(viewModel.summary.balance, format: .currency(code: "BRL"))
                        .font(.title2.bold())
                }
                Text("Atualizado às \(viewModel.summary.lastUpdate)")
                    .foregroundColor(.secondary)
                    .font(.subheadline)
            }

            divider

            row(title: "Limite da Conta disponível")

            divider

            accountsRow

            divider
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
    }

    private var accountsRow: some View {
        HStack(spacing: 12) {
            ForEach(viewModel.summary.accounts) { account in
                Text(account.badge)
                    .font(.footnote.bold())
                    .padding(10)
                    .background(Color(hex: account.colorHex))
                    .foregroundColor(.white)
                    .clipShape(Circle())
            }
            Text("Todas as contas")
                .font(.body)
                .foregroundColor(.primary)
            Spacer()
            trailingMenu
        }
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            row(title: "Cofrinhos")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.summary.shortcuts) { shortcut in
                        shortcutCard(shortcut)
                    }
                }
                .padding(.trailing, 8)
            }
        }
        .padding(.top, 8)
    }

    private func shortcutCard(_ shortcut: ShortcutItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: shortcut.systemImage)
                    .font(.headline)
                    .foregroundColor(accent)
                Spacer()
                if let tag = shortcut.tag {
                    Text(tag)
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
            }
            Text(shortcut.title)
                .font(.body.bold())
                .foregroundColor(.primary)
            Spacer(minLength: 4)
        }
        .padding(14)
        .frame(width: 150, height: 110, alignment: .topLeading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 6, y: 2)
    }

    private var transactionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Lançamentos")
                    .font(.title3.bold())
                Spacer()
                Image(systemName: "square.and.arrow.down")
                Image(systemName: "slider.horizontal.3")
                Image(systemName: "magnifyingglass")
            }
            .foregroundColor(.primary)

            filtersRow

            if viewModel.isLoading {
                ProgressView()
            }
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundColor(.orange)
            }

            ForEach(filteredTransactions) { tx in
                transactionRow(tx)
                divider
            }
        }
        .padding(.vertical, 8)
    }

    private var filtersRow: some View {
        HStack(spacing: 20) {
            filterButton(.recent)
            filterButton(.future, badge: viewModel.summary.futureCount)
            Spacer()
        }
    }

    private func filterButton(_ filter: TransactionFilter, badge: Int? = nil) -> some View {
        Button {
            self.filter = filter
        } label: {
            HStack(spacing: 6) {
                Text(filter.rawValue)
                    .font(.headline)
                    .foregroundColor(self.filter == filter ? .primary : .secondary)
                if let badge, badge > 0 {
                    Text("\(badge)")
                        .font(.subheadline.bold())
                        .padding(6)
                        .background(accent)
                        .foregroundColor(.white)
                        .clipShape(Circle())
                }
            }
            .padding(.vertical, 6)
            .overlay(alignment: .bottom) {
                if self.filter == filter {
                    Rectangle()
                        .fill(accent)
                        .frame(height: 3)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func transactionRow(_ tx: TransactionItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tx.title)
                .font(.headline)
            Text(tx.subtitle)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var tabBar: some View {
        HStack {
            tabItem(title: "Início", systemImage: "house", active: false)
            tabItem(title: "Extrato", systemImage: "list.bullet.rectangle", active: true)
            tabItem(title: "Pagamentos", systemImage: "arrow.right.arrow.left", active: false)
            tabItem(title: "Pra você", systemImage: "gift", active: false)
            tabItem(title: "Menu", systemImage: "square.grid.2x2", active: false)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white)
        .overlay(Divider(), alignment: .top)
    }

    private func tabItem(title: String, systemImage: String, active: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.title3)
            Text(title)
                .font(.footnote)
        }
        .foregroundColor(active ? accent : .gray)
        .frame(maxWidth: .infinity)
    }

    private func row(title: String) -> some View {
        HStack {
            Text(title)
                .font(.body.weight(.medium))
            Spacer()
            trailingMenu
        }
    }

    private var trailingMenu: some View {
        HStack(spacing: 12) {
            Image(systemName: "ellipsis")
            Image(systemName: "chevron.right")
        }
        .foregroundColor(.gray)
        .font(.body)
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.2))
            .frame(height: 1)
    }

    private var filteredTransactions: [TransactionItem] {
        viewModel.summary.transactions.filter { tx in
            filter == .recent ? !tx.isFuture : tx.isFuture
        }
    }
}

private extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgb: UInt64 = 0
        scanner.scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255.0
        let g = Double((rgb >> 8) & 0xFF) / 255.0
        let b = Double(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .preferredColorScheme(.light)
    }
}
