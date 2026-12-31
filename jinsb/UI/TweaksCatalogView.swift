import SwiftUI
import UIKit

struct TweakSetting: Identifiable, Codable, Hashable {
    var id: String { key }
    let key: String
    var title: String
    var type: String // toggle, slider
    var boolValue: Bool
    var doubleValue: Double
}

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
    var settings: [TweakSetting]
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

    private let key = "lara.catalog.items.v2"

    init() { load() }

    func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([TweakItem].self, from: data), !decoded.isEmpty {
            items = decoded
            // merge any new tweaks from defaults (upgrade-safe)
            let defaults = Self.defaultItems()
            var changed = false
            for def in defaults {
                if !items.contains(where: { $0.name == def.name }) { items.append(def); changed = true }
                if let idx = items.firstIndex(where: { $0.name == def.name }), items[idx].settings.isEmpty {
                    items[idx].settings = def.settings; changed = true
                }
            }
            if changed { save() }
        } else {
            items = Self.defaultItems()
            save()
        }
        syncInstalledStore()
    }

    static func defaultItems() -> [TweakItem] {
        func t(_ name: String, _ desc: String, _ icon: String, _ ver: String, _ cat: String, installed: Bool=false, enabled: Bool=false, update: Bool=false, settings: [TweakSetting]) -> TweakItem {
            TweakItem(name: name, desc: desc, icon: icon, version: ver, category: cat, installed: installed, enabled: enabled, hasUpdate: update, settings: settings)
        }
        func tg(_ key:String,_ title:String,_ on:Bool=true) -> TweakSetting { TweakSetting(key:key,title:title,type:"toggle",boolValue:on,doubleValue:0) }
        func sl(_ key:String,_ title:String,_ v:Double) -> TweakSetting { TweakSetting(key:key,title:title,type:"slider",boolValue:on ? true:true,doubleValue:v) }

        // Только реальные твики из базы jinsb (рабочие при успешном inject на совместимом устройстве).
        return [
            t("NetHUD", "Скорость сети в статус-баре", "antenna.radiowaves.left.and.right", "1.0", "System", installed:true, enabled:true, settings:[
                TweakSetting(key:"form",title:"Layout (Automatic/Beside/Top)",type:"toggle",boolValue:true,doubleValue:0),
                sl("fontSize","Размер текста",0.35),
                sl("topOffset","Отступ сверху",0.05)
            ]),
            t("2nd", "Дата под часами в статус-баре", "clock.fill", "1.0", "System", settings:[
                tg("showDate","Показывать дату",true),
                sl("timeSize","Размер времени",0.45),
                sl("dateSize","Размер даты",0.25)
            ]),
            t("MilkyWay", "Окна приложений (multitasking)", "macwindow.on.rectangle", "1.0", "System", installed:true, enabled:true, update:false, settings:[
                tg("enabled","Включить MilkyWay",true),
                tg("gestures","Жесты управления",true),
                sl("scale","Размер окна",0.7)
            ]),
            t("Atria", "Layout домашнего экрана", "square.grid.3x3.fill", "1.0", "Home", settings:[
                tg("hideLabels","Скрыть названия иконок",true),
                tg("hideLabelsFolders","Скрыть названия в папках",true),
                tg("hideLabelsAppLibrary","Скрыть названия в App Library",true),
                tg("showWelcome","Welcome текст",true)
            ]),
            t("Cylinder", "Анимации страниц иконок", "circle.hexagongrid.fill", "1.2", "Home", installed:true, enabled:true, settings:[
                tg("enabled","Включить Cylinder",true),
                tg("random","Случайный эффект",false),
                sl("speed","Скорость анимации",0.6)
            ]),
            t("Dock5", "5 иконок в доке (iPhone Duo)", "dock.rectangle", "1.0", "Home", settings:[
                tg("enabled","Включить Dock5",true),
                sl("spacing","Отступ иконок",0.5)
            ]),
            t("DuoMirror", "Режим для левой руки / Reachability", "rectangle.lefthalf.inset.filled", "1.0", "System", settings:[
                tg("leftHanded","Dock слева",true),
                tg("moveGrid","Сдвинуть сетку",true),
                tg("reach","Reachability",true),
                sl("reachEdge","Ширина края",0.5)
            ]),
            t("RealActionButton", "Настройка Action Button", "button.programmable", "1.0", "System", settings:[
                tg("enabled","Включить RealActionButton",true),
                sl("timeout","Время второго нажатия",0.25)
            ]),
            t("ClipLog", "История буфера обмена", "doc.on.clipboard.fill", "1.0", "Utility", settings:[
                tg("images","Сохранять картинки",true),
                tg("paste","Вставлять сразу",true),
                sl("items","Лимит записей",0.33)
            ]),
            t("Themes", "Темы иконок (SnowBoard/Anemone)", "paintbrush.fill", "1.0", "UI", settings:[
                tg("enabled","Включить Themes",true),
                tg("mask","Маска иконок",false)
            ]),
            t("Fonts", "Системные и кастомные шрифты", "textformat", "1.0", "UI", settings:[
                tg("enabled","Включить Fonts",true),
                sl("size","Размер шрифта (%)",0.5)
            ]),
            t("KeyboardStyle", "Стиль клавиатуры во всех приложениях", "keyboard.fill", "1.0", "UI", settings:[
                tg("dark","Тёмная клавиатура",true),
                tg("glow","Подсветка клавиш",false),
                sl("opacity","Прозрачность",0.85)
            ]),
            t("ClearDock", "Убирает фон у плавающего дока", "dock.rectangle", "1.0", "Home", settings:[
                tg("enabled","Включить ClearDock",true)
            ]),
            t("LabelFade", "Скрывает/затухает подписи иконок", "textformat.size.smaller", "1.0", "UI", settings:[
                tg("hideLabels","Скрыть подписи",true),
                sl("opacity","Прозрачность подписей",0.2)
            ]),
            t("NoPageDots", "Скрывает точки страниц", "ellipsis", "1.0", "Home", settings:[
                tg("enabled","Скрыть точки страниц",true)
            ]),

            // Кастомные твики laraTweak (настройки/профили сохраняются; системный эффект зависит от поддержки движка)
            t("HyperShade", "Шторка/Control Center в стиле Xiaomi HyperOS 4", "rectangle.topthird.inset.filled", "1.0", "UI", settings:[
                tg("enabled","Включить HyperShade",true),
                tg("blur","Размытие фона",true),
                tg("bigTiles","Большие плитки",true),
                tg("mediaCard","Медиа-карта",true),
                sl("corner","Скругление",0.8),
                sl("opacity","Прозрачность",0.9)
            ]),
            t("LaraGlow", "Фиолетовое неоновое свечение интерфейса", "sparkles", "1.0", "UI", settings:[
                tg("enabled","Включить LaraGlow",true),
                tg("icons","Свечение иконок",true),
                tg("widgets","Свечение виджетов",true),
                sl("power","Сила свечения",0.75)
            ]),
            t("PurpleDock", "Стеклянный док с фиолетовым неоном", "light.max", "1.0", "Home", settings:[
                tg("enabled","Включить PurpleDock",true),
                tg("neon","Неоновая рамка",true),
                tg("blur","Blur фон",true),
                sl("intensity","Интенсивность",0.7)
            ]),
            t("BatteryAura", "Красивая анимация зарядки и батареи", "battery.100.bolt", "1.0", "UI", settings:[
                tg("enabled","Включить BatteryAura",true),
                tg("charging","Эффект зарядки",true),
                tg("lowPower","Эффект low power",true),
                sl("glow","Яркость",0.65)
            ]),
            t("ChargeFX", "Звук и вибрация при подключении зарядки", "bolt.fill", "1.0", "System", settings:[
                tg("enabled","Включить ChargeFX",true),
                tg("sound","Звук",true),
                tg("haptic","Вибрация",true),
                sl("volume","Громкость",0.6)
            ]),
            t("SnapCam", "Быстрые жесты камеры и скриншота", "camera.fill", "1.0", "Utility", settings:[
                tg("enabled","Включить SnapCam",true),
                tg("doubleTap","Двойной тап",true),
                tg("silent","Тихий скриншот",true)
            ])
        ]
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
                save(); syncInstalledStore(); requestApply()
            } else {
                // quick toggle from main button too
                items[idx].enabled.toggle()
                selected = items[idx]
                save(); syncInstalledStore(); requestApply()
            }
        } else {
            items[idx].installed = true
            items[idx].enabled = true
            message = "\(items[idx].name) установлен и включён."
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            save(); syncInstalledStore(); requestApply()
        }
    }

    private func requestApply() {
        // Best-effort: ask engine to apply. Safe if already injected / unavailable.
        inject_in_background { _ in }
    }

    func openSettings(_ item: TweakItem) {
        guard let fresh = items.first(where: { $0.id == item.id }) else { return }
        selected = fresh
    }

    func toggleEnabled(_ item: TweakItem, value: Bool) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].enabled = value
        if selected?.id == item.id { selected = items[idx] }
        save(); syncInstalledStore()
        requestApply()
    }

    func updateSetting(item: TweakItem, settingKey: String, boolValue: Bool? = nil, doubleValue: Double? = nil) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        guard let sIdx = items[idx].settings.firstIndex(where: { $0.key == settingKey }) else { return }
        if let b = boolValue { items[idx].settings[sIdx].boolValue = b }
        if let d = doubleValue { items[idx].settings[sIdx].doubleValue = d }
        if selected?.id == item.id { selected = items[idx] }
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
        applyPrefsBridge()
    }

    /// Bridge SwiftUI toggles to jinsb engine prefs (pref.<tweak>.<key>) so injected tweaks can read them.
    private func applyPrefsBridge() {
        let d = UserDefaults.standard
        for item in items {
            // Common enabled flag (used by our UI; real tweaks may read their own keys)
            d.set(item.enabled && item.installed, forKey: "pref.\(item.name).enabled")
            d.set(item.installed, forKey: "pref.\(item.name).installed")
            // Mirror known per-tweak keys to real schema names where possible
            for setting in item.settings {
                let k = "pref.\(item.name).\(setting.key)"
                if setting.type == "slider" {
                    d.set(setting.doubleValue, forKey: k)
                } else {
                    d.set(setting.boolValue, forKey: k)
                }
            }
            // Special mappings for built-in jinsb tweaks
            switch item.name {
            case "NetHUD":
                d.set(item.enabled && item.installed, forKey: "pref.NetHUD.enabled")
            case "Atria":
                if let s = item.settings.first(where: {$0.key=="hideLabels"}) { d.set(s.boolValue, forKey: "pref.Atria.hideLabels") }
            case "Themes":
                if let s = item.settings.first(where: {$0.key=="autoApply"}) { d.set(s.boolValue, forKey: "pref.Themes.autoApply") }
            case "Fonts":
                if let s = item.settings.first(where: {$0.key=="size"}) { d.set(s.doubleValue * 100, forKey: "pref.Fonts.size") }
            default: break
            }
        }
        d.synchronize()
        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: nil)
    }

    func syncInstalledStore() {
        let installed = items.filter { $0.installed }.map {
            InstalledTweak(name: $0.name, enabled: $0.enabled, version: $0.version, note: $0.enabled ? "Активен • \($0.desc)" : "Выключен • \($0.desc)")
        }
        if let data = try? JSONEncoder().encode(installed) {
            UserDefaults.standard.set(data, forKey: "lara.installed.items")
        }
        UserDefaults.standard.set(installed.filter{$0.enabled}.map{$0.name}, forKey: "lara.installed.tweaks")
        UserDefaults.standard.set(installed.count, forKey: "lara.installed.count")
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
            VStack(alignment: .leading, spacing: 12) {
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
                        Text(item.installed ? (item.enabled ? "Установлен • включён" : "Установлен • выключен") : "Не установлен • есть настройки")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(item.installed ? LaraTheme.good : LaraTheme.muted)
                    }
                    Spacer()
                }

                HStack(spacing: 10) {
                    Button {
                        store.primaryAction(for: item)
                    } label: {
                        Text(primaryTitle(for: item))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(primaryColor(for: item))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(primaryColor(for: item).opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressScale())

                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        store.openSettings(item)
                    } label: {
                        Label("Настройки", systemImage: "slider.horizontal.3")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(LaraTheme.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressScale())
                }
            }
        }
    }

    private func primaryTitle(for item: TweakItem) -> String {
        if !item.installed { return "Get" }
        if item.hasUpdate { return "Update" }
        return item.enabled ? "Включён" : "Выключен"
    }

    private func primaryColor(for item: TweakItem) -> Color {
        if !item.installed { return LaraTheme.purple }
        if item.hasUpdate { return LaraTheme.warn }
        return item.enabled ? LaraTheme.good : LaraTheme.muted
    }
}

