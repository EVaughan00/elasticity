import SwiftUI

// MARK: - MainView

/// The entire app. One screen, one brain, two buttons.
struct MainView: View {

    @State private var appState       = AppState()
    @State private var brainController = BrainController()

    // Drives the subtle background color shift animation
    @State private var backgroundDay: Int = 0

    var body: some View {
        ZStack {
            // ── Background ────────────────────────────────────────────────
            backgroundLayer

            // ── Brain (fills most of the screen) ─────────────────────────
            BrainSceneView(appState: appState, brainController: brainController)
                .ignoresSafeArea()

            // ── UI Overlay ────────────────────────────────────────────────
            VStack(spacing: 0) {
                Spacer()

                stageLabel
                    .padding(.bottom, 6)

                Spacer()

                // (Brain sits here — no placeholder; SCNView fills the ZStack)
                Spacer()
                Spacer()

                dayCounter
                    .padding(.bottom, 32)

                ActionButtons(
                    appState:   appState,
                    onProgress: handleProgress,
                    onRelapse:  handleRelapse
                )
                .padding(.horizontal, 28)
                .padding(.bottom, 52)
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .onAppear {
            appState.load()
            backgroundDay = appState.currentDay
        }
        // React to animation trigger flags set inside AppState
        .onChange(of: appState.triggerProgressAnimation) { _, triggered in
            guard triggered else { return }
            appState.triggerProgressAnimation = false
            brainController.handleProgressAnimation()
        }
        .onChange(of: appState.triggerRelapseAnimation) { _, triggered in
            guard triggered else { return }
            appState.triggerRelapseAnimation = false
            brainController.handleRelapseAnimation()
        }
    }

    // MARK: - Background

    private var backgroundLayer: some View {
        ZStack {
            // Base stage color (interpolated across the 90-day arc)
            Color.stageBackground(for: backgroundDay)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 2.0), value: backgroundDay)

            // Radial darkening toward edges — creates depth around the brain
            RadialGradient(
                colors: [.clear, .black.opacity(0.55)],
                center: .center,
                startRadius: 120,
                endRadius: 440
            )
            .ignoresSafeArea()

            // Subtle top vignette so the stage label is readable
            LinearGradient(
                colors: [.black.opacity(0.40), .clear],
                startPoint: .top,
                endPoint: .init(x: 0.5, y: 0.30)
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - Stage label

    private var stageLabel: some View {
        Text(appState.stage.label.uppercased())
            .font(.system(size: 11, weight: .light, design: .monospaced))
            .tracking(4)
            .foregroundStyle(.white.opacity(0.42))
            .animation(.easeInOut(duration: 0.8), value: appState.stage.label)
            .frame(height: 20)
    }

    // MARK: - Day counter

    private var dayCounter: some View {
        VStack(spacing: 4) {
            if appState.currentDay == 0 {
                Text("Begin")
                    .font(.system(size: 34, weight: .ultraLight, design: .rounded))
                    .foregroundStyle(.white.opacity(0.80))
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Day")
                        .font(.system(size: 16, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.55))

                    Text("\(appState.displayDay)")
                        .font(.system(size: 52, weight: .ultraLight, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: false))
                        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: appState.displayDay)

                    Text("of 90")
                        .font(.system(size: 16, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
    }

    // MARK: - Actions

    private func handleProgress() {
        let succeeded = appState.markProgressed()
        guard succeeded else { return }
        HapticEngine.progressPulse()
        withAnimation { backgroundDay = appState.currentDay }
    }

    private func handleRelapse() {
        let succeeded = appState.markRelapsed()
        guard succeeded else { return }
        HapticEngine.relapseWarning()
        withAnimation { backgroundDay = appState.currentDay }
    }
}

// MARK: - Preview

#Preview {
    MainView()
}
