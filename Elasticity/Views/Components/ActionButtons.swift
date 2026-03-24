import SwiftUI

struct ActionButtons: View {

    let appState:   AppState
    let onProgress: () -> Void
    let onRelapse:  () -> Void
    let onUndo:     () -> Void

    @State private var progressPressed = false
    @State private var relapsePressed  = false
    @State private var undoPressed     = false

    private var alreadyActed: Bool    { !appState.canActToday }
    private var todayWasRelapse: Bool  { appState.todayAction == .relapsed }

    private let buttonSize: CGFloat = 72

    var body: some View {
        VStack(spacing: 14) {
            if alreadyActed {
                doneLabel
            } else {
                buttonRow
            }
        }
        .animation(.easeInOut(duration: 0.4), value: alreadyActed)
    }

    // MARK: - Button Row

    private var buttonRow: some View {
        HStack(spacing: 36) {
            progressButton
            relapseButton
        }
    }

    // MARK: - Progress Button

    private var progressButton: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    progressPressed = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    progressPressed = false
                    onProgress()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.96, green: 0.68, blue: 0.32),
                                    Color(red: 0.88, green: 0.50, blue: 0.20),
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: buttonSize, height: buttonSize)
                        .shadow(color: Color.warmAmber.opacity(0.45),
                                radius: 14, y: 4)

                    Image(systemName: "checkmark")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .scaleEffect(progressPressed ? 0.90 : 1.0)
            .buttonStyle(.plain)

            Text("Progressed")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Color.warmText.opacity(0.7))
        }
    }

    // MARK: - Relapse Button

    private var relapseButton: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    relapsePressed = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    relapsePressed = false
                    onRelapse()
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            Circle()
                                .stroke(
                                    Color(red: 0.85, green: 0.50, blue: 0.35)
                                        .opacity(0.35),
                                    lineWidth: 1.5
                                )
                        )
                        .frame(width: buttonSize, height: buttonSize)

                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundStyle(
                            Color(red: 0.85, green: 0.55, blue: 0.40)
                                .opacity(0.7)
                        )
                }
            }
            .scaleEffect(relapsePressed ? 0.90 : 1.0)
            .buttonStyle(.plain)

            Text("Relapsed")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Color.warmMuted.opacity(0.6))
        }
    }

    // MARK: - Done Label

    private var doneLabel: some View {
        VStack(spacing: 12) {
            VStack(spacing: 6) {
                Image(systemName: todayWasRelapse
                      ? "arrow.trianglehead.counterclockwise"
                      : "checkmark")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(Color.warmText.opacity(0.45))

                Text(todayWasRelapse
                     ? "Tomorrow is another chance."
                     : "See you tomorrow.")
                    .font(.system(size: 14, weight: .light, design: .rounded))
                    .foregroundStyle(Color.warmText.opacity(0.40))
                    .tracking(0.5)
            }

            if appState.canUndo {
                undoButton
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
            }
        }
        .frame(minHeight: 80)
    }

    // MARK: - Undo Button

    private var undoButton: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                undoPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                undoPressed = false
                onUndo()
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 12, weight: .medium))
                Text("Undo")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
            }
            .foregroundStyle(Color.warmText.opacity(0.35))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        Capsule()
                            .stroke(Color.warmText.opacity(0.10), lineWidth: 0.5)
                    )
            )
        }
        .scaleEffect(undoPressed ? 0.90 : 1.0)
        .buttonStyle(.plain)
    }
}
