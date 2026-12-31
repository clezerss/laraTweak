import SwiftUI

struct TweakItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let desc: String
    let icon: String
    var status: String // Get / Install / Update / Installed
    let category: String
}

struct TweaksCatalogView: View {
    @State private var query: String = ""
    @State private var items: [TweakItem] = [
        TweakItem(name: "NetHUD", desc: "Скорость сети в статус-баре", icon: "antenna.radiowaves.left.and.right", status: "Installed", category: "System"),
        TweakItem(name: "2nd", desc: "Дата под часами в статус-баре", icon: "clock.fill", status: "Get", category: "System"),
        TweakItem(name: "MilkyWay", desc: "Окна приложений (multitasking)", icon: "macwindow.on.rectangle", status: "Update", category: "System"),
        TweakItem(name: "Atria", desc: "Layout домашнего экрана", icon: "square.grid.3x3.fill", status: "Get", category: "Home"),
        TweakItem(name: "Cylinder", desc: "Анимации страниц иконок", icon: "circle.hexagongrid.fill", status: "Get", category: "Home"),
        TweakItem(name: "Themes", desc: "Темы иконок (SnowBoard/Anemone)", icon: "paintbrush.fill", status: "Get", category: "UI"),
        TweakItem(name: "Fonts", desc: "Системные и кастомные шрифты", icon: "textformat", status: "Get", category: "UI"),
        TweakItem(name: "KeyboardStyle", desc: "Стиль клавиатуры во всех приложениях", icon: "keyboard.fill", status: "Get", category: "UI"),
        TweakItem(name: "ClipLog", desc: "История буфера обмена", icon: "doc.on.clipboard.fill", status: "Get", category: "Utility"),
        TweakItem(name: "Dock5", desc: "5 иконок в доке (iPhone Duo)", icon: "dock.rectangle", status: "Get", category: "Home")
    ]

    var filtered: [TweakItem] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return items }
        return items.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.desc.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tweaks").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                        Text("Каталог и установка").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                    }
                    Spacer()
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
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
                    TextField("Поиск твиков…", text: $query)
                        .foregroundStyle(LaraTheme.text)
                }
                .padding(14)
                .background(LaraTheme.card)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(LaraTheme.line))
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Text("Каталог")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))

                ForEach(filtered) { item in
                    tweakRow(item)
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
        }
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
                    Text(item.desc).font(.system(size: 12)).foregroundStyle(LaraTheme.muted).lineLimit(1)
                }
                Spacer()
                Text(item.status)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(statusColor(item.status))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(statusColor(item.status).opacity(0.12))
                    .clipShape(Capsule())
            }
        }
    }

    private func statusColor(_ s: String) -> Color {
        switch s {
        case "Installed": return LaraTheme.good
        case "Update": return LaraTheme.warn
        default: return LaraTheme.purple
        }
    }
}
