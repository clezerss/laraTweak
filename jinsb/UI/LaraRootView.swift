import SwiftUI
import UIKit

struct LaraRootView: View {
    @StateObject private var startup = StartupManager()
    @State private var showBoot = true
    @State private var selectedTab: Int = 0

    var body: some View {
        ZStack {
            LaraTheme.bg.ignoresSafeArea()
            if showBoot {
                BootAnimationView(startup: startup) {
                    withAnimation(.easeInOut(duration: 0.25)) { showBoot = false }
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
}

struct MainTabView: View {
    @ObservedObject var startup: StartupManager
    @Binding var selectedTab: Int

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(startup: startup, selectedTab: $selectedTab)
                    .tag(0)
                TweaksCatalogView()
                    .tag(1)
                SourcesView()
                    .tag(2)
                InstalledTweaksView()
                    .tag(3)
                LogsView(startup: startup)
                    .tag(4)
            }
            .toolbar(.hidden, for: .tabBar)

            LaraTabBar(selected: $selectedTab)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
        }
        .ignoresSafeArea(.keyboard)
        .background(LaraTheme.bgGradient.ignoresSafeArea())
    }
}

struct LaraTabBar: View {
    @Binding var selected: Int
    private let items: [(String,String,Int)] = [
        ("house.fill","Home",0),
        ("sparkles","Tweaks",1),
        ("shippingbox.fill","Sources",2),
        ("square.stack.fill","Installed",3),
        ("doc.text.magnifyingglass","Logs",4)
    ]

    var body: some View {
        HStack {
            ForEach(items, id: \.2) { item in
                let active = selected == item.2
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.75)) { selected = item.2 }
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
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
