// 話すだけで貯まる学習キャッシュバック inside
// AUREA Dive, 準備中 (2026-12-26). Big balance card
// (今月の貢献度 + クレジット / ポイント換算 +
// 100までの進捗 + 受け取るボタン), 今日の質問 with
// an on-device-only answer, みんなの答え (anonymous
// aggregate only), 月間集計 (UTC) and the paid-plan
// unlock note.
//
// Honest state: the summary / claim API is live but
// preparing (granted: false); nothing is granted yet.
// Numbers come only from a real signed-in summary
// reply — not signed in / not connected shows no
// amount. Conversion is the existing provisional one
// (採用100トークン = 貢献度1、1日上限50、
// 100貢献度 = 100ポイント /
// 0.05クレジット。スマホAIではAUR受け取りなし) and is not changed here. The
// daily answer is stored on this device only and is
// never sent; みんなの答え has no real aggregate
// source yet (0件, 準備中). Emergency stop blocks
// every send / claim. /record is never called.
import Foundation

enum AureaTalkCashback {
    static let title = "学習キャッシュバック"
    static let subtitle = "話すだけで貯まる"
    static let preparing = "準備中"
    static let note =
        "AUREAと話した内容が学習に採用されると、"
        + "貢献度が貯まります。月ごとに集計（UTC）し、"
        + "クレジット・ポイントのどちらかで"
        + "受け取れる形です。付与は準備中で、"
        + "まだ残高には入っていません。"
    static let balanceTitle = "あなたの残高"
    static let signInLine =
        "残高はログイン後に表示されます。"
    static let unavailableLine =
        "残高は接続後に表示されます（準備中）。"
    static let loadingLine = "残高を読み込んでいます…"
    static let receiveLabel = "受け取る"
    static let conversionNote =
        "換算の目安（暫定）: 採用100トークンで貢献度1、"
        + "1日の上限は貢献度50。100貢献度で"
        + "100ポイント／0.05クレジットです。"
    static let everyoneTitle = "みんなの答え"
    static let everyoneNote =
        "匿名の集計だけを表示します。"
        + "集計の実データは準備中で、"
        + "表示できる答えはまだ0件です。"
    /// Real aggregate answers. None exist yet (準備中).
    static let everyoneRealCount = 0
    static let monthlyTitle = "月間集計"
    static let monthlyNote =
        "集計は月ごと（UTC）です。"
        + "受け取りは月間集計の確定後か、"
        + "有料プランで解放できます。"
    static let monthlyEmptyLine =
        "月間集計はまだありません（準備中）。"
    static let paidPlanTitle = "有料プランで解放"
    static let paidPlanNote =
        "有料プランに入ると、月間集計の確定を待たずに"
        + "受け取りを解放できます（準備中・決済は"
        + "まだ行われません）。"
    static let answerNote =
        "あなたの答えはこの端末内だけに保存され、"
        + "送信されません。"
    static let answerSaveLabel = "端末内に保存する"
    static let answerSavedLine =
        "この端末内に保存しました（送信していません）。"
    static let consentLabel =
        "受け取りの内容を確認し、同意します"

    // Existing provisional conversion. Do not change
    // the amounts here; the server decides for real.
    static let tokensPerContribution = 100
    static let dailyCap = 50
    static let goalContribution = 100.0
    static let aurPerGoal = 2.0
    static let pointsPerGoal = 100.0
    static let creditsPerGoal = 0.05

    static let statusURL =
        "https://aureaswap.com/api/learning-cashback/status"
    static let summaryURL =
        "https://aureaswap.com/api/learning-cashback/summary"
    static let claimURL =
        "https://aureaswap.com/api/learning-cashback/claim"

    /// Paid-plan lines, shared with クレジット・有料プラン.
    static var paidPlanLines: [String] {
        AureaCreditsPlan.plans.map(\.line)
    }

    // MARK: - Months from the real summary reply

    struct Month: Equatable, Identifiable {
        /// "yyyy-MM" (UTC aggregation month).
        let month: String
        let contributionPoints: Double
        let creditsProvisional: Double?
        let pointsProvisional: Double?
        let aurProvisional: Double?
        var id: String { month }

