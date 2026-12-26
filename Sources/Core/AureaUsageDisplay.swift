// 利用枠・学習・収益の大きな数字表示 (2026-12-26
// user order): profile big-number cards for the free
// plan, additional credits, learned knowledge /
// tokens, agent-copy revenue and the talk-cashback
// balance. Numbers are real data only: plan / credits
// reuse AureaPlanCard.State (real RPC replies),
// learning counts come from the public
// ai-learning-history.json, copy revenue is a real
// 0 credits / 0 people while 準備中, and the talk
// balance shows only for a real signed-in summary.
// Anything that cannot be read shows "—"; a real 0
// shows as 0. No yen, no earnings promise, no cost
// multiple, no model name.
import Foundation

enum AureaUsageDisplay {
    static let title = "利用枠・学習・収益"
    static let preparing = "準備中"
    static let placeholder = "—"
    static let learningHistoryURL =
        "https://aureaswap.com/ai-learning-history.json"

    // MARK: - Formatting (real values only)

    /// 706415 -> "706,415"; nil / negative -> "—".
    /// A real 0 stays "0".
    static func formatCount(_ value: Int64?) -> String {
        guard let value, value >= 0 else {
            return placeholder
        }
        let digits = String(value)
        var grouped = ""
        for (index, character) in digits.enumerated() {
            if index > 0,
               (digits.count - index) % 3 == 0 {
                grouped += ","
            }
            grouped.append(character)
        }
        return grouped
    }

    /// Large-count shorthand for the big number:
    /// 150,018,067 -> "約1.5億", 706,415 -> "約70.6万".
    /// Below 10,000 the exact grouped count is used.
    static func compactCount(_ value: Int64?) -> String {
        guard let value, value >= 0 else {
            return placeholder
        }
        if value >= 100_000_000 {
            return "約" + oneDecimal(
                Double(value) / 100_000_000) + "億"
        }
        if value >= 10_000 {
            return "約" + oneDecimal(
                Double(value) / 10_000) + "万"
        }
        return formatCount(value)
    }

    private static func oneDecimal(_ value: Double)
        -> String {
        var text = String(
            format: "%.1f",
            locale: Locale(identifier: "en_US_POSIX"),
            value)
        if text.hasSuffix(".0") { text.removeLast(2) }
        return text
    }

    /// Credits amount text; nil / invalid -> "—",
    /// a real 0 stays "0".
    static func formatCredits(_ value: Double?)
        -> String {
        guard let value, value.isFinite, value >= 0
        else { return placeholder }
        return AureaCreditsPlan.format(value)
    }

    // MARK: - Plan (reuses AureaPlanCard.State)

    struct PlanDisplay: Equatable {
        /// "42%" or "—" before a real reply.
        let weeklyPctText: String
        /// 0...1 bar fill, only with a real percent.
        let weeklyFraction: Double?
        /// Remaining percent text ("残り58%") or nil.
        let weeklyRemainingText: String?
        let resetLine: String
        /// Additional-credit balance text or "—".
        let balanceText: String
        let balanceSub: String
    }

    static func planDisplay(
        _ state: AureaPlanCard.State?,
        now: Date = Date()) -> PlanDisplay {
        guard let state else {
            return PlanDisplay(
                weeklyPctText: placeholder,
                weeklyFraction: nil,
                weeklyRemainingText: nil,
                resetLine: resetLine(label: nil, now: now),
                balanceText: placeholder,
                balanceSub: "残りを確認しています…"
                    + "・有効期限なし")
        }
        let pct = state.weeklyUsedPct.flatMap {
            (0...100).contains($0) ? $0 : nil
        }
        let balanceSub: String
        if state.balance != nil {
            balanceSub = "有効期限なし"
        } else if !state.signedIn {
            balanceSub = "サインインすると残りが"
                + "見えます・有効期限なし"
        } else if state.registered == false {
            balanceSub = "アカウントの紐づけ後に表示"
                + "・有効期限なし"
        } else {
            balanceSub = "残りは接続後に表示"
                + "・有効期限なし"
        }
        return PlanDisplay(
            weeklyPctText: pct.map { "\($0)%" }
                ?? placeholder,
            weeklyFraction: pct.map {
                Double($0) / 100.0
            },
            weeklyRemainingText: pct.map {
                "残り\(100 - $0)%"
            },
            resetLine: resetLine(
                label: state.weeklyResetLabel, now: now),
            balanceText: formatCredits(state.balance),
            balanceSub: balanceSub)
    }

