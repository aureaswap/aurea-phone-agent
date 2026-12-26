// AUREA Dive operation level-up (2026-12-26, 準備中).
// Pure decision logic (Foundation only) that sits beside
// PlanExecutor / AureaVisibleOperation /
// AureaScreenShareAI without changing them: when to wait
// instead of retrying, what to do when the screen did not
// change, whether the front app is the expected one, which
// input field (if any) to use, when a tap is too ambiguous
// to make, how an interrupted run resumes, what the visible
// stage narrates, what an approval card must say, and how
// stale a shared frame is. Nothing here taps, types, sends,
// or stores anything; callers act on the returned decision.
// Emergency stop wins over every decision. Labels are only
// compared, never logged or returned beyond a capped count.
import Foundation

enum AureaOperationLevelUp {
    static let preparingLabel = "準備中"

    static func normalized(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    // MARK: 1. Wait, do not retry, while loading

    enum WaitDecision: Equatable {
        case stopped
        case proceed
        case wait(seconds: Double)
        /// Waited long enough: stop waiting and replan
        /// instead of scrolling/retrying blindly.
        case giveUpReplan
    }

    static let loadingMarkers = [
        "読み込み中", "読込中", "処理中", "お待ちください",
        "しばらくお待ち", "通信中", "送信中", "保存中",
        "loading", "please wait", "processing",
    ]
    static let waitBaseSeconds = 0.8
    static let waitCapSeconds = 5.0
    static let waitMaxAttempts = 5
    static let waitMaxTotalSeconds = 12.0

    static func isLoading(labels: [String]) -> Bool {
        labels.contains { label in
            let folded = normalized(label)
            return loadingMarkers.contains { folded.contains($0) }
        }
    }

    /// While a loading marker is on screen the next move is
    /// to wait, never to scroll or re-tap. Each attempt
    /// waits longer (0.8, 1.6, 3.2, then capped at 5s);
    /// past the attempt/total cap the caller replans.
    static func waitDecision(labels: [String], attempt: Int,
                             waitedSeconds: Double,
                             emergencyStopped: Bool) -> WaitDecision {
        if emergencyStopped { return .stopped }
        guard isLoading(labels: labels) else { return .proceed }
        let tries = max(0, attempt)
        if tries >= waitMaxAttempts
            || waitedSeconds >= waitMaxTotalSeconds {
            return .giveUpReplan
        }
        let grown = waitBaseSeconds * pow(2.0, Double(tries))
        return .wait(seconds: min(waitCapSeconds, grown))
    }

    // MARK: 2. Screen did not change

    enum LastAction: Equatable {
        case tap, scrollDown, scrollUp, type, back, openApp
    }

    enum UnchangedDecision: Equatable {
        case stopped
        case changed
        case waitMore
        case goBack
        case reverseScroll
        case replan
        case abort
    }

    /// Jaccard similarity of two label sets, 0...1.
    /// Two empty screens are identical (1), not "changed".
    static func labelSimilarity(before: [String],
                                after: [String]) -> Double {
        let a = Set(before.map(normalized).filter { !$0.isEmpty })
        let b = Set(after.map(normalized).filter { !$0.isEmpty })
        if a.isEmpty && b.isEmpty { return 1 }
        if a.isEmpty || b.isEmpty { return 0 }
        return Double(a.intersection(b).count)
            / Double(a.union(b).count)
    }

    /// Next move after an action, from how much the label
    /// set moved. A partly-changed screen may still be
    /// animating, so wait once; a truly unchanged screen
    /// escalates by action kind and repeat count instead
    /// of repeating the same gesture forever.
    static func unchangedDecision(before: [String],
                                  after: [String],
                                  lastAction: LastAction,
                                  unchangedCount: Int,
                                  canGoBack: Bool,
                                  emergencyStopped: Bool)
        -> UnchangedDecision {
        if emergencyStopped { return .stopped }
        let similarity = labelSimilarity(before: before,
                                         after: after)
        if similarity < 0.85 { return .changed }
        if similarity < 0.95 {
            return unchangedCount <= 0 ? .waitMore : .changed
        }
        let repeats = max(1, unchangedCount)
        switch lastAction {
        case .scrollDown, .scrollUp:
            // Likely the end of the list: try the other
            // direction once, then replan, then stop.
            if repeats == 1 { return .reverseScroll }
            return repeats == 2 ? .replan : .abort
        case .tap, .type:
            if repeats == 1 { return .replan }
            if repeats == 2 && canGoBack { return .goBack }
            return .abort
        case .openApp:
            if repeats == 1 && canGoBack { return .goBack }
            return repeats == 1 ? .replan : .abort
        case .back:
            // Back changed nothing: there is nowhere
            // further back to go.
            return .abort
        }
    }

    // MARK: 3. Front-app recognition

    enum AppDecision: Equatable {
        case stopped
        case proceed
        /// A banner/keyboard covers the screen, or the
        /// front app is not readable yet: do not judge.
        case waitAndLookAgain
        case goBack
        case relaunchExpected
        case abort
    }

    /// A notification banner or the keyboard over the
    /// expected app must never read as "wrong app", so an
    /// unreadable/covered screen waits instead of acting.
    static func appDecision(expectedNames: [String],
                            observedName: String?,
                            bannerVisible: Bool,
                            keyboardVisible: Bool,
                            onHomeScreen: Bool,
                            mismatchCount: Int,
                            emergencyStopped: Bool)
        -> AppDecision {
        if emergencyStopped { return .stopped }
        let expected = Set(expectedNames.map(normalized)
            .filter { !$0.isEmpty })
        if expected.isEmpty { return .abort }
        if let observed = observedName,
           expected.contains(normalized(observed)) {
            return .proceed
        }
        if onHomeScreen {
            return mismatchCount >= 3 ? .abort
                : .relaunchExpected
        }
        let unreadable = observedName == nil
            || normalized(observedName ?? "").isEmpty
        if unreadable && (bannerVisible || keyboardVisible) {
            return .waitAndLookAgain
        }
        if unreadable { return .waitAndLookAgain }
        // A different app is really in front.
        if bannerVisible && mismatchCount == 0 {
            return .waitAndLookAgain
        }
        switch mismatchCount {
        case ...0: return .goBack
        case 1, 2: return .relaunchExpected
        default: return .abort
        }
    }

    // MARK: 4. Input-field choice

    struct InputCandidate: Equatable {
        let id: String
        let hint: String
        let nearbyHeading: String
        let isFocused: Bool
        let isPassword: Bool
        let isEnabled: Bool
        let isVisible: Bool
        /// Centre as a fraction of the screen, 0...1.
        let x: Double
        let y: Double
    }

    enum InputDecision: Equatable {
        case stopped
        case choose(id: String, score: Int)
        /// Top score is tied: choosing would be a guess.
        case ambiguous(ids: [String])
        case none
    }

    static let inputScoreThreshold = 20

    /// Scores visible, enabled, non-password fields by
    /// hint match, nearby heading, focus, and distance
    /// from the expected height. Password fields are
    /// never chosen, even when the query asks for one.
    static func inputDecision(query: String,
                              candidates: [InputCandidate],
                              expectedY: Double? = nil,
                              emergencyStopped: Bool)
        -> InputDecision {
        if emergencyStopped { return .stopped }
        let wanted = normalized(query)
        guard !wanted.isEmpty else { return .none }
        var scored: [(id: String, score: Int)] = []
        for field in candidates
        where field.isVisible && field.isEnabled
            && !field.isPassword {
            var score = 0
            let hint = normalized(field.hint)
            let heading = normalized(field.nearbyHeading)
            if hint == wanted { score += 50 }
            else if hint.contains(wanted)
                || wanted.contains(hint) && !hint.isEmpty {
                score += 30
            }
            if heading == wanted { score += 25 }
            else if !heading.isEmpty
                && (heading.contains(wanted)
                    || wanted.contains(heading)) {
                score += 15
            }
            if field.isFocused { score += 15 }
            if let expectedY {
                let distance = abs(field.y - expectedY)
                if distance <= 0.1 { score += 10 }
                else if distance <= 0.25 { score += 5 }
            }
            if score >= inputScoreThreshold {
                scored.append((field.id, score))
            }
        }
        guard let top = scored.map { $0.score }.max() else {
            return .none
        }
        let winners = scored.filter { $0.score == top }
            .map(\.id).sorted()
        if winners.count > 1 { return .ambiguous(ids: winners) }
        return .choose(id: winners[0], score: top)
    }

    // MARK: 5. Ambiguous tap avoidance

    struct TapCandidate: Equatable {
        let id: String
        let label: String
        /// Text near the candidate (row heading etc.).
        let context: String
        let x: Double
        let y: Double
    }

    enum TapDecision: Equatable {
        case stopped
        case tap(id: String)
        /// Same-name candidates cannot be told apart:
        /// do not tap; ask the owner which one.
        case askConfirmation(count: Int)
        case notFound
    }

    /// `contextHint` / `preferUpperHalf` may separate
    /// same-name candidates only when they produce one
    /// clear winner; otherwise the tap is withheld.
    static func tapDecision(targetLabel: String,
                            candidates: [TapCandidate],
                            contextHint: String? = nil,
                            preferUpperHalf: Bool? = nil,
                            emergencyStopped: Bool)
        -> TapDecision {
        if emergencyStopped { return .stopped }
        let wanted = normalized(targetLabel)
        let matches = candidates.filter {
            normalized($0.label) == wanted
        }
        if matches.isEmpty { return .notFound }
        if matches.count == 1 { return .tap(id: matches[0].id) }
        var scored: [(id: String, score: Int)] = []
        for match in matches {
            var score = 0
            if let hint = contextHint.map(normalized),
               !hint.isEmpty,
               normalized(match.context).contains(hint) {
                score += 10
            }
            if let upper = preferUpperHalf,
               (match.y < 0.5) == upper {
                score += 1
            }
            scored.append((match.id, score))
        }
        let ranked = scored.sorted { $0.score > $1.score }
        if ranked[0].score > ranked[1].score
            && ranked[0].score >= 10 {
            return .tap(id: ranked[0].id)
        }
        return .askConfirmation(count: matches.count)
    }

    // MARK: 6. Interrupt, checkpoint, resume

    enum StepKind: Equatable {
        case normal
        /// Send / submit / pay-like: resuming into or
        /// past one always needs a fresh confirmation,
        /// because it may already have gone through.
        case send
    }

    enum PauseReason: Equatable {
        case interrupted
        case emergencyStop
    }

    enum ResumeDecision: Equatable {
        case stopped
        case done
        case resume(step: Int)
        case reconfirmSend(step: Int)
    }

    struct Checkpoint: Equatable {
        let totalSteps: Int
        let kinds: [Int: StepKind]
        private(set) var completed: Set<Int> = []
        /// Step that was started but not confirmed done.
        private(set) var inFlight: Int?
        private(set) var paused: PauseReason?

        init(totalSteps: Int, kinds: [Int: StepKind] = [:]) {
            self.totalSteps = max(0, totalSteps)
            self.kinds = kinds
        }

        mutating func start(step: Int) {
            guard paused == nil, step >= 0,
                  step < totalSteps,
                  !completed.contains(step) else { return }
            inFlight = step
        }

        mutating func complete(step: Int) {
            guard step >= 0, step < totalSteps else { return }
            completed.insert(step)
            if inFlight == step { inFlight = nil }
        }

        mutating func pause(_ reason: PauseReason) {
            paused = reason
        }

        /// First step not yet completed; completed steps
        /// are skipped, never redone.
        var nextStep: Int? {
            (0..<totalSteps).first { !completed.contains($0) }
        }

        /// Resuming clears an interrupt pause only. An
        /// emergency-stop pause, or a live emergency stop,
        /// keeps everything stopped. A send step that is
        /// next, or was in flight when paused, must be
        /// reconfirmed before anything runs.
        mutating func resume(emergencyStopped: Bool)
            -> ResumeDecision {
            if emergencyStopped || paused == .emergencyStop {
                paused = .emergencyStop
                return .stopped
            }
            guard let next = nextStep else {
                paused = nil
                return .done
            }
            if let flight = inFlight, kinds[flight] == .send,
               !completed.contains(flight) {
                return .reconfirmSend(step: flight)
            }
            if kinds[next] == .send && paused != nil {
                return .reconfirmSend(step: next)
            }
            paused = nil
            return .resume(step: next)
        }

        /// Owner reconfirmed a send step: clear the pause
        /// and point at that step (still not completed).
        mutating func confirmSend(step: Int,
                                  emergencyStopped: Bool)
            -> ResumeDecision {
            if emergencyStopped { return .stopped }
            guard kinds[step] == .send,
                  !completed.contains(step) else {
                return resume(emergencyStopped: false)
            }
            paused = nil
            inFlight = nil
            return .resume(step: step)
        }
    }

    // MARK: 7. Visible operation events

    enum EventPhase: Equatable {
        case before, during, after, failed
    }

    struct VisibleEvent: Equatable {
        let narration: String
        /// Highlight centre, clamped to the screen;
        /// nil when the step has no place.
        let highlightX: Double?
        let highlightY: Double?
        let highlightRadius: Double
        let highlightOpacity: Double
    }

    static func visibleEvent(phase: EventPhase,
                             action: LastAction,
                             label: String,
                             x: Double?, y: Double?,
                             emergencyStopped: Bool)
        -> VisibleEvent {
        if emergencyStopped {
            return VisibleEvent(
                narration: "緊急停止のため止めました",
                highlightX: nil, highlightY: nil,
                highlightRadius: 0, highlightOpacity: 0)
        }
        let name = String(normalized(label).prefix(24))
        let quoted = name.isEmpty ? "" : "「\(name)」"
        let verb: String
        switch action {
        case .tap: verb = "タップ"
        case .scrollDown, .scrollUp: verb = "スクロール"
        case .type: verb = "文字入力"
        case .back: verb = "戻る操作"
        case .openApp: verb = "アプリを開く操作"
        }
        let narration: String
        switch phase {
        case .before:
            narration = "これから\(quoted)\(verb)をします"
        case .during:
            narration = "\(quoted)\(verb)をしています"
        case .after:
            narration = "\(quoted)\(verb)が終わりました"
        case .failed:
            narration = "\(quoted)\(verb)ができませんでした"
                + "。画面はそのままにしています"
        }
        let clamp = { (value: Double?) -> Double? in
            guard let value, value.isFinite else { return nil }
            return min(1, max(0, value))
        }
        let radius: Double
        let opacity: Double
        switch phase {
        case .before: radius = 0.09; opacity = 0.5
        case .during: radius = 0.06; opacity = 0.9
        case .after: radius = 0.07; opacity = 0.4
        case .failed: radius = 0.09; opacity = 0.7
        }
        let hx = clamp(x), hy = clamp(y)
        return VisibleEvent(
            narration: narration,
            highlightX: hx, highlightY: hy,
            highlightRadius: hx == nil || hy == nil ? 0 : radius,
            highlightOpacity: hx == nil || hy == nil ? 0 : opacity)
    }

    // MARK: 8. Approval card content

    enum RiskLevel: Equatable {
        case low, medium, high
    }

    struct ApprovalCard: Equatable {
        let what: String
        let whereText: String
        let risk: RiskLevel
        let riskNote: String
        let reversible: Bool
        let reversibilityNote: String
        /// False while emergency-stopped: the card may be
        /// shown, but approving must not run anything.
        let canApprove: Bool
    }

    static func approvalCard(action: LastAction,
                             label: String,
                             appName: String,
                             isSend: Bool,
                             isPurchase: Bool,
                             isDelete: Bool,
                             emergencyStopped: Bool)
        -> ApprovalCard {
        let name = String(normalized(label).prefix(24))
        let app = String(normalized(appName).prefix(24))
        let what: String
        if isPurchase { what = "購入を確定します" }
        else if isDelete { what = "削除します" }
        else if isSend { what = "送信します" }
        else {
            switch action {
            case .tap:
                what = name.isEmpty ? "タップします"
                    : "「\(name)」をタップします"
            case .type: what = "文字を入力します"
            case .scrollDown, .scrollUp:
                what = "画面をスクロールします"
            case .back: what = "前の画面へ戻ります"
            case .openApp:
                what = name.isEmpty ? "アプリを開きます"
                    : "「\(name)」を開きます"
            }
        }
        let risk: RiskLevel
        let riskNote: String
        let reversible: Bool
        if isPurchase {
            risk = .high
            riskNote = "お金が動きます。金額を画面で"
                + "確かめてから承認してください"
            reversible = false
        } else if isDelete {
            risk = .high
            riskNote = "消したものは戻せないことがあります"
            reversible = false
        } else if isSend {
            risk = .high
            riskNote = "相手に届いた後は取り消せません"
            reversible = false
        } else if action == .type {
            risk = .medium
            riskNote = "入力した文字は送信前なら直せます"
            reversible = true
        } else {
            risk = .low
            riskNote = "画面が変わるだけです"
            reversible = true
        }
        return ApprovalCard(
            what: what,
            whereText: app.isEmpty ? "今の画面" : app,
            risk: risk,
            riskNote: riskNote,
            reversible: reversible,
            reversibilityNote: reversible
                ? "あとから戻せます"
                : "承認した後は取り消せません",
            canApprove: !emergencyStopped)
    }

    // MARK: 9. Screen-share frame freshness

    enum FrameDecision: Equatable {
        case stopped
        case fresh
        /// Usable, but ask the sender for a keyframe.
        case agingRequestKeyframe
        /// Too old to judge fine detail: lower the
        /// resolution and request a keyframe.
        case staleLowerResolution
        /// Do not act on this frame at all.
        case expiredDoNotUse
    }

    static func frameDecision(ageSeconds: Double,
                              emergencyStopped: Bool)
        -> FrameDecision {
        if emergencyStopped { return .stopped }
        let age = ageSeconds.isFinite
            ? max(0, ageSeconds) : Double.infinity
        switch age {
        case ...3: return .fresh
        case ...8: return .agingRequestKeyframe
        case ...15: return .staleLowerResolution
        default: return .expiredDoNotUse
        }
    }
}
