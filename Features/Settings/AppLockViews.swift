import SwiftUI

// MARK: - Code Entry Field

/// The one place a code is typed, shared by the lock screen, the set-up
/// sheet and the confirm-to-disable sheet, so all three agree on keyboard,
/// obscuring and submit behaviour.
///
/// A four-digit code submits itself on the fourth digit; a written one waits
/// for Done. The style is known because it is stored alongside the hash — see
/// `AppLockService.CodeStyle`.
struct AppLockCodeField: View {
    let style: AppLockService.CodeStyle
    let placeholder: String
    @Binding var text: String
    var onSubmit: () -> Void

    @FocusState private var focused: Bool

    var body: some View {
        SecureField(placeholder, text: $text)
            .textContentType(.oneTimeCode)   // suppresses the strong-password sheet
            .keyboardType(style == .fourDigit ? .numberPad : .default)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .multilineTextAlignment(.center)
            .font(style == .fourDigit
                  ? .system(size: 28, weight: .semibold, design: .monospaced)
                  : Theme.Typography.body)
            .foregroundColor(Theme.Colors.primaryText)
            .focused($focused)
            .submitLabel(.done)
            .onSubmit(onSubmit)
            .padding(Theme.Spacing.md)
            .background(Theme.Colors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.CornerRadius.small, style: .continuous))
            .onChange(of: text) { _, value in
                guard style == .fourDigit else { return }
                // Number pad still admits paste; keep it to digits and cap it.
                let digits = value.filter(\.isNumber)
                if digits != value { text = String(digits.prefix(4)); return }
                if digits.count > 4 { text = String(digits.prefix(4)); return }
                if digits.count == 4 { onSubmit() }
            }
            .onAppear { focused = true }
            .accessibilityIdentifier("applock.codeField")
    }
}

// MARK: - Lock Screen

/// The gate. Covers everything until Face ID or the code opens it.
///
/// Biometrics fire once on appear rather than behind a button tap — that is
/// what every system-standard lock does, and making the common case a tap is
/// friction for no security. The code stays on screen the whole time as the
/// fallback, so a failed or cancelled scan needs no second gesture.
struct AppLockScreen: View {
    @ObservedObject var lock: AppLockService

    @State private var code: String = ""
    @State private var failed: Bool = false
    @State private var shake: CGFloat = 0
    /// Bumped on every miss; drives the error haptic.
    @State private var misses = 0
    /// Guards against re-prompting on every re-render while a scan is up.
    @State private var biometricsAttempted = false

    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()

            VStack(spacing: Theme.Spacing.lg) {
                Spacer()

                Text("🕯️")
                    .font(.system(size: 44))

                Text("Verg is locked")
                    .font(Theme.Typography.title2)
                    .foregroundColor(Theme.Colors.primaryText)

                // Ticks once a second so a wait counts down. The field is
                // taken away for the wait rather than greyed out, so when it
                // comes back it appears fresh and takes focus by itself —
                // the keyboard is simply there again at zero.
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    VStack(spacing: Theme.Spacing.sm) {
                        if let wait = lock.remainingLockout() {
                            AppLockWaitNotice(seconds: wait)
                        } else {
                            AppLockCodeField(
                                style: lock.codeStyle,
                                placeholder: lock.codeStyle == .fourDigit ? "••••" : "Code",
                                text: $code,
                                onSubmit: attemptUnlock
                            )
                            .frame(maxWidth: lock.codeStyle == .fourDigit ? 180 : .infinity)
                            .offset(x: shake)

                            if failed {
                                Text(AppLockWaitNotice.missMessage(lock))
                                    .font(Theme.Typography.footnote)
                                    .foregroundColor(.red)
                                    .multilineTextAlignment(.center)
                                    .transition(.opacity)
                            }
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.xl)

                if let label = lock.biometryLabel, let icon = lock.biometryIcon {
                    Button {
                        Task { await runBiometrics() }
                    } label: {
                        Label("Unlock with \(label)", systemImage: icon)
                            .font(Theme.Typography.body)
                            .foregroundColor(Theme.Colors.accent)
                    }
                    .padding(.top, Theme.Spacing.xxs)
                    .accessibilityIdentifier("applock.biometrics")
                }

                Spacer()
                Spacer()
            }
        }
        .sensoryFeedback(.error, trigger: misses)
        .task {
            guard !biometricsAttempted else { return }
            biometricsAttempted = true
            await runBiometrics()
        }
        // No identifier on this container. An `accessibilityIdentifier` on a
        // SwiftUI container can promote it to a single accessibility element
        // and hide its children — which it did here, making the code field
        // unreachable to both VoiceOver and the UI tests while the identical
        // field inside the set-up sheet was fine. The title text identifies
        // the screen instead.
    }

    private func runBiometrics() async {
        _ = await lock.authenticateWithBiometrics()
    }

    private func attemptUnlock() {
        guard !code.isEmpty else { return }
        if lock.unlock(with: code) {
            code = ""
            failed = false
        } else {
            withAnimation(.easeInOut(duration: 0.08).repeatCount(3, autoreverses: true)) {
                shake = 8
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                shake = 0
            }
            withAnimation { failed = true }
            misses += 1
            code = ""
            AppLockWaitNotice.announceIfWaiting(lock)
        }
    }
}

