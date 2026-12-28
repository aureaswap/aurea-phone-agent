// 学習キャッシュバック (preparing) in-app screen:
// big balance card first (今月の貢献度 large, with
// クレジット / ポイント conversion, progress
// to 100 and the 受け取る button), then 今日の質問
// (answer stored on this device only), みんなの答え
// (anonymous aggregate, still 0件), 月間集計, the
// paid-plan unlock note and emergency stop. Amounts
// come only from a real signed-in summary reply;
// claim sends consent + choice + unlock and shows
// granted: false honestly. Emergency stop blocks
// every send / claim.
import SwiftUI

struct AureaTalkCashbackView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var summary:
        AureaTalkCashback.SummaryState? = nil
    @State private var serverStatus:
        AureaTalkCashback.ServerStatus? = nil
    @State private var showClaim = false
    @State private var choice:
        AureaTalkCashback.Choice = .credits
    @State private var unlock:
        AureaTalkCashback.Unlock = .monthlyCashback
    @State private var consent = false
    @State private var claimMonthKey: String? = nil
    @State private var sending = false
    @State private var answer = ""
    @State private var answerSaved = false

    private let client = AureaTalkCashbackClient()

    private var months: [AureaTalkCashback.Month] {
        summary?.months ?? []
    }

    private var claimable: [AureaTalkCashback.Month] {
        AureaTalkCashback.claimableMonths(months)
    }

    private var claimMonth: AureaTalkCashback.Month? {
        if let claimMonthKey,
           let picked = claimable.first(
               where: { $0.month == claimMonthKey }) {
            return picked
        }
        return AureaTalkCashback.defaultClaimMonth(
            months, now: Date())
    }

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    Text(AureaTalkCashback.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    balanceCard
                    if showClaim {
                        claimSection
                    }
                    questionSection
                    everyoneSection
                    monthlySection
                    paidPlanSection
                    emergencySection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaTalkCashback.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .alert("お知らせ", isPresented: Binding(
                get: { notice != nil },
                set: { if !$0 { notice = nil } })) {
                Button("閉じる", role: .cancel) {
                    notice = nil
                }
            } message: {
                Text(notice ?? "")
            }
            .task { await load() }
            .onAppear { loadAnswer() }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("VertFace")
                .resizable().scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    Aurea.gold, lineWidth: 1.5))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(AureaTalkCashback.title)
                    .font(.system(size: 22,
                                  weight: .heavy))
                    .foregroundStyle(.white)
                Text(AureaTalkCashback.subtitle)
                    .font(.system(size: 13,
                                  weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
            Spacer()
            Text(AureaTalkCashback.preparing)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(Aurea.gold))
        }
    }

    // MARK: - Balance (large, real values only)

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(AureaTalkCashback.balanceTitle)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Aurea.muted)
            switch summary {
            case .loaded:
                loadedBalance
            case .signInRequired:
                Text("—")
                    .font(.system(size: 56,
                                  weight: .heavy))
                    .foregroundStyle(Aurea.muted)
                Text(AureaTalkCashback.signInLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            case .unavailable:
                Text("—")
                    .font(.system(size: 56,
                                  weight: .heavy))
                    .foregroundStyle(Aurea.muted)
                Text(AureaTalkCashback.unavailableLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
                reloadButton
            case nil:
                Text(AureaTalkCashback.loadingLine)
                    .font(.system(size: 15))
                    .foregroundStyle(Aurea.muted)
            }
            Text(AureaTalkCashback.conversionNote)
                .font(.system(size: 12))
                .foregroundStyle(Aurea.muted)
            // Real server state from
            // /api/learning-cashback/status; until it
            // answers (or if it never does) the sheet
            // keeps its honest 準備中 wording above.
            if let serverStatus {
                Text(serverStatus.line)
                    .font(.system(size: 12,
                                  weight: .bold))
                    .foregroundStyle(serverStatus.isLive
                                     ? .white
                                     : Aurea.gold)
                    .accessibilityIdentifier(
                        "talk-cashback-server-status")
            }
            receiveButton
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.gold, lineWidth: 2))
        .accessibilityIdentifier("talk-cashback-balance")
    }

    private var loadedBalance: some View {
        let contribution = AureaTalkCashback
            .totalContribution(months)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline,
                   spacing: 6) {
                Text(AureaTalkCashback.formatAmount(
                    contribution))
                    .font(.system(size: 56,
                                  weight: .heavy))
                    .foregroundStyle(Aurea.gold)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("貢献度")
                    .font(.system(size: 16,
                                  weight: .bold))
                    .foregroundStyle(.white)
            }
            Text(AureaTalkCashback
                .totalConversionLine(months))
                .font(.system(size: 15,
                              weight: .semibold))
                .foregroundStyle(.white)
            if contribution <= 0 {
                Text("数えられた残高はまだ0です。"
                     + "AUREAと話して、品質ゲートを"
                     + "通って採用された学習が"
                     + "数えられます。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ProgressView(
                value: AureaTalkCashback
                    .nextGoalFraction(contribution))
                .tint(Aurea.gold)
            Text(AureaTalkCashback.progressLine(
                contribution))
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            if summary?.granted == false {
                Text("付与は準備中です（granted: false）。"
                     + "まだ残高には入っていません。")
                    .font(.system(size: 12,
                                  weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
        }
    }

    private var receiveButton: some View {
        Button {
            if emergencyStopped {
                notice = AureaTalkCashback
                    .claimGateNotice(
                        .blockedEmergencyStop)
            } else {
                showClaim.toggle()
            }
        } label: {
            Text(AureaTalkCashback.receiveLabel
                 + "（" + AureaTalkCashback.preparing
                 + "）")
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity,
                       minHeight: 52)
                .background(RoundedRectangle(
                    cornerRadius: 14).fill(Aurea.gold))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("talk-cashback-receive")
    }

    private var reloadButton: some View {
        Button("もう一度読み込む") {
            Task { await load() }
        }
        .frame(maxWidth: .infinity, minHeight: 48)
        .accessibilityIdentifier("talk-cashback-reload")
    }

    // MARK: - Claim (2択 + 解放方法 + 同意)

    private var claimSection: some View {
        section("受け取り方法") {
            Text("受け取る形を選んでください。")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            HStack(spacing: 6) {
                ForEach(
                    AureaTalkCashback.Choice.allCases,
                    id: \.rawValue) { candidate in
                    chip(candidate.label,
                         on: candidate == choice) {
                        choice = candidate
                    }
                    .accessibilityIdentifier(
                        "talk-cashback-choice-"
                            + candidate.rawValue)
                }
            }
            Text("解放方法")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            HStack(spacing: 6) {
                ForEach(
                    AureaTalkCashback.Unlock.allCases,
                    id: \.rawValue) { candidate in
                    chip(candidate.label,
                         on: candidate == unlock) {
                        unlock = candidate
                    }
                    .accessibilityIdentifier(
                        "talk-cashback-unlock-"
                            + candidate.rawValue)
                }
            }
            if claimable.isEmpty {
                Text(AureaTalkCashback.claimGateNotice(
                    .blockedNoClaimableMonth))
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            } else {
                Text("対象の月")
                    .font(.system(size: 14,
                                  weight: .bold))
                    .foregroundStyle(.white)
                ScrollView(.horizontal,
                           showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(claimable) { month in
                            chip(month.month
                                 + "・貢献度"
                                 + AureaTalkCashback
                                     .formatAmount(
                                         month
                                             .contributionPoints),
                                 on: month.month
                                     == claimMonth?.month) {
                                claimMonthKey = month.month
                            }
                            .accessibilityIdentifier(
                                "talk-cashback-month-"
                                    + month.month)
                        }
                    }
                }
                if let claimMonth {
                    Text(claimMonth.conversionLine)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
            }
            Toggle(AureaTalkCashback.consentLabel,
                   isOn: $consent)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .tint(Aurea.gold)
                .accessibilityIdentifier(
                    "talk-cashback-consent")
            Button(sending
                   ? "送信しています…"
                   : "この内容で受け取る（"
                       + AureaTalkCashback.preparing
                       + "）") {
                Task { await submitClaim() }
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .disabled(sending)
            .accessibilityIdentifier(
                "talk-cashback-claim-submit")
        }
    }

    private func submitClaim() async {
        let gate = AureaTalkCashback.claimGate(
            emergencyStopped: emergencyStopped,
            signedIn: client.signedIn,
            consent: consent, month: claimMonth)
        guard gate == .ready, let claimMonth else {
            notice = AureaTalkCashback
                .claimGateNotice(gate)
            return
        }
        sending = true
        let result = await client.claim(
            month: claimMonth.month, choice: choice,
            unlock: unlock)
        sending = false
        notice = result.message
        if result == .granted || result == .preparing
            || result == .alreadyRecorded {
            await load()
        }
    }

    // MARK: - 今日の質問 / みんなの答え

    private var questionSection: some View {
        section(AureaTalkCashback.questionTitle) {
            Text(AureaTalkCashback.question(for: Date()))
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            TextField("あなたの答え（端末内だけに保存）",
                      text: $answer, axis: .vertical)
                .font(.system(size: 16))
                .lineLimit(3...6)
                .padding(10)
                .background(RoundedRectangle(
                    cornerRadius: 12).fill(Aurea.navy))
                .foregroundStyle(.white)
                .accessibilityIdentifier(
                    "talk-cashback-answer-field")
                .onChange(of: answer) { _, new in
                    let stored = UserDefaults.standard
                        .string(forKey: AureaTalkCashback
                            .answerDefaultsKey(
                                for: Date()))
                    answerSaved = stored != nil
                        && AureaTalkCashback
                            .normalizeAnswer(new) == stored
                }
            Text(AureaTalkCashback.answerNote)
                .font(.system(size: 12))
                .foregroundStyle(Aurea.muted)
            if answerSaved {
                Text(AureaTalkCashback.answerSavedLine)
                    .font(.system(size: 13,
                                  weight: .bold))
                    .foregroundStyle(Aurea.gold)
            }
            Button(AureaTalkCashback.answerSaveLabel) {
                saveAnswer()
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "talk-cashback-answer-save")
        }
    }

    private func loadAnswer() {
        let key = AureaTalkCashback
            .answerDefaultsKey(for: Date())
        answer = UserDefaults.standard
            .string(forKey: key) ?? ""
        answerSaved = !answer.isEmpty
    }

    private func saveAnswer() {
        let key = AureaTalkCashback
            .answerDefaultsKey(for: Date())
        guard let normalized = AureaTalkCashback
            .normalizeAnswer(answer) else {
            UserDefaults.standard.removeObject(
                forKey: key)
            answerSaved = false
            notice = "答えを入力してください。"
            return
        }
        UserDefaults.standard.set(normalized,
                                  forKey: key)
        answer = normalized
        answerSaved = true
    }

    private var everyoneSection: some View {
        section(AureaTalkCashback.everyoneTitle) {
            Text(AureaTalkCashback.everyoneNote)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
        }
    }

    // MARK: - 月間集計 / 有料プラン / 緊急停止

    private var monthlySection: some View {
        section(AureaTalkCashback.monthlyTitle) {
            Text(AureaTalkCashback.monthlyNote)
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            switch summary {
            case .loaded:
                if months.isEmpty {
                    Text(AureaTalkCashback
                        .monthlyEmptyLine)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
                ForEach(months) { month in
                    VStack(alignment: .leading,
                           spacing: 2) {
                        HStack(spacing: 6) {
                            Text(month.month)
                                .font(.system(
                                    size: 15,
                                    weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("貢献度"
                                 + AureaTalkCashback
                                     .formatAmount(
                                         month
                                             .contributionPoints))
                                .font(.system(
                                    size: 15,
                                    weight: .bold))
                                .foregroundStyle(Aurea.gold)
                        }
                        Text(month.conversionLine)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
                    .background(RoundedRectangle(
                        cornerRadius: 12)
                        .fill(Aurea.navy))
                }
            case .signInRequired:
                Text(AureaTalkCashback.signInLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            case .unavailable, nil:
                Text(AureaTalkCashback.unavailableLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
        }
    }

    private var paidPlanSection: some View {
        section(AureaTalkCashback.paidPlanTitle) {
            Text(AureaTalkCashback.paidPlanNote)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            ForEach(AureaTalkCashback.paidPlanLines,
                    id: \.self) { line in
                Text(line)
                    .font(.system(size: 14,
                                  weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
    }

    private var emergencySection: some View {
        section("緊急停止") {
            Text(AureaTalkCashback.emergencyLine(
                emergencyStopped: emergencyStopped))
                .font(.system(size: 14))
                .foregroundStyle(emergencyStopped
                                 ? Aurea.warn
                                 : Aurea.muted)
        }
    }

    private func load() async {
        async let status = client.serverStatus()
        summary = await client.summary()
        serverStatus = await status
    }

    private func section(
        _ title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }

    private func chip(
        _ label: String, on: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(on ? Color.black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule()
                    .fill(on ? Aurea.gold : Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
