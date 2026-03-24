import SwiftUI

struct MainView: View {

    @State private var appState = AppState()
    @State private var backgroundDay: Int = 0
    @State private var progressFlashDate: Date = .distantPast
    @State private var relapseFlashDate:  Date = .distantPast
    @State private var showWalkthrough: Bool = false

    var body: some View {
        ZStack {
            backgroundLayer

            NeuronNetworkView(
                progress:          appState.globalProgress,
                relapseIntensity:  appState.relapseIntensity,
                progressFlashDate: progressFlashDate,
                relapseFlashDate:  relapseFlashDate
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // debugStepper
                //     .padding(.top, 60)

                Spacer()

                if appState.stage != .notStarted {
                    stageLabel
                        .padding(.bottom, 6)
                }

                Spacer()
                Spacer()
                Spacer()

                dayCounter
                    .padding(.bottom, 36)

                ActionButtons(
                    appState:   appState,
                    onProgress: handleProgress,
                    onRelapse:  handleRelapse,
                    onUndo:     handleUndo
                )
                .padding(.horizontal, 28)
                .padding(.bottom, 48)
            }

            infoButton
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.top, 60)
                .padding(.trailing, 20)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .onAppear {
            appState.load()
            backgroundDay = appState.currentDay
            showWalkthrough = !appState.hasSeenWalkthrough
        }
        .fullScreenCover(isPresented: $showWalkthrough) {
            WelcomeWalkthroughView {
                appState.completeWalkthrough()
                showWalkthrough = false
            }
        }
        .onChange(of: appState.triggerProgressAnimation) { _, triggered in
            guard triggered else { return }
            appState.triggerProgressAnimation = false
            progressFlashDate = Date()
        }
        .onChange(of: appState.triggerRelapseAnimation) { _, triggered in
            guard triggered else { return }
            appState.triggerRelapseAnimation = false
            relapseFlashDate = Date()
        }
    }

    // MARK: - Background

    private var backgroundLayer: some View {
        ZStack {
            Color.stageBackground(for: backgroundDay)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 2.0), value: backgroundDay)

            RadialGradient(
                colors: [
                    Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.3),
                    .black.opacity(0.5),
                ],
                center: .center,
                startRadius: 100,
                endRadius: 500
            )
            .ignoresSafeArea()

            LinearGradient(
                colors: [.black.opacity(0.30), .clear],
                startPoint: .top,
                endPoint: .init(x: 0.5, y: 0.25)
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - Stage Label

    private var stageLabel: some View {
        Text(appState.stage.label.uppercased())
            .font(.system(size: 12, weight: .regular, design: .monospaced))
            .tracking(4)
            .foregroundStyle(Color.warmText.opacity(0.55))
            .animation(.easeInOut(duration: 0.8), value: appState.stage.label)
            .frame(height: 20)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule()
                            .fill(Color(red: 0.12, green: 0.08, blue: 0.05).opacity(0.45))
                    )
                    .overlay(
                        Capsule()
                            .stroke(Color.warmText.opacity(0.12), lineWidth: 0.5)
                    )
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 2)
            )
    }

    // MARK: - Day Counter

    private var dayCounter: some View {
        VStack(spacing: 4) {
            if appState.currentDay == 0 {
                Text("Begin")
                    .font(.system(size: 34, weight: .ultraLight, design: .rounded))
                    .foregroundStyle(Color.warmText.opacity(0.80))
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Day")
                        .font(.system(size: 16, weight: .ultraLight))
                        .foregroundStyle(Color.warmText.opacity(0.50))

                    Text("\(appState.displayDay)")
                        .font(.system(size: 52, weight: .ultraLight, design: .rounded))
                        .foregroundStyle(Color.warmText)
                        .contentTransition(.numericText())
                        .animation(.spring(response: 0.5, dampingFraction: 0.75),
                                   value: appState.displayDay)

                    Text("of 90")
                        .font(.system(size: 16, weight: .ultraLight))
                        .foregroundStyle(Color.warmText.opacity(0.50))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(red: 0.12, green: 0.08, blue: 0.05).opacity(0.45))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.warmText.opacity(0.10), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.35), radius: 20, y: 4)
        )
    }

    // MARK: - Info Button

    private var infoButton: some View {
        Button {
            showWalkthrough = true
        } label: {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(Color.warmText.opacity(0.55))
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            Circle()
                                .fill(Color(red: 0.12, green: 0.08, blue: 0.05).opacity(0.4))
                        )
                        .overlay(
                            Circle()
                                .stroke(Color.warmText.opacity(0.10), lineWidth: 0.5)
                        )
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Debug Stepper (temporary – remove before release)

    private var debugStepper: some View {
        HStack(spacing: 20) {
            Button { debugAdjustDay(by: -5) } label: {
                Text("−5")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.warmText.opacity(0.6))
                    .frame(width: 40, height: 32)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            Button { debugAdjustDay(by: -1) } label: {
                Image(systemName: "minus")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.warmText.opacity(0.6))
                    .frame(width: 36, height: 32)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            Text("DEBUG")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.warmAmber.opacity(0.5))

            Button { debugAdjustDay(by: 1) } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.warmText.opacity(0.6))
                    .frame(width: 36, height: 32)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }

            Button { debugAdjustDay(by: 5) } label: {
                Text("+5")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color.warmText.opacity(0.6))
                    .frame(width: 40, height: 32)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func debugAdjustDay(by delta: Int) {
        appState.debugSetDay(appState.currentDay + delta)
        withAnimation { backgroundDay = appState.currentDay }
    }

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

    private func handleUndo() {
        let succeeded = appState.undoLastAction()
        guard succeeded else { return }
        HapticEngine.undoTap()
        withAnimation { backgroundDay = appState.currentDay }
    }
}

#Preview {
    MainView()
}
