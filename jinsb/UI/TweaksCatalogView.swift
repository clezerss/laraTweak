import SwiftUI
import UIKit

struct TweakItem: Identifiable, Codable, Hashable {
    var id: String { name }
    let name: String
    let desc: String
    let icon: String
    var version: String
    var category: String
    var installed: Bool
    var enabled: Bool
    var hasUpdate: Bool
}

enum TweakFilter: String, CaseIterable {
    case all = "Все"
    case installed = "Установленные"
    case notInstalled = "Не установленные"
}

@MainActor
final class TweaksStore: ObservableObject {
    @Published var items: [TweakItem] = []
    @Published var query: String = ""
    @Published var filter: TweakFilter = .all
    @Published var selected: TweakItem? = nil
    @Published var message: String? = nil

    private let key = "lara.catalog.items"

    init() { load() }

    func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([TweakItem].self, from: data), !decoded.isEmpty {
            items = decoded
        } else {
            items = [
                TweakItem(name: "NetHUD", desc: "Скорость сети в статус-баре", icon: "antenna.radiowaves.left.and.right", version: "1.0", category: "System", installed: true, enabled: true, hasUpdate: false),
                TweakItem(name: "2nd", desc: "Дата под часами в статус-баре", icon: "clock.fill", version: "1.0", category: "System", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "MilkyWay", desc: "Окна приложений (multitasking)", icon: "macwindow.on.rectangle", version: "1.0", category: "System", installed: true, enabled: true, hasUpdate: true),
                TweakItem(name: "Atria", desc: "Layout домашнего экрана", icon: "square.grid.3x3.fill", version: "1.0", category: "Home", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "Cylinder", desc: "Анимации страниц иконок", icon: "circle.hexagongrid.fill", version: "1.2", category: "Home", installed: true, enabled: true, hasUpdate: false),
                TweakItem(name: "Themes", desc: "Темы иконок (SnowBoard/Anemone)", icon: "paintbrush.fill", version: "1.0", category: "UI", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "Fonts", desc: "Системные и кастомные шрифты", icon: "textformat", version: "1.0", category: "UI", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "KeyboardStyle", desc: "Стиль клавиатуры во всех приложениях", icon: "keyboard.fill", version: "1.0", category: "UI", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "ClipLog", desc: "История буфера обмена", icon: "doc.on.clipboard.fill", version: "1.0", category: "Utility", installed: false, enabled: false, hasUpdate: false),
                TweakItem(name: "Dock5", desc: "5 иконок в доке (iPhone Duo)", icon: "dock.rectangle", version: "1.0", category: "Home", installed: false, enabled: false, hasUpdate: false)
            ]
            save()
        }
        syncInstalledStore()
    }

    var filtered: [TweakItem] {
        var list = items
        switch filter {
        case .all: break
        case .installed: list = list.filter { $0.installed }
        case .notInstalled: list = list.filter { !$0.installed }
        }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !q.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(q) || $0.desc.localizedCaseInsensitiveContains(q) || $0.category.localizedCaseInsensitiveContains(q) }
        }
        return list
    }

    func primaryAction(for item: TweakItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        if items[idx].installed {
            if items[idx].hasUpdate {
                items[idx].hasUpdate = false
                items[idx].version = bumpVersion(items[idx].version)
                message = "\(items[idx].name) обновлён."
            } else {
                selected = items[idx] // open settings
            }
        } else {
            items[idx].installed = true
            items[idx].enabled = true
            message = "\(items[idx].name) установлен."
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        save()
        syncInstalledStore()
    }

    func toggleEnabled(_ item: TweakItem, value: Bool) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].enabled = value
        save(); syncInstalledStore()
    }

    func uninstall(_ item: TweakItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].installed = false
        items[idx].enabled = false
        items[idx].hasUpdate = false
        selected = nil
        message = "\(items[idx].name) удалён."
        save(); syncInstalledStore()
    }

    func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func syncInstalledStore() {
        let installed = items.filter { $0.installed }.map {
            InstalledTweak(name: $0.name, enabled: $0.enabled, version: $0.version, note: $0.enabled ? "Активен • \($0.desc)" : "Выключен • \($0.desc)")
        }
        if let data = try? JSONEncoder().encode(installed) {
            UserDefaults.standard.set(data, forKey: "lara.installed.items")
        }
        UserDefaults.standard.set(installed.filter{$0.enabled}.map{$0.name}, forKey: "lara.installed.tweaks")
        UserDefaults.standard.set(items.filter{$0.installed}.count, forKey: "lara.installed.count")
    }

    private func bumpVersion(_ v: String) -> String {
        let parts = v.split(separator: ".").compactMap { Int($0) }
        if parts.count >= 2 { return "\(parts[0]).\(parts[1] + 1)" }
        if parts.count == 1 { return "\(parts[0]).1" }
        return "1.0.1"
    }
}