// MARK: - Wait Notice

/// What shows in place of the code field while a wait runs, shared by the
/// lock screen and the turn-off sheet.
struct AppLockWaitNotice: View {
    let seconds: TimeInterval

    var body: some View {
        VStack(spacing: Theme.Spacing.xxs) {
            Text("Too many tries.")
            Text("Try again in \(AppLockService.lockoutCountdown(seconds))")
                .monospacedDigit()
        }
        .font(Theme.Typography.footnote)
        .foregroundColor(.red)
        .multilineTextAlignment(.center)
        // One element, read in words: "4:32" spoken aloud is not a time.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppLockService.lockoutMessage(seconds))
        .accessibilityIdentifier("applock.lockout")
    }

    /// The line under the field after a miss. Warns once a wait is close, so
    /// the first one is never a surprise.
    @MainActor
    static func missMessage(_ lock: AppLockService) -> String {
        guard let left = lock.triesBeforeWait else { return "Wrong code." }
        return "Wrong code. \(left) \(left == 1 ? "try" : "tries") left before a wait."
    }

    /// The field VoiceOver was on just vanished; say why.
    @MainActor
    static func announceIfWaiting(_ lock: AppLockService) {
        guard let wait = lock.remainingLockout() else { return }
        AccessibilityNotification.Announcement(AppLockService.lockoutMessage(wait)).post()
    }
}

// MARK: - Set-up Sheet

/// Choose a style, enter a code, confirm it. The no-recovery warning is on
/// screen before the code is accepted, not buried after the fact — losing the
/// code means losing the journal, and that has to be said up front.
struct AppLockSetupSheet: View {
    @ObservedObject var lock: AppLockService
    /// Called with `true` once a code is set, `false` if the user backs out —
    /// Settings uses it to put the toggle back where it was.
    let onFinish: (Bool) -> Void

    @State private var style: AppLockService.CodeStyle = .fourDigit
    @State private var first: String = ""
    @State private var second: String = ""
    @State private var stage: Stage = .enter
    @State private var error: String?