    /// Server reset label wins; otherwise the known
    /// schedule (毎週月曜00:00 UTC) gives the date.
    static func resetLine(label: String?, now: Date)
        -> String {
        if let label, !label.isEmpty {
            return "1週間の上限は\(label)に"
                + "リセットされます"
        }
        return "1週間の上限は"
            + resetDateLabel(from: now)
            + "（月曜00:00 UTC）にリセットされます"
    }

    /// Next Monday 00:00 UTC strictly after `date`.
    static func nextWeeklyReset(from date: Date)
        -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone =
            TimeZone(secondsFromGMT: 0) ?? .current
        let startOfDay = calendar.startOfDay(for: date)
        // Gregorian weekday: 1 = Sunday, 2 = Monday.
        let weekday = calendar.component(
            .weekday, from: date)
        let daysUntilMonday = (2 - weekday + 7) % 7
        var candidate = calendar.date(
            byAdding: .day, value: daysUntilMonday,
            to: startOfDay) ?? startOfDay
        if candidate <= date {
            candidate = calendar.date(
                byAdding: .day, value: 7,
                to: candidate) ?? candidate
        }
        return candidate
    }

    /// "12月28日" for the next weekly reset (UTC).
    static func resetDateLabel(from date: Date)
        -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone =
            TimeZone(secondsFromGMT: 0) ?? .current
        let parts = calendar.dateComponents(
            [.month, .day],
            from: nextWeeklyReset(from: date))
        return "\(parts.month ?? 0)月\(parts.day ?? 0)日"
    }

    // MARK: - Learned knowledge / tokens (public JSON)

    struct Learning: Equatable {
        /// kb_live of the newest point.
        let knowledgeCount: Int64?
        /// tokens of the newest point (目安).
        let tokenCount: Int64?
        /// "yyyy-MM-dd" of the newest point.
        let date: String?

        var knowledgeText: String {
            formatCount(knowledgeCount)
        }
        var tokenText: String {
            compactCount(tokenCount)
        }
        var tokenExactText: String {
            formatCount(tokenCount)
        }
        var asOfLine: String {
            date.map { "\($0)時点" }
                ?? "接続後に表示"
        }
    }

    /// Parse ai-learning-history.json: points[] with
    /// date_utc / kb_live / tokens. The newest point
    /// wins; missing or invalid fields stay nil and
    /// display as "—". Nothing is invented.
    static func parseLearningHistory(_ data: Data)
        -> Learning? {
        guard let object = try? JSONSerialization
                .jsonObject(with: data),
              let root = object as? [String: Any]
        else { return nil }
        return parseLearningHistory(root)
    }

    static func parseLearningHistory(
        _ root: [String: Any]) -> Learning? {
        guard let points = root["points"]
                as? [[String: Any]],
              !points.isEmpty else { return nil }
        var newest: [String: Any]? = nil
        var newestDate = ""
        for point in points {
            guard let date = (point["date_utc"]
                        as? String)
                    ?? (point["date"] as? String),
                  isValidDateKey(date),
                  date > newestDate else { continue }
            newest = point
            newestDate = date
        }
        guard let newest else { return nil }
        return Learning(
            knowledgeCount: count(newest["kb_live"]),
            tokenCount: count(newest["tokens"]),
            date: newestDate)
    }

    private static func count(_ raw: Any?) -> Int64? {
        guard let number = raw as? NSNumber else {
            return nil
        }
        let value = number.doubleValue
        guard value.isFinite, value >= 0,
              value < 9_007_199_254_740_992 else {
            return nil
        }
        return Int64(value.rounded())
    }

    static func isValidDateKey(_ raw: String) -> Bool {
        let parts = raw.split(separator: "-")
        guard parts.count == 3, parts[0].count == 4,
              parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              (2000...2100).contains(year),
              (1...12).contains(month),
              (1...31).contains(day) else { return false }
        return true
    }

    // MARK: - Agent-copy revenue (real 0, 準備中)

    /// No real copy revenue or copier exists yet.
    static let copyRevenueCredits: Double = 0
    static let copyPeopleCount: Int64 = 0
    static let copyPreparing = true
    static let copyNote =
        "エージェントをコピーしてもらうと、"
        + "収益の分配がここに表示されます（準備中）。"
        + "まだ収益もコピーもありません。"

    static var copyRevenueText: String {
        formatCredits(copyRevenueCredits)
    }
    static var copyPeopleText: String {
        formatCount(copyPeopleCount)
    }

    // MARK: - 話して貯まる balance

    enum TalkDisplay: Equatable {
        case loading
        case signInRequired
        case unavailable
        /// Real signed-in summary; 0 shows as 0.
        case amount(contributionText: String,
                    conversionLine: String)

        var valueText: String {
            switch self {
            case .loading: return "…"
            case .signInRequired, .unavailable:
                return placeholder
            case .amount(let text, _): return text
            }
        }
        var subLine: String {
            switch self {
            case .loading:
                return AureaTalkCashback.loadingLine
            case .signInRequired:
                return AureaTalkCashback.signInLine
            case .unavailable:
                return AureaTalkCashback.unavailableLine
            case .amount(_, let line): return line
            }
        }
    }

    static func talkDisplay(
        _ summary: AureaTalkCashback.SummaryState?)
        -> TalkDisplay {
        switch summary {
        case nil:
            return .loading
        case .signInRequired:
            return .signInRequired
        case .unavailable:
            return .unavailable
        case .loaded(let months, _):
            return .amount(
                contributionText:
                    AureaTalkCashback.formatAmount(
                        AureaTalkCashback
                            .totalContribution(months)),
                conversionLine:
                    AureaTalkCashback
                        .totalConversionLine(months))
        }
    }

    // MARK: - 16言語ラベル

    /// Order: title / free plan / used / reset /
    /// additional credits / remaining / learned
    /// knowledge / learned tokens / copy revenue /
    /// people who copied / talk balance / preparing.
    /// The screen itself stays Japanese like the
    /// existing profile screens.
    static let labelKeys = [
        "en", "ja", "ko", "zh-cn", "zh-tw", "es",
        "pt", "fr", "de", "ru", "ar", "hi", "id",
        "th", "vi", "tr",
    ]
    static let labels: [String: [String]] = [
        "en": ["Usage, learning & revenue", "Free plan", "used", "Weekly limit resets", "Additional credits", "remaining", "Knowledge learned", "Tokens learned", "Copy revenue", "People who copied", "Talk & save balance", "In preparation"],
        "ja": ["利用枠・学習・収益", "無料プラン", "使用済み", "1週間の上限はリセットされます", "追加のクレジット", "残り", "学習した知識", "学習したトークン", "コピー収益", "コピーした人数", "話して貯まる残高", "準備中"],
        "ko": ["이용 한도·학습·수익", "무료 플랜", "사용됨", "주간 한도 초기화", "추가 크레딧", "남음", "학습한 지식", "학습한 토큰", "복사 수익", "복사한 사람 수", "대화로 쌓이는 잔액", "준비 중"],
        "zh-cn": ["额度·学习·收益", "免费计划", "已使用", "每周上限重置", "额外额度", "剩余", "已学习的知识", "已学习的令牌", "复制收益", "复制人数", "聊天积累余额", "准备中"],
        "zh-tw": ["額度·學習·收益", "免費方案", "已使用", "每週上限重置", "額外額度", "剩餘", "已學習的知識", "已學習的權杖", "複製收益", "複製人數", "聊天累積餘額", "準備中"],
        "es": ["Uso, aprendizaje e ingresos", "Plan gratuito", "usado", "El límite semanal se restablece", "Créditos adicionales", "restantes", "Conocimiento aprendido", "Tokens aprendidos", "Ingresos por copias", "Personas que copiaron", "Saldo por hablar", "En preparación"],
        "pt": ["Uso, aprendizado e receita", "Plano gratuito", "usado", "O limite semanal reinicia", "Créditos adicionais", "restantes", "Conhecimento aprendido", "Tokens aprendidos", "Receita de cópias", "Pessoas que copiaram", "Saldo ao conversar", "Em preparação"],
        "fr": ["Usage, apprentissage et revenus", "Forfait gratuit", "utilisé", "La limite hebdomadaire se réinitialise", "Crédits supplémentaires", "restants", "Connaissances apprises", "Tokens appris", "Revenus de copies", "Personnes ayant copié", "Solde en discutant", "En préparation"],
        "de": ["Nutzung, Lernen & Einnahmen", "Kostenloser Plan", "verbraucht", "Wochenlimit wird zurückgesetzt", "Zusätzliche Credits", "übrig", "Gelerntes Wissen", "Gelernte Tokens", "Kopie-Einnahmen", "Personen, die kopiert haben", "Guthaben durch Sprechen", "In Vorbereitung"],
        "ru": ["Использование, обучение и доход", "Бесплатный план", "использовано", "Недельный лимит сбрасывается", "Дополнительные кредиты", "осталось", "Изученные знания", "Изученные токены", "Доход от копий", "Сколько людей скопировали", "Баланс за разговоры", "Готовится"],
        "ar": ["الاستخدام والتعلم والإيرادات", "الخطة المجانية", "مستخدم", "تُعاد إعادة تعيين الحد الأسبوعي", "أرصدة إضافية", "متبقي", "المعرفة المتعلمة", "الرموز المتعلمة", "إيرادات النسخ", "عدد من نسخوا", "رصيد التحدث والادخار", "قيد التحضير"],
        "hi": ["उपयोग, सीखना और आय", "मुफ़्त प्लान", "उपयोग हुआ", "साप्ताहिक सीमा रीसेट होती है", "अतिरिक्त क्रेडिट", "शेष", "सीखा गया ज्ञान", "सीखे गए टोकन", "कॉपी आय", "कॉपी करने वाले लोग", "बात करके जमा शेष", "तैयारी में"],
        "id": ["Penggunaan, pembelajaran & pendapatan", "Paket gratis", "terpakai", "Batas mingguan diatur ulang", "Kredit tambahan", "tersisa", "Pengetahuan yang dipelajari", "Token yang dipelajari", "Pendapatan salinan", "Orang yang menyalin", "Saldo bicara & simpan", "Sedang disiapkan"],
        "th": ["การใช้งาน การเรียนรู้ และรายได้", "แผนฟรี", "ใช้แล้ว", "ขีดจำกัดรายสัปดาห์รีเซ็ต", "เครดิตเพิ่มเติม", "เหลือ", "ความรู้ที่เรียนรู้", "โทเค็นที่เรียนรู้", "รายได้จากการคัดลอก", "จำนวนคนที่คัดลอก", "ยอดคงเหลือจากการพูด", "กำลังเตรียม"],
        "vi": ["Sử dụng, học tập & doanh thu", "Gói miễn phí", "đã dùng", "Giới hạn tuần được đặt lại", "Tín dụng bổ sung", "còn lại", "Kiến thức đã học", "Token đã học", "Doanh thu sao chép", "Số người đã sao chép", "Số dư trò chuyện", "Đang chuẩn bị"],
        "tr": ["Kullanım, öğrenme ve gelir", "Ücretsiz plan", "kullanıldı", "Haftalık sınır sıfırlanır", "Ek krediler", "kalan", "Öğrenilen bilgi", "Öğrenilen token", "Kopya geliri", "Kopyalayan kişi sayısı", "Konuşarak biriken bakiye", "Hazırlanıyor"],
    ]

    static func label(_ language: String, _ index: Int)
        -> String {
        guard let row = labels[language],
              row.indices.contains(index) else {
            return labels["en"]?[index] ?? ""
        }
        return row[index]
    }
}
