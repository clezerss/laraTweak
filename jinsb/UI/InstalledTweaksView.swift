import SwiftUI
import UIKit

struct InstalledTweak: Identifiable, Codable {
    var id: String { name }
    let name: String
    var enabled: Bool
    var version: String
    var note: String
}

struct InstalledTweaksView: View {
    @State private var tweaks: [InstalledTweak] = []
    private let key = "lara.installed.items"

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Installed").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                        Text("Установленные твики").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                    }
                    Spacer()
                    Button { load() } label: {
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

                ForEach($tweaks) { $item in
                    LaraCard(padding: 14) {
                        HStack(spacing: 14) {
                            Image(systemName: icon(for: item.name))
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color(red:0.82, green:0.73, blue:1.0))
                                .frame(width: 42, height: 42)
                                .background(Color(red:0.12, green:0.09, blue:0.19))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.name).font(.system(size: 15, weight: .bold)).foregroundStyle(LaraTheme.text)
                                Text(item.note).font(.system(size: 12)).foregroundStyle(LaraTheme.muted)
                                Text(item.enabled ? "Включён" : "Выключен")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(item.enabled ? LaraTheme.good : LaraTheme.muted)
                            }
                            Spacer()
                            Toggle("", isOn: $item.enabled)
                                .labelsHidden()
                                .tint(LaraTheme.purple2)
                                .onChange(of: item.enabled) { _, _ in
                                    save()
                                    syncCatalog(name: item.name, enabled: item.enabled)
                                }
                        }
                    }
                }

                if tweaks.isEmpty {
                    LaraCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Пока нет установленных твиков")
                                .font(.system(size: 16, weight: .bold)).foregroundStyle(LaraTheme.text)
                            Text("Открой вкладку Tweaks, нажми Get — и твик появится здесь. Потом можно включать/выключать.")
                                .font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                        }
                    }
                }

                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
        }
        .onAppear(perform: load)
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([InstalledTweak].self, from: data) {
            tweaks = decoded
            return
        }
        tweaks = []
    }

    private func save() {
        if let data = try? JSONEncoder().encode(tweaks) {
            UserDefaults.standard.set(data, forKey: key)
            let names = tweaks.filter { $0.enabled }.map { $0.name }
            UserDefaults.standard.set(names, forKey: "lara.installed.tweaks")
            UserDefaults.standard.set(tweaks.count, forKey: "lara.installed.count")
        }
    }

    private func syncCatalog(name: String, enabled: Bool) {
        let catalogKey = "lara.catalog.items"
        guard let data = UserDefaults.standard.data(forKey: catalogKey),
              var items = try? JSONDecoder().decode([TweakItem].self, from: data),
              let idx = items.firstIndex(where: { $0.name == name }) else { return }
        items[idx].enabled = enabled
        if let out = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(out, forKey: catalogKey)
        }
    }

    private func icon(for name: String) -> String {
        switch name {
        case "NetHUD": return "antenna.radiowaves.left.and.right"
        case "Cylinder": return "circle.hexagongrid.fill"
        case "MilkyWay": return "macwindow.on.rectangle"
        case "Fonts": return "textformat"
        case "Themes": return "paintbrush.fill"
        case "Atria": return "square.grid.3x3.fill"
        case "ClipLog": return "doc.on.clipboard.fill"
        case "KeyboardStyle": return "keyboard.fill"
        case "Dock5": return "dock.rectangle"
        case "2nd": return "clock.fill"
        default: return "shippingbox.fill"
        }
    }
}
