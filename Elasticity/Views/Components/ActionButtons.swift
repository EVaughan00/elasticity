import SwiftUI

// MARK: - ActionButtons

/// The two main interaction elements at the bottom of the screen.
/// Handles disabled / already-tapped-today states gracefully.
struct ActionButtons: View {

    let appState:   AppState
    let onProgress: () -> Void
    let onRelapse:  () -> Void
    let onUndo:     () -> Void

    @State private var progressPressed = false
    @State private var relapsePressed  = false

    private var alreadyActed: Bool { !appState.canActToday }
    private var todayWasRelapse: Bool { appState.todayAction == .relapsed }
    private var todayWasProgress: Bool { appState.todayAction == .progressed }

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

    // MARK: - Button row (active state)

    private var buttonRow: some View {
        HStack(spacing: 14) {
            progressButton
            relapseButton
        }
    }

    private var progressButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                progressPressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                progressPressed = false
                onProgress()
            }
        } label: {
            Text("Progressed")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.white.opacity(0.14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(.white.opacity(0.25), lineWidth: 1)
                        )
                )
        }
        .scaleEffect(progressPressed ? 0.94 : 1.0)
        .buttonStyle(.plain)
    }

    private var relapseButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                relapsePressed = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                relapsePressed = false
                onRelapse()
            }
        } label: {
            Text("Relapsed")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.65))
                .frame(width: 114)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(red: 0.6, green: 0.08, blue: 0.08).opacity(0.35))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color(red: 1, green: 0.3, blue: 0.2).opacity(0.35), lineWidth: 1)
                        )
                )
        }
        .scaleEffect(relapsePressed ? 0.94 : 1.0)
        .buttonStyle(.plain)
    }

    // MARK: - Done label (already tapped today)

    private var doneLabel: some View {
        VStack(spacing: 10) {
            VStack(spacing: 6) {
                Image(systemName: todayWasRelapse ? "arrow.trianglehead.counterclockwise" : "checkmark")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(.white.opacity(0.45))

                Text(todayWasRelapse ? "Tomorrow is another chance." : "See you tomorrow.")
                    .font(.system(size: 14, weight: .light, design: .rounded))
                    .foregroundStyle(.white.opacity(0.40))
                    .tracking(0.5)
            }

            if appState.canUndo {
                undoButton
                    .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }
        }
        .frame(minHeight: 54)
    }

    // MARK: - Undo button

    private var undoButton: some View {
        Button {
            onUndo()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 11, weight: .medium))
                Text("Undo")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
            }
            .foregroundStyle(.white.opacity(0.45))
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(.white.opacity(0.08))
                    .overlay(
                        Capsule()
                            .stroke(.white.opacity(0.15), lineWidth: 0.5)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