struct TweakSettingsSheet: View {
    let item: TweakItem
    @ObservedObject var store: TweaksStore
    @Environment(\.dismiss) private var dismiss

    private var liveItem: TweakItem {
        store.items.first(where: { $0.id == item.id }) ?? item
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Color.white.opacity(0.15)).frame(width: 42, height: 5).frame(maxWidth: .infinity).padding(.top, 8)
                Text(liveItem.name)
                    .font(.system(size: 28, weight: .bold)).foregroundStyle(LaraTheme.text)
                Text(liveItem.desc)
                    .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)

                LaraCard {
                    Toggle("Включить твик", isOn: Binding(
                        get: { liveItem.enabled },
                        set: { store.toggleEnabled(liveItem, value: $0) }
                    ))
                    .tint(LaraTheme.purple2)
                    .foregroundStyle(LaraTheme.text)
                    .disabled(!liveItem.installed)
                }

                LaraCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Настройки твика")
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(LaraTheme.text)

                        if liveItem.settings.isEmpty {
                            Text("Для этого твика настроек нет.")
                                .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                        } else {
                            ForEach(liveItem.settings) { setting in
                                if setting.type == "slider" {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("\(setting.title): \(Int(setting.doubleValue * 100))%")
                                            .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                                        Slider(value: Binding(
                                            get: { setting.doubleValue },
                                            set: { store.updateSetting(item: liveItem, settingKey: setting.key, doubleValue: $0) }
                                        ), in: 0...1)
                                        .tint(LaraTheme.purple)
                                    }
                                } else {
                                    Toggle(setting.title, isOn: Binding(
                                        get: { setting.boolValue },
                                        set: { store.updateSetting(item: liveItem, settingKey: setting.key, boolValue: $0) }
                                    ))
                                    .tint(LaraTheme.purple2)
                                    .foregroundStyle(LaraTheme.text)
                                }
                            }
                        }
                    }
                }

                if !liveItem.installed {
                    Button {
                        store.primaryAction(for: liveItem)
                    } label: {
                        Text("Установить твик")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressScale())
                } else {
                    Button(role: .destructive) {
                        store.uninstall(liveItem)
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
            }
            .padding(18)
        }
    }
}