        /// Server provisional values win; otherwise the
        /// existing provisional conversion estimates.
        var credits: Double {
            creditsProvisional
                ?? AureaTalkCashback.estimateCredits(
                    contributionPoints)
        }
        var points: Double {
            pointsProvisional
                ?? AureaTalkCashback.estimatePoints(
                    contributionPoints)
        }
        var aur: Double {
            aurProvisional
                ?? AureaTalkCashback.estimateAur(
                    contributionPoints)
        }
        var conversionLine: String {
            // スマホAIでは仮想通貨出金をしない
            // (2026-12-27決定): AUR換算は表示しない。
            "約"
                + AureaTalkCashback.formatAmount(credits)
                + "クレジット／約"
                + AureaTalkCashback.formatAmount(points)
                + "ポイント（暫定）"
        }
    }

    static func estimateCredits(_ contribution: Double)
        -> Double {
        max(0, contribution) / goalContribution
            * creditsPerGoal
    }

    static func estimatePoints(_ contribution: Double)
        -> Double {
        max(0, contribution) / goalContribution
            * pointsPerGoal
    }

    static func estimateAur(_ contribution: Double)
        -> Double {
        max(0, contribution) / goalContribution
            * aurPerGoal
    }

    /// "12" / "0.05" / "1.5": no trailing zeros, dot
    /// decimal separator in every locale.
    static func formatAmount(_ value: Double) -> String {
        guard value.isFinite else { return "—" }
        if value == value.rounded(),
           abs(value) < 1_000_000_000_000_000 {
            return String(Int(value))
        }
        var text = String(
            format: "%.4f",
            locale: Locale(identifier: "en_US_POSIX"),
            value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    /// 0...1 fill toward 100貢献度, real values only.
    static func progressFraction(
        _ contribution: Double) -> Double {
        guard contribution.isFinite else { return 0 }
        return min(max(contribution, 0), goalContribution)
            / goalContribution
    }

    static func remainingToGoal(
        _ contribution: Double) -> Double {
        guard contribution.isFinite else {
            return goalContribution
        }
        return max(0, goalContribution - contribution)
    }

    /// Balance total across months, like the web card:
    /// real summary values only, summed as returned.
    static func totalContribution(
        _ months: [Month]) -> Double {
        months.reduce(0) { $0 + $1.contributionPoints }
    }

    static func totalConversionLine(
        _ months: [Month]) -> String {
        let credits = months.reduce(0) { $0 + $1.credits }
        let points = months.reduce(0) { $0 + $1.points }
        return "約" + formatAmount(credits)
            + "クレジット／約" + formatAmount(points)
            + "ポイント（暫定）"
    }

    /// Progress to the next 100 (web: 次の100までの進捗).
    static func nextGoalFraction(
        _ total: Double) -> Double {
        guard total.isFinite, total > 0 else { return 0 }
        return total.truncatingRemainder(
            dividingBy: goalContribution)
            / goalContribution
    }

    static func remainingToNextGoal(
        _ total: Double) -> Double {
        guard total.isFinite, total > 0 else {
            return goalContribution
        }
        let rest = total.truncatingRemainder(
            dividingBy: goalContribution)
        return rest == 0 ? 0 : goalContribution - rest
    }

    static func progressLine(
        _ contribution: Double) -> String {
        let remaining = remainingToNextGoal(contribution)
        if remaining <= 0 {
            return "100貢献度に到達しています。"
        }
        return "次の100貢献度まであと"
            + formatAmount(remaining) + "です。"
    }

    static func isValidMonthKey(_ raw: String) -> Bool {
        let parts = raw.split(separator: "-")
        guard parts.count == 2, parts[0].count == 4,
              parts[1].count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              (2000...2100).contains(year),
              (1...12).contains(month) else { return false }
        return true
    }

    /// Parse months[] from a summary reply. Entries
    /// without a valid month / contribution are dropped;
    /// nothing is invented. Newest month first.
    static func parseMonths(
        _ raw: [[String: Any]]) -> [Month] {
        var seen = Set<String>()
        var months: [Month] = []
        for entry in raw {
            guard let month = entry["month"] as? String,
                  isValidMonthKey(month),
                  !seen.contains(month),
                  let contribution =
                    (entry["contribution_points"]
                        as? NSNumber)?.doubleValue,
                  contribution.isFinite,
                  contribution >= 0 else { continue }
            seen.insert(month)
            func provisional(_ key: String) -> Double? {
                guard let value =
                    (entry[key] as? NSNumber)?.doubleValue,
                      value.isFinite, value >= 0
                else { return nil }
                return value
            }
            months.append(Month(
                month: month,
                contributionPoints: contribution,
                creditsProvisional:
                    provisional("credits_provisional"),
                pointsProvisional:
                    provisional("points_provisional"),
                aurProvisional:
                    provisional("aur_provisional")))
        }
        return months.sorted { $0.month > $1.month }
    }

    // MARK: - Server status (measured live 2026-12-27)
    // GET /api/learning-cashback/status -> 200
    // {status: "preparing", granted_by_this_api:
    // false, subscription_live: false, ...}. The
    // sheet shows this real server state instead of
    // assuming; only status == "available" together
    // with granted_by_this_api == true may ever be
    // shown as live, and the menu preparing flag is
    // still the operator's switch, not this parse.
    struct ServerStatus: Equatable {
        let status: String
        let grantedByThisApi: Bool
        let subscriptionLive: Bool

        var isLive: Bool {
            status == "available" && grantedByThisApi
        }

        var line: String {
            if isLive {
                return "サーバー状態: 利用可能"
            }
            return "サーバー状態: 準備中"
                + "（付与はまだ行われていません）"
        }
    }

    /// Parse the status reply. Anything malformed is
    /// nil (sheet keeps its honest 準備中 wording);
    /// missing flags default to false, never true.
    static func parseServerStatus(
        httpStatus: Int, json: [String: Any]
    ) -> ServerStatus? {
        guard (200...299).contains(httpStatus),
              let status = json["status"] as? String,
              !status.isEmpty else { return nil }
        return ServerStatus(
            status: status,
            grantedByThisApi:
                json["granted_by_this_api"] as? Bool
                ?? false,
            subscriptionLive:
                json["subscription_live"] as? Bool
                ?? false)
    }

    enum SummaryState: Equatable {
        case loaded(months: [Month], granted: Bool)
        case signInRequired
        case unavailable

        var months: [Month] {
            if case .loaded(let months, _) = self {
                return months
            }
            return []
        }
        var granted: Bool {
            if case .loaded(_, let granted) = self {
                return granted
            }
            return false
        }
    }

    /// Amounts show only for a signed-in 2xx reply that
    /// really carried months[]; anything else stays an
    /// explicit non-amount state.
    static func classifySummary(
        signedIn: Bool, httpStatus: Int,
        months: [Month]?, granted: Bool?)
        -> SummaryState {
        if !signedIn { return .signInRequired }
        if httpStatus == 401 || httpStatus == 403 {
            return .signInRequired
        }
        guard (200...299).contains(httpStatus),
              let months else { return .unavailable }
        return .loaded(months: months,
                       granted: granted ?? false)
    }

    /// "yyyy-MM" of a date in UTC (aggregation month).
    static func monthKey(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone =
            TimeZone(secondsFromGMT: 0) ?? .current
        let parts = calendar.dateComponents(
            [.year, .month], from: date)
        return String(
            format: "%04d-%02d",
            parts.year ?? 0, parts.month ?? 0)
    }

    static func currentMonth(
        _ months: [Month], now: Date) -> Month? {
        let key = monthKey(for: now)
        return months.first { $0.month == key }
    }

    /// Months that can be claimed: real contribution
    /// above zero, newest first.
    static func claimableMonths(
        _ months: [Month]) -> [Month] {
        months.filter { $0.contributionPoints > 0 }
            .sorted { $0.month > $1.month }
    }

    static func defaultClaimMonth(
        _ months: [Month], now: Date) -> Month? {
        let claimable = claimableMonths(months)
        let key = monthKey(for: now)
        return claimable.first { $0.month == key }
            ?? claimable.first
    }

    // MARK: - Claim (受け取る)

    enum Choice: String, CaseIterable {
        case credits
        case points

        var label: String {
            switch self {
            case .credits: return "クレジット"
            case .points: return "ポイント"
            }
        }
    }

    enum Unlock: String, CaseIterable {
        case monthlyCashback = "monthly_cashback"
        case paidPlan = "paid_plan"

        var label: String {
            switch self {
            case .monthlyCashback:
                return "月間集計で解放"
            case .paidPlan:
                return "有料プランで解放"
            }
        }
    }

    enum ClaimGate: Equatable {
        case blockedEmergencyStop
        case blockedSignIn
        case blockedNoConsent
        case blockedNoClaimableMonth
        case ready
    }

    /// Emergency stop blocks every claim; then sign-in,
    /// consent and a real claimable month are required.
    static func claimGate(
        emergencyStopped: Bool, signedIn: Bool,
        consent: Bool, month: Month?) -> ClaimGate {
        if emergencyStopped {
            return .blockedEmergencyStop
        }
        if !signedIn { return .blockedSignIn }
        if !consent { return .blockedNoConsent }
        guard let month,
              month.contributionPoints > 0 else {
            return .blockedNoClaimableMonth
        }
        return .ready
    }

    static func claimGateNotice(
        _ gate: ClaimGate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。受け取りはできません。"
        case .blockedSignIn:
            return "受け取りはログイン後にできます。"
        case .blockedNoConsent:
            return "同意にチェックを入れてください。"
        case .blockedNoClaimableMonth:
            return "受け取れる貢献度がまだありません。"
        case .ready:
            return "受け取りを送信します（準備中）。"
        }
    }

    enum ClaimResult: Equatable {
        case granted
        case preparing
        case alreadyRecorded
        case signInRequired
        case failed

        var message: String {
            switch self {
            case .granted:
                return "受け取りが確定しました。"
            case .preparing:
                return "受け付けました。付与は準備中です"
                    + "（granted: false）。"
                    + "まだ残高には入っていません。"
            case .alreadyRecorded:
                return "この月分はすでに記録済みです。"
                    + "1か月に1回までです。"
            case .signInRequired:
                return "ログインの有効期限が切れた"
                    + "ようです。もう一度ログインして"
                    + "ください。"
            case .failed:
                return "受け取りを送信できませんでした。"
                    + "通信を確認してもう一度どうぞ。"
            }
        }
    }

    /// granted: true only from a real reply saying so;
    /// granted: false stays honestly 準備中.
    static func classifyClaim(
        httpStatus: Int, granted: Bool?) -> ClaimResult {
        if httpStatus == 401 || httpStatus == 403 {
            return .signInRequired
        }
        if httpStatus == 409 { return .alreadyRecorded }
        guard (200...299).contains(httpStatus) else {
            return .failed
        }
        return granted == true ? .granted : .preparing
    }

    // MARK: - 今日の質問

    static let questionTitle = "今日の質問"

    /// Everyday questions; one per UTC day, chosen
    /// deterministically so everyone sees the same
    /// question on the same day.
    static let questions: [String] = [
        "今日いちばんおいしかったものは？",
        "最近覚えた言葉や知ったことは？",
        "あなたの町の好きな場所はどこ？",
        "朝起きて最初にすることは？",
        "子どもの頃よく遊んだ遊びは？",
        "今日の天気はどうだった？体感で教えて",
        "最近見て面白かったものは？",
        "得意な料理や家事のコツは？",
        "仕事や勉強で工夫していることは？",
        "季節の行事で好きなものは？",
        "よく使うアプリと、その理由は？",
        "健康のために続けていることは？",
        "旅行でまた行きたい場所は？",
        "AUREAに覚えてほしいあなたのことは？",
    ]

    static func questionIndex(dayNumber: Int) -> Int {
        let count = questions.count
        return ((dayNumber % count) + count) % count
    }

    /// Whole UTC days since the epoch.
    static func dayNumber(for date: Date) -> Int {
        Int(floor(date.timeIntervalSince1970 / 86_400))
    }

    static func question(for date: Date) -> String {
        questions[questionIndex(
            dayNumber: dayNumber(for: date))]
    }

    /// "yyyy-MM-dd" in UTC; the on-device answer key.
    static func dayKey(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone =
            TimeZone(secondsFromGMT: 0) ?? .current
        let parts = calendar.dateComponents(
            [.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d",
            parts.year ?? 0, parts.month ?? 0,
            parts.day ?? 0)
    }

    static func answerDefaultsKey(for date: Date)
        -> String {
        "aurea.talkCashback.answer." + dayKey(for: date)
    }

    /// Trimmed answer, capped; nil when empty. Stored
    /// on this device only, never sent.
    static func normalizeAnswer(_ raw: String)
        -> String? {
        let trimmed = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(1_000))
    }

    static func emergencyLine(
        emergencyStopped: Bool) -> String {
        emergencyStopped
            ? "緊急停止中です。受け取りの送信は"
                + "全て止まっています。"
            : "緊急停止はかかっていません。"
                + "緊急停止中は受け取りを送信できません。"
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Learning cashback", "In preparation", "This month's contribution", "Receive", "Today's question", "Everyone's answers", "Monthly summary", "Credits", "Points", "Emergency stop"],
        "ja": ["学習キャッシュバック", "準備中", "今月の貢献度", "受け取る", "今日の質問", "みんなの答え", "月間集計", "クレジット", "ポイント", "緊急停止"],
        "zh-cn": ["学习返现", "准备中", "本月贡献度", "领取", "今日问题", "大家的回答", "月度汇总", "额度", "积分", "紧急停止"],
        "zh-tw": ["學習回饋", "準備中", "本月貢獻度", "領取", "今日問題", "大家的回答", "月度彙總", "額度", "點數", "緊急停止"],
        "ko": ["학습 캐시백", "준비 중", "이번 달 기여도", "받기", "오늘의 질문", "모두의 답변", "월간 집계", "크레딧", "포인트", "긴급 정지"],
        "es": ["Reembolso por aprendizaje", "En preparación", "Contribución de este mes", "Recibir", "Pregunta de hoy", "Respuestas de todos", "Resumen mensual", "Créditos", "Puntos", "Parada de emergencia"],
        "fr": ["Cashback d'apprentissage", "En préparation", "Contribution du mois", "Recevoir", "Question du jour", "Réponses de tous", "Résumé mensuel", "Crédits", "Points", "Arrêt d'urgence"],
        "de": ["Lern-Cashback", "In Vorbereitung", "Beitrag dieses Monats", "Erhalten", "Frage des Tages", "Antworten aller", "Monatsübersicht", "Credits", "Punkte", "Notstopp"],
        "pt": ["Cashback de aprendizado", "Em preparação", "Contribuição deste mês", "Receber", "Pergunta de hoje", "Respostas de todos", "Resumo mensal", "Créditos", "Pontos", "Parada de emergência"],
        "ru": ["Кешбэк за обучение", "Готовится", "Вклад за этот месяц", "Получить", "Вопрос дня", "Ответы всех", "Ежемесячная сводка", "Кредиты", "Баллы", "Аварийная остановка"],
        "ar": ["استرداد التعلم", "قيد التحضير", "مساهمة هذا الشهر", "استلام", "سؤال اليوم", "إجابات الجميع", "الملخص الشهري", "أرصدة", "نقاط", "إيقاف طارئ"],
        "hi": ["सीखने का कैशबैक", "तैयारी में", "इस महीने का योगदान", "प्राप्त करें", "आज का सवाल", "सभी के जवाब", "मासिक सारांश", "क्रेडिट", "पॉइंट", "आपातकालीन रोक"],
        "id": ["Cashback belajar", "Sedang disiapkan", "Kontribusi bulan ini", "Terima", "Pertanyaan hari ini", "Jawaban semua orang", "Ringkasan bulanan", "Kredit", "Poin", "Berhenti darurat"],
        "vi": ["Hoàn tiền học tập", "Đang chuẩn bị", "Đóng góp tháng này", "Nhận", "Câu hỏi hôm nay", "Câu trả lời của mọi người", "Tổng kết tháng", "Tín dụng", "Điểm", "Dừng khẩn cấp"],
        "th": ["เงินคืนจากการเรียนรู้", "กำลังเตรียม", "การมีส่วนร่วมเดือนนี้", "รับ", "คำถามวันนี้", "คำตอบของทุกคน", "สรุปรายเดือน", "เครดิต", "คะแนน", "หยุดฉุกเฉิน"],
        "tr": ["Öğrenme nakit iadesi", "Hazırlanıyor", "Bu ayın katkısı", "Al", "Günün sorusu", "Herkesin cevapları", "Aylık özet", "Kredi", "Puan", "Acil durdurma"],
    ]
}

/// Summary / claim against the live-but-preparing API,
/// with the same Keychain JWT route as the balance
/// (AureaAccountClient / AureaServerClient). The token
/// is attached as a header here and never logged or
/// shown. No /record call: recording contribution is
/// the server's side of learning, not this screen.
struct AureaTalkCashbackClient {
    var signedIn: Bool { AureaKeychain.signedIn }

