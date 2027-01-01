import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct DashboardView: View {
    @ObservedObject var startup: StartupManager
    @Binding var selectedTab: Int
    @State private var showInitSheet = false
    @State private var injectMessage: String? = nil
    @State private var installedCount: Int = 0
    @State private var repoCount: Int = 0
    @State private var showImporter = false
    @State private var showShare = false
    @State private var exportDoc: URL? = nil

    private func refreshStats() {
        if let data = UserDefaults.standard.data(forKey: "lara.installed.items"),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
            installedCount = arr.count
        } else {
            let names = UserDefaults.standard.stringArray(forKey: "lara.installed.tweaks") ?? []
            installedCount = names.count
        }
        let repos = UserDefaults.standard.stringArray(forKey: "lara.repos") ?? []
        repoCount = max(repos.count, startup.repoCount)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header

                heroCard

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    statCard(icon: "checkmark.shield.fill", label: "System Status", value: startup.failed ? "Error" : "Ready", meta: startup.engineStatus, color: startup.failed ? LaraTheme.bad : LaraTheme.good)
                    statCard(icon: "square.stack.3d.up.fill", label: "Installed", value: "\(installedCount)", meta: "Tweaks installed", color: LaraTheme.purple)
                    statCard(icon: "arrow.triangle.2.circlepath", label: "Updates", value: "\(startup.updatesCount)", meta: "Available now", color: LaraTheme.warn)
                    statCard(icon: "shippingbox.fill", label: "Repositories", value: "\(repoCount)", meta: "Sources connected", color: LaraTheme.purple)
                }

                deviceCard

                Text("Быстрые действия")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))
                    .padding(.top, 4)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    actionCard(icon: "sparkles", title: "Browse Tweaks", subtitle: "Каталог и поиск по репозиториям") { selectedTab = 1 }
                    actionCard(icon: "shippingbox.fill", title: "Manage Sources", subtitle: "Добавить, обновить, проверить URL") { selectedTab = 2 }
                    actionCard(icon: "app.badge.checkmark.fill", title: "Apps / Inject", subtitle: "Инжект в приложения") { selectedTab = 3 }
                    actionCard(icon: "doc.text.magnifyingglass", title: "System Logs", subtitle: "Диагностика и статусы") { selectedTab = 4 }
                }

                injectCard

                LaraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Бэкап / конфиг")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(LaraTheme.text)
                        Text("Настройки твиков сохраняются автоматически. Можно экспортировать конфиг и импортировать на другом устройстве. После перезахода просто нажми «Применить».")
                            .font(.system(size: 12))
                            .foregroundStyle(LaraTheme.muted)
                        HStack(spacing: 10) {
                            Button {
                                LaraBackupManager.shared.backupNow()
                                exportDoc = LaraBackupManager.shared.exportURL()
                                showShare = exportDoc != nil
                                if exportDoc == nil { injectMessage = "Не удалось создать файл бэкапа." }
                            } label: {
                                Label("Экспорт", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.06))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(PressScale())

                            Button {
                                showImporter = true
                            } label: {
                                Label("Импорт", systemImage: "square.and.arrow.down")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.white.opacity(0.06))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(PressScale())
                        }
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            LaraBackupManager.shared.restoreIfNeeded()
                            injectMessage = "Применение запущено… Настройки восстановлены, твики применяются."
                            inject_in_background { why in
                                DispatchQueue.main.async {
                                    injectMessage = why ?? "Настройки восстановлены и применены. Если инжект прошёл успешно — твики вернулись."
                                }
                            }
                        } label: {
                            Label("Применить твики", systemImage: "checkmark.seal.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .top, endPoint: .bottom))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(PressScale())
                    }
                }

                LaraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("После респринга")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(LaraTheme.text)
                        Text("После респринга SpringBoard твики не могут остаться в системе сами (это лимит iOS/инжекта). Но настройки уже сохранены в бэкапе.\n\nВариант 1: просто открой laraTweak один раз — авто-инжект сам всё применит.\nВариант 2: добавь действие \"Inject laraTweak\" в Shortcuts/авто-автоматизацию и запускай его после респринга.")
                            .font(.system(size: 12))
                            .foregroundStyle(LaraTheme.muted)
                    }
                }

                LaraCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Безопасность")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(LaraTheme.text)
                        Text("Если был паник/ребут после твика (например Cylinder), не включай проблемный твик снова. После крэша авто-инжект пропускается один раз — это защита от цикла.")
                            .font(.system(size: 12))
                            .foregroundStyle(LaraTheme.muted)
                        Button {
                            let d = UserDefaults.standard
                            d.set(false, forKey: "injectUnsettled")
                            d.removeObject(forKey: "injectUnsettledAt")
                            d.set(false, forKey: "injectOnLaunch")
                            d.synchronize()
                            injectMessage = "Safe mode: авто-инжект выключен. Открой приложение и включай твики осторожно, по одному."
                        } label: {
                            Label("Safe Mode (после паники)", systemImage: "shield.lefthalf.filled")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(LaraTheme.warn)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(LaraTheme.warn.opacity(0.10))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(PressScale())
                    }
                }

                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
        }
        .sheet(isPresented: $showInitSheet) {
            StartupDetailsSheet(startup: startup)
                .presentationDetents([.medium, .large])
                .presentationBackground(LaraTheme.bg2)
        }
        .onAppear { refreshStats() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in refreshStats() }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .plainText, .data]) { result in
            switch result {
            case .success(let url):
                let ok = LaraBackupManager.shared.importBackup(from: url)
                injectMessage = ok ? "Конфиг импортирован. Нажми «Применить твики»." : "Не удалось импортировать конфиг."
            case .failure:
                injectMessage = "Импорт отменён или не удался."
            }
        }
        .sheet(isPresented: $showShare) {
            if let exportDoc {
                ShareSheet(items: [exportDoc])
            }
        }
        .alert("laraTweak", isPresented: Binding(get: { injectMessage != nil }, set: { if !$0 { injectMessage = nil } })) {
            Button("OK", role: .cancel) { injectMessage = nil }
        } message: {
            Text(injectMessage ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text("laraTweak")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundStyle(LaraTheme.text)
                Text("Premium tweak manager")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(LaraTheme.muted)
            }
            Spacer()
            LaraAvatarView(size: 44)
        }
        .padding(.top, 6)
    }

    private var heroCard: some View {
        LaraCard {
            HStack(spacing: 16) {
                LaraAvatarView(size: 72)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 0) {
                        Text("lara").foregroundStyle(LaraTheme.text)
                        Text("Tweak").foregroundStyle(LaraTheme.purple)
                    }
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    HStack(spacing: 8) {
                        Circle().fill(startup.failed ? LaraTheme.bad : LaraTheme.good).frame(width: 8, height: 8)
                            .shadow(color: (startup.failed ? LaraTheme.bad : LaraTheme.good).opacity(0.9), radius: 6)
                        Text(startup.failed ? "Initialization failed" : "System initialized")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(startup.failed ? Color.red.opacity(0.9) : Color.green.opacity(0.9))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((startup.failed ? LaraTheme.bad : LaraTheme.good).opacity(0.12))
                    .clipShape(Capsule())
                }
                Spacer()
            }
        }
        .background(alignment: .trailing) {
            if let ui = UIImage(named: "LaraAvatar") ?? UIImage(contentsOfFile: Bundle.main.path(forResource: "lara-bg-1024", ofType: "png") ?? "") {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 140, height: 140)
                    .blur(radius: 18)
                    .opacity(0.18)
                    .offset(x: 20, y: -10)
            }
        }
        .overlay(alignment: .topTrailing) {
            Circle().fill(LaraTheme.purple.opacity(0.25)).frame(width: 120, height: 120).blur(radius: 18).offset(x: 20, y: -20)
        }
    }

    private func statCard(icon: String, label: String, value: String, meta: String, color: Color) -> some View {
        LaraCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(LaraTheme.purple)
                        .frame(width: 28, height: 28)
                        .background(Color(red:0.12, green:0.09, blue:0.19))
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    Text(label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(LaraTheme.muted)
                }
                Text(value)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundStyle(color == LaraTheme.good || color == LaraTheme.bad ? color : LaraTheme.text)
                    .minimumScaleFactor(0.7)
                Text(meta)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(red:0.56, green:0.54, blue:0.63))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var deviceCard: some View {
        LaraCard {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Device", systemImage: "iphone")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(LaraTheme.muted)
                    Text(startup.deviceModel)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(LaraTheme.text)
                    Text("Определено автоматически")
                        .font(.system(size: 12))
                        .foregroundStyle(LaraTheme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text("iOS \(startup.systemVersion)")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(red:0.85, green:0.79, blue:1.0))
                    Text(startup.isCompatible ? "Compatible" : "Limited")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(startup.isCompatible ? LaraTheme.good : LaraTheme.warn)
                }
            }
        }
    }

    private func actionCard(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color(red:0.84, green:0.78, blue:1.0))
                    .frame(width: 40, height: 40)
                    .background(LinearGradient(colors: [Color(red:0.23, green:0.15, blue:0.40), Color(red:0.15, green:0.10, blue:0.27)], startPoint: .top, endPoint: .bottom))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(LaraTheme.text)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(LaraTheme.muted)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(LinearGradient(colors: [Color(red:0.09, green:0.09, blue:0.14), LaraTheme.card], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(LaraTheme.line, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressScale())
    }

    private var injectCard: some View {
        LaraCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Engine / Injection")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(LaraTheme.text)
                Text("Безопасная проверка выполняется при старте. Реальную инициализацию/инъекцию запускай только когда понимаешь, что делаешь. Повторный запуск не делаем в цикле.")
                    .font(.system(size: 12))
                    .foregroundStyle(LaraTheme.muted)
                HStack(spacing: 10) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        showInitSheet = true
                    } label: {
                        Label("Startup details", systemImage: "list.bullet.rectangle")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.white.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressScale())

                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        injectMessage = "Применение запущено… Подожди немного и проверь твики."
                        inject_in_background { why in
                            DispatchQueue.main.async {
                                injectMessage = why ?? "Применение запущено. Если инжект прошёл успешно — твики должны примениться. Смотри лог для деталей."
                            }
                        }
                    } label: {
                        Label("Inject", systemImage: "bolt.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .top, endPoint: .bottom))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(PressScale())
                }
            }
        }
    }
}

