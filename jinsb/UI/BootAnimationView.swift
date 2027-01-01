import SwiftUI
import UIKit

struct BootAnimationView: View {
    @ObservedObject var startup: StartupManager
    var onFinished: () -> Void

    @State private var scene: Int = 0
    @State private var iosOffset: CGFloat = -20
    @State private var iosOpacity: Double = 0
    @State private var iosBlur: CGFloat = 8
    @State private var jbOffset: CGFloat = -170
    @State private var jbOpacity: Double = 0
    @State private var jbScale: CGFloat = 0.8
    @State private var trailOpacity: Double = 0
    @State private var trailScale: CGFloat = 0.2
    @State private var burstScale: CGFloat = 0.2
    @State private var burstOpacity: Double = 0
    @State private var logoOpacity: Double = 0
    @State private var logoScale: CGFloat = 0.65
    @State private var logoBlur: CGFloat = 10
    @State private var overlayOpacity: Double = 1
    @State private var particles: [BootParticle] = []
    @State private var started = false

    private let reduceMotion = UIAccessibility.isReduceMotionEnabled

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // glow backdrop
            RadialGradient(colors: [LaraTheme.purple2.opacity(0.25), .clear], center: .center, startRadius: 10, endRadius: 260)
                .blur(radius: 20)
                .opacity(scene >= 1 ? 1 : 0.6)

            // immediate fallback so screen is never "black"
            VStack(spacing: 12) {
                LaraAvatarView(size: 88)
                HStack(spacing: 0) {
                    Text("lara").foregroundStyle(.white)
                    Text("Tweak").foregroundStyle(LaraTheme.purple)
                }
                .font(.system(size: 30, weight: .heavy, design: .rounded))
            }
            .opacity(scene == 0 ? 0.35 : 0.0)
            .animation(.easeOut(duration: 0.3), value: scene)

            // particles
            ForEach(particles) { p in
                Circle()
                    .fill(Color(red: 0.77, green: 0.71, blue: 0.99))
                    .frame(width: p.size, height: p.size)
                    .shadow(color: LaraTheme.purple.opacity(0.9), radius: 6)
                    .offset(x: p.x, y: p.y)
                    .opacity(p.opacity)
                    .blur(radius: p.blur)
            }