    /// Public status probe (no sign-in needed):
    /// real server state for the sheet header.
    func serverStatus() async
        -> AureaTalkCashback.ServerStatus? {
        let reply = await request(
            AureaTalkCashback.statusURL, method: "GET",
            body: nil)
        return AureaTalkCashback.parseServerStatus(
            httpStatus: reply["http_status"] as? Int ?? 0,
            json: reply)
    }

    func summary() async
        -> AureaTalkCashback.SummaryState {
        guard signedIn else {
            return AureaTalkCashback.classifySummary(
                signedIn: false, httpStatus: 0,
                months: nil, granted: nil)
        }
        let reply = await request(
            AureaTalkCashback.summaryURL, method: "GET",
            body: nil)
        let rawMonths = reply["months"]
            as? [[String: Any]]
        return AureaTalkCashback.classifySummary(
            signedIn: true,
            httpStatus: reply["http_status"] as? Int ?? 0,
            months: rawMonths.map(
                AureaTalkCashback.parseMonths),
            granted: reply["granted"] as? Bool)
    }

    /// Caller checks the gate first (emergency stop,
    /// consent, claimable month); not signed in never
    /// sends. granted: false stays 準備中.
    func claim(
        month: String,
        choice: AureaTalkCashback.Choice,
        unlock: AureaTalkCashback.Unlock)
        async -> AureaTalkCashback.ClaimResult {
        guard signedIn else { return .signInRequired }
        let reply = await request(
            AureaTalkCashback.claimURL, method: "POST",
            body: [
                "consent": true,
                "month": month,
                "choice": choice.rawValue,
                "unlock_via": unlock.rawValue,
            ])
        return AureaTalkCashback.classifyClaim(
            httpStatus: reply["http_status"] as? Int ?? 0,
            granted: reply["granted"] as? Bool)
    }

    private func request(
        _ absolute: String, method: String,
        body: [String: Any]?) async -> [String: Any] {
        guard let url = URL(string: absolute) else {
            return ["ok": false, "error": "bad_request",
                    "http_status": 0]
        }
        var request = URLRequest(
            url: url, timeoutInterval: 30)
        request.httpMethod = method
        let jwt = AureaKeychain.jwt
        if !jwt.isEmpty {
            request.setValue(
                "Bearer \(jwt)",
                forHTTPHeaderField: "Authorization")
        }
        if let body {
            guard let data = try? JSONSerialization.data(
                withJSONObject: body) else {
                return ["ok": false,
                        "error": "bad_request",
                        "http_status": 0]
            }
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type")
            request.httpBody = data
        }
        do {
            let (responseData, response) =
                try await URLSession.shared.data(
                    for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(
                with: responseData)) as? [String: Any]
                ?? ["ok": false,
                    "error": "bad_response_\(code)"]
            if json["http_status"] == nil {
                json["http_status"] = code
            }
            return json
        } catch {
            return ["ok": false, "error": "network",
                    "http_status": 0]
        }
    }
}
