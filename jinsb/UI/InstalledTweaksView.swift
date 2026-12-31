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
                VStack(alignment: .leading, spacing: 4) {
                    Text("Installed").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                    Text("Установленные твики").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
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
                            }
                            Spacer()
                            Toggle("", isOn: $item.enabled)
                                .labelsHidden()
                                .tint(LaraTheme.purple2)
                                .onChange(of: item.enabled) { _, _ in save() }
                        }
                    }
                }

                if tweaks.isEmpty {
                    LaraCard {
                        Text("Пока нет сохранённых установленных твиков. Открой каталог и добавь нужные.")
                            .font(.system(size: 14)).foregroundStyle(LaraTheme.muted)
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
           let decoded = try? JSONDecoder().decode([InstalledTweak].self, from: data), !decoded.isEmpty {
            tweaks = decoded
            return
        }
        tweaks = [
            InstalledTweak(name: "NetHUD", enabled: true, version: "1.0", note: "Активен • скорость сети в статус-баре"),
            InstalledTweak(name: "Cylinder", enabled: true, version: "1.2", note: "Активен • анимации страниц"),
            InstalledTweak(name: "MilkyWay", enabled: true, version: "1.0", note: "Обновление доступно"),
            InstalledTweak(name: "Fonts", enabled: false, version: "1.0", note: "Выключен")
        ]
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(tweaks) {
            UserDefaults.standard.set(data, forKey: key)
            let names = tweaks.filter { $0.enabled }.map { $0.name }
            UserDefaults.standard.set(names, forKey: "lara.installed.tweaks")
        }
    }

    private func icon(for name: String) -> String {
        switch name {
        case "NetHUD": return "antenna.radiowaves.left.and.right"
        case "Cylinder": return "circle.hexagongrid.fill"
        case "MilkyWay": return "macwindow.on.rectangle"
        case "Fonts": return "textformat"
        case "Themes": return "paintbrush.fill"
        default: return "shippingbox.fill"
        }
    }
}
