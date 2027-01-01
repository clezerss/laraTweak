import SwiftUI
import UIKit

enum LaraTheme {
    static let bg = Color(red: 0.02, green: 0.02, blue: 0.03)        // #050507
    static let bg2 = Color(red: 0.043, green: 0.043, blue: 0.063)
    static let card = Color(red: 0.071, green: 0.071, blue: 0.102)    // #12121A
    static let card2 = Color(red: 0.094, green: 0.094, blue: 0.141)
    static let line = Color.white.opacity(0.08)
    static let text = Color(red: 0.96, green: 0.95, blue: 1.0)
    static let muted = Color(red: 0.60, green: 0.59, blue: 0.68)
    static let purple = Color(red: 0.655, green: 0.545, blue: 0.98)   // #A78BFA
    static let purple2 = Color(red: 0.486, green: 0.227, blue: 0.929) // #7C3AED
    static let good = Color(red: 0.204, green: 0.827, blue: 0.6)
    static let warn = Color(red: 0.984, green: 0.749, blue: 0.141)
    static let bad = Color(red: 0.973, green: 0.443, blue: 0.443)

    static var bgGradient: LinearGradient {
        LinearGradient(colors: [Color(red:0.16, green:0.10, blue:0.30).opacity(0.55), bg, bg], startPoint: .top, endPoint: .center)
    }
}

struct LaraCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: Content
    var body: some View {
        content
            .padding(padding)
            .background(LaraTheme.card)
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(LaraTheme.line, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 22))
    }
}

struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct LaraAvatarView: View {
    var size: CGFloat = 96
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [Color(red:0.16, green:0.12, blue:0.27), Color(red:0.08, green:0.06, blue:0.14)], startPoint: .top, endPoint: .bottom))
            if let ui = UIImage(named: "LaraAvatar") ?? UIImage(contentsOfFile: Bundle.main.path(forResource: "lara-avatar", ofType: "jpg") ?? "") {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Text("L")
                    .font(.system(size: size * 0.52, weight: .black, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Color(red:0.96, green:0.94, blue:1.0), LaraTheme.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            Circle()
                .stroke(LinearGradient(colors: [LaraTheme.purple.opacity(0.9), Color.white.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
        }
        .frame(width: size, height: size)
        .shadow(color: LaraTheme.purple2.opacity(0.45), radius: 24, y: 10)
    }
}