struct StartupDetailsSheet: View {
    @ObservedObject var startup: StartupManager
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Capsule().fill(Color.white.opacity(0.15)).frame(width: 42, height: 5).frame(maxWidth: .infinity).padding(.top, 8)
                Text("Startup system")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(LaraTheme.text)
                Text("Пошаговая инициализация laraTweak.")
                    .font(.system(size: 13))
                    .foregroundStyle(LaraTheme.muted)
                ForEach(startup.steps) { step in
                    HStack(spacing: 12) {
                        statusIcon(step.state)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(step.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(LaraTheme.text)
                            Text(step.detail.isEmpty ? step.state.rawValue : step.detail)
                                .font(.system(size: 12)).foregroundStyle(LaraTheme.muted)
                        }
                        Spacer()
                        if step.durationMs > 0 {
                            Text("\(step.durationMs) ms").font(.system(size: 11, weight: .medium)).foregroundStyle(LaraTheme.muted)
                        }
                    }
                    .padding(12)
                    .background(LaraTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private func statusIcon(_ state: LaraStepState) -> some View {
        let (name, color): (String, Color) = {
            switch state {
            case .success: return ("checkmark.circle.fill", LaraTheme.good)
            case .loading: return ("clock.circle.fill", LaraTheme.purple)
            case .warning: return ("exclamationmark.triangle.fill", LaraTheme.warn)
            case .failed: return ("xmark.octagon.fill", LaraTheme.bad)
            case .skipped: return ("minus.circle.fill", LaraTheme.muted)
            case .waiting: return ("circle", LaraTheme.muted)
            }
        }()
        Image(systemName: name).foregroundStyle(color).font(.system(size: 18))
            .frame(width: 24)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
