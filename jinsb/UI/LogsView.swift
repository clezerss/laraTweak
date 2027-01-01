import SwiftUI
import UIKit

struct LogsView: View {
    @ObservedObject var startup: StartupManager
    @State private var logText: String = ""
    @State private var autoRefresh = true
    let timer = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Logs").font(.system(size: 32, weight: .heavy, design: .rounded)).foregroundStyle(LaraTheme.text)
                        Text("Диагностика и состояние").font(.system(size: 13)).foregroundStyle(LaraTheme.muted)
                    }
                    Spacer()
                    Button { refresh() } label: {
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

                Text("Состояние загрузки")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))

                ForEach(startup.steps) { step in
                    LaraCard(padding: 12) {
                        HStack(spacing: 12) {
                            statusDot(step.state)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title).font(.system(size: 14, weight: .semibold)).foregroundStyle(LaraTheme.text)
                                Text(step.detail.isEmpty ? step.state.rawValue : step.detail)
                                    .font(.system(size: 12)).foregroundStyle(LaraTheme.muted)
                            }
                            Spacer()
                            Text(step.state.rawValue)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(color(for: step.state))
                        }
                    }
                }

                HStack {
                    Text("Системный лог")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(red:0.87, green:0.84, blue:0.95))
                    Spacer()
                    Button { UIPasteboard.general.string = logText } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(LaraTheme.purple)
                }

                ScrollView {
                    Text(logText.isEmpty ? "Лог пока пустой." : logText)
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundStyle(Color(red:0.78, green:0.75, blue:0.84))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(14)
                }
                .frame(minHeight: 260, maxHeight: 420, alignment: .topLeading)
                .background(Color(red:0.05, green:0.05, blue:0.07))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(LaraTheme.line))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 18)
        }
        .onAppear { refresh() }
        .onReceive(timer) { _ in if autoRefresh { refresh() } }
    }

    private func refresh() {
        let text = app_log_text() ?? ""
        if text.count > 12000 {
            logText = String(text.suffix(12000))
        } else {
            logText = text
        }
    }

    private func statusDot(_ state: LaraStepState) -> some View {
        Circle().fill(color(for: state)).frame(width: 10, height: 10)
            .shadow(color: color(for: state).opacity(0.8), radius: 5)
    }

    private func color(for state: LaraStepState) -> Color {
        switch state {
        case .success: return LaraTheme.good
        case .loading: return LaraTheme.purple
        case .warning: return LaraTheme.warn
        case .failed: return LaraTheme.bad
        case .skipped, .waiting: return LaraTheme.muted
        }
    }
}