            // iOS 27
            ZStack {
                Text("iOS 27")
                    .font(.system(size: 72, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.white)
                    .shadow(color: LaraTheme.purple.opacity(0.55), radius: 24)
                    .shadow(color: LaraTheme.purple.opacity(0.25), radius: 50)
            }
            .offset(x: iosOffset)
            .opacity(iosOpacity)
            .blur(radius: iosBlur)

            // trail
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [.clear, LaraTheme.purple.opacity(0.2), LaraTheme.purple, .white], startPoint: .leading, endPoint: .trailing))
                .frame(width: 220, height: 4)
                .offset(x: iosOffset - 90, y: 18)
                .scaleEffect(x: trailScale, y: 1, anchor: .leading)
                .opacity(trailOpacity)
                .blur(radius: 0.5)

            // jailbreak symbol
            JailbreakSymbol()
                .frame(width: 92, height: 92)
                .shadow(color: LaraTheme.purple.opacity(0.9), radius: 16)
                .offset(x: jbOffset, y: -4)
                .scaleEffect(jbScale)
                .opacity(jbOpacity)

            // burst
            Circle()
                .fill(RadialGradient(colors: [.white, LaraTheme.purple, .clear], center: .center, startRadius: 0, endRadius: 120))
                .frame(width: 140, height: 140)
                .scaleEffect(burstScale)
                .opacity(burstOpacity)
                .blendMode(.screen)

            // logo reveal
            VStack(spacing: 14) {
                LaraAvatarView(size: 110)
                HStack(spacing: 0) {
                    Text("lara").foregroundStyle(LaraTheme.text)
                    Text("Tweak").foregroundStyle(LaraTheme.purple)
                }
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                Text("System initialized")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Color(red:0.77, green:0.71, blue:0.99))
                    .tracking(0.4)
            }
            .opacity(logoOpacity)
            .scaleEffect(logoScale)
            .blur(radius: logoBlur)

            VStack {
                Spacer()
                VStack(spacing: 10) {
                    HStack {
                        Text(startup.currentStatus)
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                        Spacer()
                        Text("\(Int(startup.progress * 100))%")
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundStyle(LaraTheme.purple)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.08))
                            Capsule()
                                .fill(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * startup.progress))
                                .shadow(color: LaraTheme.purple.opacity(0.8), radius: 10)
                                .animation(.easeInOut(duration: 0.35), value: startup.progress)
                        }
                    }
                    .frame(height: 6)

                    if startup.failed {
                        VStack(spacing: 10) {
                            Text("Initialization failed")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(LaraTheme.bad)
                            Text("\(startup.errorCode) \(startup.errorReason)".trimmingCharacters(in: .whitespaces))
                                .font(.system(size: 12))
                                .foregroundStyle(LaraTheme.muted)
                                .multilineTextAlignment(.center)
                            if !startup.errorSolution.isEmpty {
                                Text(startup.errorSolution)
                                    .font(.system(size: 12))
                                    .foregroundStyle(LaraTheme.muted)
                                    .multilineTextAlignment(.center)
                            }
                            Button {
                                Task { await startup.retry(); if !startup.failed { await playAndFinish() } }
                            } label: {
                                Text("Retry")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(LinearGradient(colors: [LaraTheme.purple2, LaraTheme.purple], startPoint: .top, endPoint: .bottom))
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(PressScale())
                        }
                        .padding(.top, 10)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 48)
            }
        }
        .opacity(overlayOpacity)
        .task {
            guard !started else { return }
            started = true
            async let startupTask: Void = startup.run()
            await playAnimation()
            await startupTask
            // wait for startup if animation finished early
            while !startup.isDone && !startup.failed {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            if !startup.failed {
                await finish()
            }
        }
    }

    private func playAndFinish() async {
        // used after retry; just finish smoothly
        startup.currentStatus = "laraTweak initialized successfully!"
        await finish()
    }

    private func playAnimation() async {
        if reduceMotion {
            iosOpacity = 0; jbOpacity = 0
            logoOpacity = 1; logoScale = 1; logoBlur = 0
            try? await Task.sleep(nanoseconds: 900_000_000)
            return
        }

        // Scene 1: iOS 27 appears
        scene = 1
        withAnimation(.easeOut(duration: 0.7)) {
            iosOpacity = 1
            iosOffset = 0
            iosBlur = 0
        }
        try? await Task.sleep(nanoseconds: 850_000_000)

        // Scene 2: jailbreak appears, iOS runs away
        scene = 2
        withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
            jbOpacity = 1
            jbOffset = -30
            jbScale = 1
        }
        withAnimation(.easeIn(duration: 1.1)) {
            iosOffset = 140
        }
        spawnParticles()
        try? await Task.sleep(nanoseconds: 900_000_000)

        // Scene 3: chase
        scene = 3
        withAnimation(.easeOut(duration: 0.25)) { trailOpacity = 0.9; trailScale = 1 }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) {
            jbOffset = 95
            jbScale = 1.05
            iosOffset = 185
            iosBlur = 1
        }
        try? await Task.sleep(nanoseconds: 220_000_000)
        withAnimation(.easeOut(duration: 0.3)) { trailOpacity = 0 }
        try? await Task.sleep(nanoseconds: 420_000_000)

        // Scene 4: capture / burst / logo
        scene = 4
        burstOpacity = 1
        withAnimation(.easeOut(duration: 0.18)) {
            iosOpacity = 0
            iosBlur = 10
            jbOpacity = 0
            jbScale = 0.7
        }
        withAnimation(.easeOut(duration: 0.7)) {
            burstScale = 28
            burstOpacity = 0
        }
        try? await Task.sleep(nanoseconds: 220_000_000)
        withAnimation(.spring(response: 0.8, dampingFraction: 0.78)) {
            logoOpacity = 1
            logoScale = 1
            logoBlur = 0
        }
        try? await Task.sleep(nanoseconds: 1100_000_000)
    }

    private func finish() async {
        withAnimation(.easeInOut(duration: 0.42)) {
            overlayOpacity = 0
        }
        try? await Task.sleep(nanoseconds: 430_000_000)
        onFinished()
    }

    private func spawnParticles() {
        guard !reduceMotion else { return }
        let base = (0..<16).map { _ in
            BootParticle(
                x: CGFloat.random(in: -40...30),
                y: CGFloat.random(in: -20...30),
                size: CGFloat.random(in: 3...7),
                opacity: Double.random(in: 0.4...0.9),
                blur: CGFloat.random(in: 0...1.5)
            )
        }
        particles = base
        for i in particles.indices {
            let dx = CGFloat.random(in: 30...140)
            let dy = CGFloat.random(in: -60...60)
            withAnimation(.easeOut(duration: Double.random(in: 0.6...1.0))) {
                particles[i].x += dx
                particles[i].y += dy
                particles[i].opacity = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { particles.removeAll() }
    }
}

struct BootParticle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var blur: CGFloat
}

struct JailbreakSymbol: View {
    var body: some View {
        ZStack {
            Image(systemName: "bolt.shield.fill")
                .font(.system(size: 74, weight: .semibold))
                .foregroundStyle(LinearGradient(colors: [Color(red:0.91, green:0.84, blue:1.0), LaraTheme.purple2], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "lock.open.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Color.black.opacity(0.75))
                .offset(y: 6)
        }
    }
}

struct LaraLogoMark: View {
    var size: CGFloat = 96
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                .fill(LinearGradient(colors: [Color(red:0.16, green:0.12, blue:0.27), Color(red:0.08, green:0.06, blue:0.14)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                .stroke(Color(red:0.35, green:0.26, blue:0.58), lineWidth: 1)
            Text("L")
                .font(.system(size: size * 0.52, weight: .black, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [Color(red:0.96, green:0.94, blue:1.0), LaraTheme.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                .offset(x: -size * 0.04, y: size * 0.02)
            Text("✦")
                .font(.system(size: size * 0.16, weight: .bold))
                .foregroundStyle(LaraTheme.purple)
                .offset(x: size * 0.22, y: -size * 0.20)
        }
        .frame(width: size, height: size)
        .shadow(color: LaraTheme.purple2.opacity(0.35), radius: 24, y: 10)
    }
}
