import SwiftUI
import UIKit

struct LaraRootView: View {
    @StateObject private var startup = StartupManager()
    @State private var showBoot = true
    @State private var selectedTab: Int = 0
    @State private var didAutoInject = false

    var body: some View {
        ZStack {
            LaraTheme.bg.ignoresSafeArea()
            if showBoot {
                BootAnimationView(startup: startup) {
                    withAnimation(.easeInOut(duration: 0.25)) { showBoot = false }
                    triggerAutoInjectAfterLoad()
                }
                .transition(.opacity)
                .zIndex(2)
            } else {
                MainTabView(startup: startup, selectedTab: $selectedTab)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
    }

    private func triggerAutoInjectAfterLoad() {
        guard !didAutoInject else { return }
        didAutoInject = true
        // Auto-inject only after UI is fully loaded.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            inject_in_background { _ in }
        }
    }
}

struct MainTabView: View {
    @ObservedObject var startup: StartupManager
    @Binding var selectedTab: Int
    @State private var previousTab: Int = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            GeometryReader { geo in
                ZStack {
                    tabPage(0) { DashboardView(startup: startup, selectedTab: $selectedTab) }
                    tabPage(1) { RealTweaksTabView() }
                    tabPage(2) { RealSourcesTabView() }
                    tabPage(3) { RealAppsTabView() }
                    tabPage(4) { LogsView(startup: startup) }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }

            LaraTabBar(selected: Binding(
                get: { selectedTab },
                set: { newValue in
                    let old = selectedTab
                    guard newValue != old else { return }
                    previousTab = old
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                        selectedTab = newValue
                    }
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                }
            ))
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
        }
        .ignoresSafeArea(.keyboard)
        .background(LaraTheme.bgGradient.ignoresSafeArea())
    }

    @ViewBuilder
    private func tabPage<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        let isActive = selectedTab == index
        let direction: CGFloat = index > previousTab ? 1 : -1
        let offset: CGFloat = isActive ? 0 : (index < selectedTab ? -40 : 40)
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .opacity(isActive ? 1 : 0)
            .offset(x: isActive ? 0 : offset)
            .scaleEffect(isActive ? 1 : 0.985)
            .allowsHitTesting(isActive)
            .animation(.spring(response: 0.38, dampingFraction: 0.86), value: selectedTab)
    }
}

struct LaraTabBar: View {
    @Binding var selected: Int
    private let items: [(String,String,Int)] = [
        ("house.fill","Home",0),
        ("sparkles","Tweaks",1),
        ("shippingbox.fill","Sources",2),
        ("app.badge.checkmark.fill","Apps",3),
        ("doc.text.magnifyingglass","Logs",4)
    ]

    var body: some View {
        HStack {
            ForEach(items, id: \.2) { item in
                let active = selected == item.2
                Button {
                    selected = item.2
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: item.0)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(active ? LaraTheme.purple : LaraTheme.muted)
                            .shadow(color: active ? LaraTheme.purple.opacity(0.8) : .clear, radius: 8)
                        Text(item.1)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(active ? Color(red:0.85, green:0.79, blue:1.0) : LaraTheme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressScale())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .background(Color(red:0.07, green:0.07, blue:0.10).opacity(0.88))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }
}
