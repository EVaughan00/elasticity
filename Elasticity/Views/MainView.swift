import SwiftUI

// MARK: - MainView

/// The entire app. One screen, one brain, two buttons.
struct MainView: View {

    @State private var appState       = AppState()
    @State private var brainController = BrainController()

    // Drives the subtle background color shift animation
    @State private var backgroundDay: Int = 0
    @State private var lastDayDirection: Bool = false  // false = counting up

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
                    onRelapse:  handleRelapse,
                    onUndo:     handleUndo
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
            .foregroundStyle(.white.opacity(0.55))
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(.white.opacity(0.06))
                    .overlay(
                        Capsule()
                            .stroke(.white.opacity(0.10), lineWidth: 0.5)
                    )
            )
            .animation(.easeInOut(duration: 0.8), value: appState.stage.label)
            .frame(height: 28)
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
                        .contentTransition(.numericText(countsDown: lastDayDirection))
                        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: appState.displayDay)

                    Text("of 90")
                        .font(.system(size: 16, weight: .ultraLight))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.black.opacity(0.25))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(.white.opacity(0.08), lineWidth: 0.5)
                )
        )
    }

    // MARK: - Actions

    private func handleProgress() {
        let succeeded = appState.markProgressed()
        guard succeeded else { return }
        lastDayDirection = false
        HapticEngine.progressPulse()
        withAnimation { backgroundDay = appState.currentDay }
    }

    private func handleRelapse() {
        let succeeded = appState.markRelapsed()
        guard succeeded else { return }
        lastDayDirection = false
        HapticEngine.relapseWarning()
        withAnimation { backgroundDay = appState.currentDay }
    }

    private func handleUndo() {
        let succeeded = appState.undoLastAction()
        guard succeeded else { return }
        lastDayDirection = true
        HapticEngine.undoTap()
        withAnimation { backgroundDay = appState.currentDay }
    }
}

// MARK: - Preview

#Preview {
    MainView()
}
