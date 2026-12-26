import Foundation

/// Poikatsu-style learning (2026-12-26, 準備中): daily tasks turn
/// talking with AUREA into learning. Points/EXP and monthly cashback
/// use existing server amounts only; no new award amount is defined
/// here. External point sites are never auto-operated.
enum AureaPoikatsuLearning {
    struct Task { let id: String; let kind: String; let needsAnswer: Bool }
    static let tasks: [Task] = [
        Task(id: "checkin", kind: "daily", needsAnswer: false),
        Task(id: "today_question", kind: "daily", needsAnswer: true),
        Task(id: "teach_correction", kind: "daily", needsAnswer: true),
        Task(id: "talk_session", kind: "daily", needsAnswer: false),
        Task(id: "weekly_review", kind: "weekly", needsAnswer: true),
    ]
    struct State {
        var joined = false
        var done: Set<String> = []          // "YYYY-MM-DD:taskId"
        var answers: [String: String] = [:]
        var streak = 0
        var lastDay: String? = nil
        var flags: [String] = []
    }
    static func normalize(_ t: String) -> String {
        t.lowercased().split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }
    static func quality(_ answer: String, seen: [String]) -> (Bool, String) {
        let a = normalize(answer)
        if a.count < 8 { return (false, "too_short") }
        if seen.map(normalize).contains(a) { return (false, "duplicate") }
        var run = 1; var prev: Character? = nil
        for c in a { run = (c == prev) ? run + 1 : 1; prev = c
            if run >= 8 { return (false, "spam_pattern") } }
        return (true, "ok")
    }
    /// day = "YYYY-MM-DD". Award is always the existing server amount.
    static func complete(_ s: inout State, taskId: String, day: String,
                         answer: String = "",
                         emergencyStopped: Bool = false) -> (Bool, String) {
        if emergencyStopped { return (false, "emergency_stopped") }
        if !s.joined { return (false, "not_joined") }
        guard let t = tasks.first(where: { $0.id == taskId }) else {
            return (false, "unknown_task") }
        let key = day + ":" + taskId
        if s.done.contains(key) { return (false, "already_done") }
        if t.needsAnswer {
            let q = quality(answer, seen: Array(s.answers.values))
            if !q.0 { s.flags.append(key + ":" + q.1); return q }
            s.answers[key] = answer
        }
        s.done.insert(key)
        if s.lastDay != day {
            s.streak = (s.lastDay.map { isNextDay($0, day) } ?? false)
                ? s.streak + 1 : 1
            s.lastDay = day
        }
        return (true, "server_defined_existing")
    }
    static func isNextDay(_ a: String, _ b: String) -> Bool {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone(secondsFromGMT: 0)
        guard let da = f.date(from: a), let db = f.date(from: b) else {
            return false }
        return db.timeIntervalSince(da) == 86400
    }
    static func monthlyCompletions(_ s: State, month: String) -> Int {
        s.done.filter { $0.hasPrefix(month) }.count
    }
    static let labels: [String: String] = [
        "en": "Talk every day, points and EXP add up (in preparation)",
        "ja": "毎日話してポイントとEXPが貯まる（準備中）",
        "ko": "매일 이야기하면 포인트와 EXP (준비 중)",
        "zh-cn": "每天聊天，积分与EXP累积（准备中）",
        "zh-tw": "每天聊天，點數與EXP累積（準備中）",
        "es": "Habla cada día, puntos y EXP (en preparación)",
        "pt": "Fale todo dia, pontos e EXP (em preparação)",
        "fr": "Parlez chaque jour, points et EXP (en préparation)",
        "de": "Täglich sprechen, Punkte und EXP (in Vorbereitung)",
        "ru": "Говорите каждый день, очки и EXP (в подготовке)",
        "ar": "تحدث كل يوم، نقاط وEXP (قيد التحضير)",
        "hi": "रोज़ बात करें, पॉइंट और EXP (तैयारी में)",
        "id": "Bicara setiap hari, poin dan EXP (dalam persiapan)",
        "th": "คุยทุกวัน แต้มและ EXP (กำลังเตรียมการ)",
        "vi": "Nói mỗi ngày, điểm và EXP (đang chuẩn bị)",
        "tr": "Her gün konuş, puan ve EXP (hazırlanıyor)",
    ]
}
