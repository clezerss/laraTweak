import SwiftUI
import UIKit

struct UIKitControllerHost: UIViewControllerRepresentable {
    let make: () -> UIViewController

    func makeUIViewController(context: Context) -> UIViewController {
        make()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

struct RealTweaksTabView: View {
    var body: some View {
        ZStack {
            LaraTheme.bg.ignoresSafeArea()
            UIKitControllerHost {
                let vc = TweaksViewController()
                let nav = UINavigationController(rootViewController: vc)
                nav.navigationBar.prefersLargeTitles = true
                nav.overrideUserInterfaceStyle = .dark
                return nav
            }
            .padding(.bottom, 78)
        }
    }
}

struct RealSourcesTabView: View {
    var body: some View {
        ZStack {
            LaraTheme.bg.ignoresSafeArea()
            UIKitControllerHost {
                let vc = SourcesViewController()
                let nav = UINavigationController(rootViewController: vc)
                nav.navigationBar.prefersLargeTitles = true
                nav.overrideUserInterfaceStyle = .dark
                return nav
            }
            .padding(.bottom, 78)
        }
    }
}

struct RealAppsTabView: View {
    var body: some View {
        ZStack {
            LaraTheme.bg.ignoresSafeArea()
            UIKitControllerHost {
                let vc = AppsViewController()
                let nav = UINavigationController(rootViewController: vc)
                nav.navigationBar.prefersLargeTitles = true
                nav.overrideUserInterfaceStyle = .dark
                return nav
            }
            .padding(.bottom, 78)
        }
    }
}