struct TweaksCatalogView: View {
    @StateObject private var store = TweaksStore()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tweaks").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                        Text("Каталог, установка и настройки").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                    }
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.message = "Каталог обновлён."
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(LaraTheme.purple)
                            .frame(width: 40, height: 40)
                            .background(LaraTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressScale())
                }
                .padding(.top, 14)

                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(LaraTheme.muted)
                    TextField("Поиск твиков…", text: $store.query)
                        .foregroundStyle(LaraTheme.text)
                }
                .padding(14)
                .background(LaraTheme.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(LaraTheme.line))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Picker("Фильтр", selection: $store.filter) {
                    ForEach(TweakFilter.allCases, id: \.self) { f in
                        Text(f.rawValue).tag(f)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Каталог")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))
                    Spacer()
                    Text("\(store.filtered.count)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(LaraTheme.muted)
                }

                ForEach(store.filtered) { item in
                    tweakRow(item)
                }

                if store.filtered.isEmpty {
                    LaraCard {
                        Text("Ничего не найдено. Попробуй другой фильтр или поиск.")
                            .font(.system(size: 14)).foregroundStyle(LaraTheme.muted)
                    }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
        }
        .sheet(item: $store.selected) { item in
            TweakSettingsSheet(item: item, store: store)
                .presentationDetents([.medium, .large])
                .presentationBackground(LaraTheme.bg2)
        }
        .alert("laraTweak", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("OK", role: .cancel) { store.message = nil }
        } message: { Text(store.message ?? "") }
    }

    private func tweakRow(_ item: TweakItem) -> some View {
        LaraCard(padding: 14) {
            HStack(spacing: 14) {
                Image(systemName: item.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color(red:0.82, green:0.73, blue:1.0))
                    .frame(width: 42, height: 42)
                    .background(Color(red:0.12, green:0.09, blue:0.19))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name).font(.system(size: 15, weight: .bold)).foregroundStyle(LaraTheme.text)
                    Text(item.desc).font(.system(size: 12)).foregroundStyle(LaraTheme.muted).lineLimit(2)
                    Text(item.installed ? (item.enabled ? "Установлен • включён" : "Установлен • выключен") : "Не установлен")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(item.installed ? LaraTheme.good : LaraTheme.muted)
                }
                Spacer()
                Button {
                    store.primaryAction(for: item)
                } label: {
                    Text(buttonTitle(for: item))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(buttonColor(for: item))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(buttonColor(for: item).opacity(0.14))
                        .clipShape(Capsule())
                }
                .buttonStyle(PressScale())
            }
        }
        .onTapGesture {
            if item.installed { store.selected = item }
        }
    }

    private func buttonTitle(for item: TweakItem) -> String {
        if !item.installed { return "Get" }
        if item.hasUpdate { return "Update" }
        return "Настроить"
    }

    private func buttonColor(for item: TweakItem) -> Color {
        if !item.installed { return LaraTheme.purple }
        if item.hasUpdate { return LaraTheme.warn }
        return LaraTheme.good
    }
}

struct TweakSettingsSheet: View {
    let item: TweakItem
    @ObservedObject var store: TweaksStore
    @Environment(\.dismiss) private var dismiss
    @State private var enabled: Bool = true
    @State private var optionA: Bool = true
    @State private var optionB: Bool = false
    @State private var intensity: Double = 0.7

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Color.white.opacity(0.15)).frame(width: 42, height: 5).frame(maxWidth: .infinity).padding(.top, 8)
                Text(item.name)
                    .font(.system(size: 28, weight: .bold)).foregroundStyle(LaraTheme.text)
                Text(item.desc)
                    .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)

                LaraCard {
                    Toggle("Включить твик", isOn: $enabled)
                        .tint(LaraTheme.purple2)
                        .foregroundStyle(LaraTheme.text)
                        .onChange(of: enabled) { _, v in store.toggleEnabled(item, value: v) }
                }

                LaraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Настройки")
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(LaraTheme.text)
                        Toggle("Опция A (основная)", isOn: $optionA).tint(LaraTheme.purple2).foregroundStyle(LaraTheme.text)
                        Toggle("Опция B (доп.)", isOn: $optionB).tint(LaraTheme.purple2).foregroundStyle(LaraTheme.text)
                        VStack(alignment: .leading) {
                            Text("Интенсивность: \(Int(intensity*100))%")
                                .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                            Slider(value: $intensity, in: 0...1).tint(LaraTheme.purple)
                        }
                    }
                }

                Button(role: .destructive) {
                    store.uninstall(item)
                    dismiss()
                } label: {
                    Text("Удалить твик")
                        .font(.system(size: 15, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(LaraTheme.bad.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(PressScale())
            }
            .padding(18)
        }
        .onAppear { enabled = item.enabled }
    }
}
