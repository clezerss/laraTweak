import SwiftUI
import UIKit

struct RepoItem: Identifiable, Codable, Hashable {
    var id: String { url }
    let url: String
    var name: String
    var status: String
}

@MainActor
final class SourcesStore: ObservableObject {
    @Published var repos: [RepoItem] = []
    @Published var urlInput: String = ""
    @Published var message: String? = nil

    private let key = "lara.repos.items"

    init() { load() }

    func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([RepoItem].self, from: data), !decoded.isEmpty {
            repos = decoded
        } else {
            repos = [
                RepoItem(url: "builtin://jinsb-default-source", name: "Jinsb Built-in Source", status: "Active"),
                RepoItem(url: "https://repo.laratweak.app/index.json", name: "laraTweak Official (пример)", status: "Pending")
            ]
            save()
        }
        UserDefaults.standard.set(repos.count, forKey: "lara.repos.count")
    }

    func save() {
        if let data = try? JSONEncoder().encode(repos) {
            UserDefaults.standard.set(data, forKey: key)
        }
        UserDefaults.standard.set(repos.map { $0.url }, forKey: "lara.repos")
        UserDefaults.standard.set(repos.count, forKey: "lara.repos.count")
    }

    func add() {
        let trimmed = urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { message = "Введи URL репозитория."; return }
        guard let u = URL(string: trimmed), let scheme = u.scheme?.lowercased(), ["http","https"].contains(scheme), u.host != nil else {
            message = "Нужен нормальный http/https URL."
            return
        }
        if repos.contains(where: { $0.url.lowercased() == trimmed.lowercased() }) {
            message = "Такой репозиторий уже есть."
            return
        }
        let name = u.host ?? "Custom Source"
        repos.insert(RepoItem(url: trimmed, name: name, status: "Checking"), at: 0)
        urlInput = ""
        save()
        // lightweight reachability check
        Task { await check(url: trimmed) }
    }

    func remove(_ repo: RepoItem) {
        repos.removeAll { $0.url == repo.url }
        save()
    }

    func refreshAll() {
        for i in repos.indices { repos[i].status = "Checking" }
        save()
        let urls = repos.map { $0.url }
        Task {
            for url in urls { await check(url: url) }
            message = "Проверка репозиториев завершена."
        }
    }

    func check(url: String) async {
        guard let idx = repos.firstIndex(where: { $0.url == url }) else { return }
        if url.hasPrefix("builtin://") {
            repos[idx].status = "Active"
            repos[idx].name = "Jinsb Built-in Source"
            save()
            return
        }
        guard let u = URL(string: url) else {
            repos[idx].status = "Invalid"
            save(); return
        }
        var req = URLRequest(url: u)
        req.httpMethod = "GET"
        req.timeoutInterval = 10
        do {
            let (_, resp) = try await URLSession.shared.data(for: req)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if (200...399).contains(code) {
                repos[idx].status = "Active"
            } else {
                repos[idx].status = "HTTP \(code)"
            }
        } catch {
            repos[idx].status = "Offline/Error"
        }
        save()
    }
}

struct SourcesView: View {
    @StateObject private var store = SourcesStore()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sources").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                    Text("Менеджер репозиториев").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                }
                .padding(.top, 14)

                HStack(spacing: 10) {
                    TextField("https://example.com/repo.json", text: $store.urlInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .foregroundStyle(LaraTheme.text)
                        .padding(14)
                        .background(LaraTheme.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(LaraTheme.line))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    Button("Add") { UIImpactFeedbackGenerator(style: .light).impactOccurred(); store.add() }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 14)
                        .background(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .top, endPoint: .bottom))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .buttonStyle(PressScale())
                }

                HStack(spacing: 10) {
                    actionBtn("Refresh All", icon: "arrow.clockwise") { store.refreshAll() }
                    actionBtn("Check URL", icon: "checkmark.magnifyingglass") {
                        let u = store.urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !u.isEmpty else { store.message = "Введи URL для проверки."; return }
                        Task { await store.check(url: u); if !store.repos.contains(where: {$0.url==u}) { store.message = "Проверка выполнена (URL не добавлен в список)." } }
                    }
                }

                Text("Подключённые репозитории")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))

                ForEach(store.repos) { repo in
                    LaraCard(padding: 14) {
                        HStack(spacing: 14) {
                            Image(systemName: "shippingbox.fill")
                                .foregroundStyle(Color(red:0.82, green:0.73, blue:1.0))
                                .frame(width: 42, height: 42)
                                .background(Color(red:0.12, green:0.09, blue:0.19))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(repo.name).font(.system(size: 15, weight: .bold)).foregroundStyle(LaraTheme.text)
                                Text(repo.url).font(.system(size: 12)).foregroundStyle(LaraTheme.muted).lineLimit(1)
                            }
                            Spacer()
                            Text(repo.status)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(statusColor(repo.status))
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(statusColor(repo.status).opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .contextMenu {
                            Button("Refresh") { Task { await store.check(url: repo.url) } }
                            Button("Copy URL") { UIPasteboard.general.string = repo.url }
                            if !repo.url.hasPrefix("builtin://") {
                                Button("Remove", role: .destructive) { store.remove(repo) }
                            }
                        }
                    }
                }

                Text("Добавляй только источники, которым доверяешь.")
                    .font(.system(size: 12))
                    .foregroundStyle(LaraTheme.muted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)

                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
        }
        .alert("laraTweak", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK", role: .cancel) { store.message = nil }
        } message: { Text(store.message ?? "") }
    }

    private func actionBtn(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: { UIImpactFeedbackGenerator(style: .light).impactOccurred(); action() }) {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(LaraTheme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(LaraTheme.card)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(LaraTheme.line))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressScale())
    }

    private func statusColor(_ s: String) -> Color {
        if s == "Active" { return LaraTheme.good }
        if s == "Checking" || s == "Pending" { return LaraTheme.warn }
        return LaraTheme.bad
    }
}