    private enum Stage { case enter, confirm }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: Theme.Spacing.lg) {
                    if stage == .enter {
                        Picker("Code style", selection: $style) {
                            Text("4 digits").tag(AppLockService.CodeStyle.fourDigit)
                            Text("Text").tag(AppLockService.CodeStyle.passphrase)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: style) { _, _ in
                            first = ""; second = ""; error = nil
                        }
                        .accessibilityIdentifier("applock.stylePicker")
                    }

                    Text(stage == .enter ? "Choose a code." : "Enter it again.")
                        .font(Theme.Typography.body)
                        .foregroundColor(Theme.Colors.primaryText)

                    AppLockCodeField(
                        style: style,
                        placeholder: style == .fourDigit ? "••••" : "Code",
                        text: stage == .enter ? $first : $second,
                        onSubmit: advance
                    )
                    .frame(maxWidth: style == .fourDigit ? 180 : .infinity)
                    // A fresh field per stage and per style: each new
                    // identity runs its own onAppear focus, which is what
                    // brings the keyboard up. Without the style in the id,
                    // flipping 4 digits → Text left the same unfocused field
                    // sitting there, silently asking for a tap that did
                    // nothing — the keyboard never came.
                    .id("\(style)-\(stage)")

                    if let error {
                        Text(error)
                            .font(Theme.Typography.footnote)
                            .foregroundColor(.red)
                    }

                    Text("If you forget this code, there is no way back into your journal. Verg keeps everything on your phone — there is no account to reset it from.")
                        .font(Theme.Typography.footnote)
                        .foregroundColor(Theme.Colors.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Theme.Spacing.sm)

                    Spacer()
                }
                .padding(Theme.Spacing.md)
            }
            .navigationTitle("Lock App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { onFinish(false) }
                        .foregroundColor(Theme.Colors.accent)
                }
                if style == .passphrase {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(stage == .enter ? "Next" : "Set") { advance() }
                            .foregroundColor(Theme.Colors.accent)
                            .disabled(currentText.isEmpty)
                    }
                }
            }
        }
        .presentationDetents([.medium])
        .interactiveDismissDisabled()
    }

    private var currentText: String {
        stage == .enter ? first : second
    }

    private func advance() {
        error = nil
        switch stage {
        case .enter:
            guard !first.isEmpty else { return }
            if style == .fourDigit && first.count != 4 {
                error = "Four digits."
                return
            }
            stage = .confirm
        case .confirm:
            guard !second.isEmpty else { return }
            guard first == second else {
                error = "Those didn't match."
                second = ""
                stage = .enter
                first = ""
                return
            }
            guard lock.setCode(first, style: style) else {
                error = "Couldn't save the code. Try again."
                return
            }
            onFinish(true)
        }
    }
}

// MARK: - Confirm Sheet

/// Turning the lock *off* requires the current code. Without this the lock
/// is decorative: anyone holding an unlocked phone could flip the switch in
/// Settings and walk straight in.
struct AppLockConfirmSheet: View {
    @ObservedObject var lock: AppLockService
    let onFinish: (Bool) -> Void

    @State private var code: String = ""
    @State private var error: String?
    @State private var misses = 0

    var body: some View {
        NavigationView {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                VStack(spacing: Theme.Spacing.lg) {
                    Text("Enter your code to turn the lock off.")
                        .font(Theme.Typography.body)
                        .foregroundColor(Theme.Colors.primaryText)
                        .multilineTextAlignment(.center)

                    // Same wait as the lock screen: this sheet is a second
                    // door to the same code, so it cannot be a way around it.
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        VStack(spacing: Theme.Spacing.lg) {
                            if let wait = lock.remainingLockout() {
                                AppLockWaitNotice(seconds: wait)
                            } else {
                                AppLockCodeField(
                                    style: lock.codeStyle,
                                    placeholder: lock.codeStyle == .fourDigit ? "••••" : "Code",
                                    text: $code,
                                    onSubmit: attempt
                                )
                                .frame(maxWidth: lock.codeStyle == .fourDigit ? 180 : .infinity)

                                if let error {
                                    Text(error)
                                        .font(Theme.Typography.footnote)
                                        .foregroundColor(.red)
                                        .multilineTextAlignment(.center)
                                }
                            }
                        }
                    }

                    Spacer()
                }
                .padding(Theme.Spacing.md)
            }
            .navigationTitle("Lock App")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { onFinish(false) }
                        .foregroundColor(Theme.Colors.accent)
                }
            }
        }
        .presentationDetents([.medium])
        .sensoryFeedback(.error, trigger: misses)
    }

    private func attempt() {
        guard !code.isEmpty else { return }
        if lock.verify(code) {
            lock.disable()
            onFinish(true)
        } else {
            error = AppLockWaitNotice.missMessage(lock)
            misses += 1
            code = ""
            AppLockWaitNotice.announceIfWaiting(lock)
        }
    }
}
