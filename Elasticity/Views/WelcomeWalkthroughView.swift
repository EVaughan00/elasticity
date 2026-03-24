import SwiftUI

struct WelcomeWalkthroughView: View {

    let onFinish: () -> Void

    @State private var currentPage = 0
    @State private var appeared = false

    private let pageCount = 5

    var body: some View {
        ZStack {
            // Background
            Color(red: 0.08, green: 0.05, blue: 0.03)
                .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color(red: 0.14, green: 0.09, blue: 0.06).opacity(0.6),
                    .clear
                ],
                center: .center,
                startRadius: 40,
                endRadius: 400
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Page content
                TabView(selection: $currentPage) {
                    welcomePage.tag(0)
                    purposePage.tag(1)
                    progressPage.tag(2)
                    relapsePage.tag(3)
                    brainPage.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.35), value: currentPage)

                Spacer()

                // Page dots
                HStack(spacing: 8) {
                    ForEach(0..<pageCount, id: \.self) { i in
                        Circle()
                            .fill(i == currentPage
                                  ? Color.warmAmber
                                  : Color.warmText.opacity(0.2))
                            .frame(width: 7, height: 7)
                            .animation(.easeInOut(duration: 0.25), value: currentPage)
                    }
                }
                .padding(.bottom, 24)

                // Navigation button
                Button {
                    if currentPage < pageCount - 1 {
                        withAnimation { currentPage += 1 }
                    } else {
                        onFinish()
                    }
                } label: {
                    Text(currentPage < pageCount - 1 ? "Continue" : "Begin Your Journey")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.96, green: 0.68, blue: 0.32),
                                    Color(red: 0.88, green: 0.50, blue: 0.20),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: Color.warmAmber.opacity(0.3), radius: 12, y: 4)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .padding(.bottom, 16)

                // Skip
                if currentPage < pageCount - 1 {
                    Button {
                        onFinish()
                    } label: {
                        Text("Skip")
                            .font(.system(size: 14, weight: .regular, design: .rounded))
                            .foregroundStyle(Color.warmMuted.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 32)
                } else {
                    Spacer().frame(height: 46)
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.easeIn(duration: 0.6)) {
                appeared = true
            }
        }
    }

    // MARK: - Pages

    private var welcomePage: some View {
        WalkthroughPage(
            icon: "brain.head.profile",
            title: "Welcome to\nElasticity",
            bodyText: "This app is built on one idea: your brain can heal itself.\n\nOver 90 days, your neural pathways physically rewire. Old patterns weaken. New ones form. This is neuroplasticity — and it's already happening inside you.",
            accent: Color.warmAmber
        )
    }

    private var purposePage: some View {
        WalkthroughPage(
            icon: "calendar.badge.clock",
            title: "One Day\nat a Time",
            bodyText: "Each day, you'll check in with one simple action.\n\nNo journals. No complex tracking. Just one honest tap to mark your day. The app does the rest — translating your journey into a living picture of your brain rewiring in real time.",
            accent: Color.warmGold
        )
    }

    private var progressPage: some View {
        WalkthroughPage(
            iconView: AnyView(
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
                        .frame(width: 56, height: 56)
                        .shadow(color: Color.warmAmber.opacity(0.4), radius: 10, y: 2)

                    Image(systemName: "checkmark")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }
            ),
            title: "Logging a\nGood Day",
            bodyText: "Had a day without using? Tap the golden checkmark.\n\nYour brain's healthy pathways grow a little stronger. The visualization evolves. You're not just counting days — you're watching real change happen.",
            accent: Color(red: 0.96, green: 0.68, blue: 0.32)
        )
    }

    private var relapsePage: some View {
        WalkthroughPage(
            iconView: AnyView(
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
                        .frame(width: 56, height: 56)

                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 21, weight: .regular))
                        .foregroundStyle(
                            Color(red: 0.85, green: 0.55, blue: 0.40).opacity(0.7)
                        )
                }
            ),
            title: "If You\nRelapse",
            bodyText: "A slip doesn't erase your progress. Tap the relapse button honestly.\n\nThe brain flares briefly — but your day count keeps moving forward. Science shows that neural healing isn't reset by a single setback. Every sober day still counts.",
            accent: Color(red: 0.85, green: 0.55, blue: 0.40)
        )
    }

    private var brainPage: some View {
        WalkthroughPage(
            icon: "sparkles",
            title: "Your Brain\nOver 90 Days",
            bodyText: """
            Watch your brain transform through four stages:

            Days 1–14 · Withdrawal
            The hardest part. Old pathways are still loud.

            Days 15–45 · Early Rewiring
            New connections start forming. The old ones quiet down.

            Days 46–75 · Deep Rewiring
            Healthy pathways strengthen. You'll feel the shift.

            Days 76–90 · Rewired
            Your brain has built a new default. This is who you are now.
            """,
            accent: Color(red: 0.65, green: 0.80, blue: 1.0)
        )
    }
}

// MARK: - Walkthrough Page

private struct WalkthroughPage: View {

    var icon: String?
    var iconView: AnyView?
    let title: String
    let bodyText: String
    let accent: Color

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Icon
            Group {
                if let iconView = iconView {
                    iconView
                } else if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 40, weight: .thin))
                        .foregroundStyle(accent.opacity(0.85))
                }
            }
            .padding(.bottom, 28)

            // Title
            Text(title)
                .font(.system(size: 30, weight: .light, design: .rounded))
                .foregroundStyle(Color.warmText)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.bottom, 20)

            // Body
            Text(bodyText)
                .font(.system(size: 15, weight: .light, design: .rounded))
                .foregroundStyle(Color.warmText.opacity(0.65))
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 36)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
        .onAppear {
            withAnimation(.easeOut(duration: 0.45).delay(0.1)) {
                appeared = true
            }
        }
    }
}

#Preview {
    WelcomeWalkthroughView { }
}
