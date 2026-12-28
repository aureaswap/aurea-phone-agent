// Chat stamps (2026-12-26 user order, messenger-style
// reference): the composer stamp button opens a panel
// under the composer -- history tab + stamp-set tab on
// top, store entry (in preparation) at the right,
// 4-column grid of big official-character stamps with a
// short word. Tapping a stamp sends the word through the
// existing chat send path (AureaChatHomeView.sendGoal),
// so AUREA answers as usual and the emergency-stop
// behaviour is exactly the typed-text behaviour
// (conversation continues, device operations stay
// blocked); the history entry carries the stamp index so
// the bubble renders as a big stamp with the existing
// time / read / emoji-reaction layers. Words + labels in
// 16 languages, same table as the Web chat-stamps.js.
// Characters are the existing official cast material
// (images/chars/char-*.webp), copied into
// Assets.xcassets as Stamp<Char> (JPEG for actool),
// never redrawn.
import Foundation

enum AureaChatStamps {
    static let count = 16
    /// Official character per stamp, same order as Web.
    static let chars = ["dragon", "owl", "chick", "goma",
        "cat", "fox", "chick", "robot", "goma", "eagle",
        "owl", "cat", "dragon", "golem", "fox", "chick"]
    static let languages = ["ja", "en", "zh-cn", "zh-tw",
        "ko", "es", "fr", "de", "pt", "ru", "ar", "hi",
        "id", "vi", "th", "tr"]
    // 16 stamp words, then UI: stamps / history / store /
    // preparing / noHistory. Same order as Web L table.
    static let table: [String: [String]] = [
        "ja": ["おはよう", "おやすみ", "おつかれさま", "ありがとう", "ごめんね", "よろしくね", "はーい", "了解！", "うんうん", "いいね！", "なるほど", "ほんと？", "がんばって", "すごい！", "わかった", "またね", "スタンプ", "履歴", "ストア", "準備中", "まだ履歴がありません"],
        "en": ["Good morning", "Good night", "Good work", "Thank you", "Sorry", "Nice to meet you", "Yes!", "Roger!", "Uh-huh", "Nice!", "I see", "Really?", "Good luck", "Amazing!", "Got it", "See you", "Stamps", "History", "Store", "In preparation", "No stamps yet"],
        "zh-cn": ["早上好", "晚安", "辛苦了", "谢谢", "对不起", "请多关照", "好哒", "收到！", "嗯嗯", "真棒！", "原来如此", "真的吗？", "加油", "太厉害了！", "明白了", "回头见", "贴纸", "历史", "商店", "准备中", "暂无历史"],
        "zh-tw": ["早安", "晚安", "辛苦了", "謝謝", "對不起", "請多指教", "好喔", "收到！", "嗯嗯", "真棒！", "原來如此", "真的嗎？", "加油", "太厲害了！", "明白了", "回頭見", "貼圖", "歷史", "商店", "準備中", "暫無歷史"],
        "ko": ["좋은 아침", "잘 자요", "수고했어요", "고마워요", "미안해요", "잘 부탁해요", "네!", "알겠어요!", "응응", "좋아요!", "그렇구나", "정말요?", "힘내요", "대단해요!", "알았어요", "또 봐요", "스티커", "기록", "스토어", "준비 중", "아직 기록이 없어요"],
        "es": ["Buenos días", "Buenas noches", "Buen trabajo", "Gracias", "Perdón", "Encantado", "¡Sí!", "¡Entendido!", "Ajá", "¡Bien!", "Ya veo", "¿En serio?", "¡Ánimo!", "¡Increíble!", "Entendido", "Nos vemos", "Pegatinas", "Historial", "Tienda", "En preparación", "Sin historial aún"],
        "fr": ["Bonjour", "Bonne nuit", "Bon travail", "Merci", "Pardon", "Enchanté", "Oui !", "Compris !", "Mmh mmh", "Super !", "Je vois", "Vraiment ?", "Bon courage", "Incroyable !", "D'accord", "À plus", "Stickers", "Historique", "Boutique", "En préparation", "Aucun historique"],
        "de": ["Guten Morgen", "Gute Nacht", "Gute Arbeit", "Danke", "Entschuldigung", "Freut mich", "Ja!", "Verstanden!", "Mhm", "Toll!", "Verstehe", "Wirklich?", "Viel Glück", "Wahnsinn!", "Alles klar", "Bis bald", "Sticker", "Verlauf", "Shop", "In Vorbereitung", "Noch kein Verlauf"],
        "pt": ["Bom dia", "Boa noite", "Bom trabalho", "Obrigado", "Desculpa", "Prazer", "Sim!", "Entendido!", "Aham", "Legal!", "Entendi", "Sério?", "Boa sorte", "Incrível!", "Beleza", "Até logo", "Figurinhas", "Histórico", "Loja", "Em preparação", "Sem histórico ainda"],
        "ru": ["Доброе утро", "Спокойной ночи", "Хорошая работа", "Спасибо", "Извини", "Приятно познакомиться", "Да!", "Понял!", "Угу", "Класс!", "Понятно", "Правда?", "Удачи", "Потрясающе!", "Понял", "До встречи", "Стикеры", "История", "Магазин", "Готовится", "Истории пока нет"],
        "ar": ["صباح الخير", "تصبح على خير", "عمل رائع", "شكرًا", "آسف", "سعيد بلقائك", "نعم!", "حاضر!", "أها", "رائع!", "فهمت", "حقًا؟", "بالتوفيق", "مذهل!", "تمام", "أراك لاحقًا", "ملصقات", "السجل", "المتجر", "قيد التحضير", "لا سجل بعد"],
        "hi": ["सुप्रभात", "शुभ रात्रि", "बढ़िया काम", "धन्यवाद", "माफ़ करना", "मिलकर खुशी हुई", "हाँ!", "समझ गया!", "हम्म", "बढ़िया!", "समझा", "सच में?", "शुभकामनाएँ", "कमाल है!", "ठीक है", "फिर मिलेंगे", "स्टिकर", "इतिहास", "स्टोर", "तैयारी में", "अभी कोई इतिहास नहीं"],
        "id": ["Selamat pagi", "Selamat malam", "Kerja bagus", "Terima kasih", "Maaf", "Senang bertemu", "Ya!", "Siap!", "Hmm hmm", "Bagus!", "Oh begitu", "Benarkah?", "Semangat", "Luar biasa!", "Paham", "Sampai jumpa", "Stiker", "Riwayat", "Toko", "Dalam persiapan", "Belum ada riwayat"],
        "vi": ["Chào buổi sáng", "Chúc ngủ ngon", "Làm tốt lắm", "Cảm ơn", "Xin lỗi", "Rất vui được gặp", "Vâng!", "Rõ rồi!", "Ừ ừ", "Tuyệt!", "Hiểu rồi", "Thật sao?", "Cố lên", "Tuyệt vời!", "Đã hiểu", "Hẹn gặp lại", "Nhãn dán", "Lịch sử", "Cửa hàng", "Đang chuẩn bị", "Chưa có lịch sử"],
        "th": ["สวัสดีตอนเช้า", "ฝันดี", "ทำงานเก่งมาก", "ขอบคุณ", "ขอโทษ", "ยินดีที่ได้รู้จัก", "ได้เลย!", "รับทราบ!", "อืมๆ", "ดีเลย!", "เข้าใจแล้ว", "จริงเหรอ?", "สู้ๆ", "สุดยอด!", "เข้าใจ", "แล้วเจอกัน", "สติกเกอร์", "ประวัติ", "ร้านค้า", "กำลังเตรียม", "ยังไม่มีประวัติ"],
        "tr": ["Günaydın", "İyi geceler", "İyi iş", "Teşekkürler", "Özür dilerim", "Tanıştığımıza sevindim", "Evet!", "Anlaşıldı!", "Hı hı", "Güzel!", "Anlıyorum", "Gerçekten mi?", "Bol şans", "Harika!", "Tamamdır", "Görüşürüz", "Çıkartmalar", "Geçmiş", "Mağaza", "Hazırlanıyor", "Henüz geçmiş yok"],
    ]

    static func isValid(_ index: Int?) -> Bool {
        guard let index else { return false }
        return index >= 0 && index < count
    }
    static func charName(_ index: Int) -> String {
        isValid(index) ? chars[index] : chars[0]
    }
    /// Asset-catalog image name for a stamp.
    static func imageName(_ index: Int) -> String {
        String(format: "Stamp%02d", isValid(index) ? index : 0)
    }
    static func words(lang: String?) -> [String] {
        table[AureaAgentNext.normalizeLang(lang)]
            ?? table["ja"] ?? []
    }
    static func word(_ index: Int, lang: String?) -> String {
        let row = words(lang: lang)
        guard isValid(index), index < row.count else {
            return ""
        }
        return row[index]
    }
    // UI labels (indices 16...20 of each row).
    static func stampsLabel(lang: String?) -> String {
        words(lang: lang)[16]
    }
    static func historyLabel(lang: String?) -> String {
        words(lang: lang)[17]
    }
    static func storeLabel(lang: String?) -> String {
        words(lang: lang)[18]
    }
    static func preparingLabel(lang: String?) -> String {
        words(lang: lang)[19]
    }
    static func noHistoryLabel(lang: String?) -> String {
        words(lang: lang)[20]
    }
    /// Current in-app chat language (16-language setting).
    static func currentLang() -> String {
        AureaAgentNext.normalizeLang(
            UserDefaults.standard.string(
                forKey: AureaAgentNext.languageDefaultsKey))
    }

    // MARK: Recent stamps (history tab, on-device only)

    static let recentDefaultsKey = "aurea.chat.stamps.recent"
    static func decodeRecent(_ raw: String?) -> [Int] {
        guard let raw else { return [] }
        var seen = Set<Int>()
        return raw.split(separator: ",").compactMap {
            Int($0.trimmingCharacters(in: .whitespaces))
        }.filter {
            isValid($0) && seen.insert($0).inserted
        }.prefix(count).map { $0 }
    }
    static func encodeRecent(_ recent: [Int]) -> String {
        decodeRecent(recent.map(String.init)
            .joined(separator: ","))
            .map(String.init).joined(separator: ",")
    }
    /// Most-recent-first, no duplicates, capped at 16.
    static func pushRecent(_ recent: [Int],
                           _ index: Int) -> [Int] {
        guard isValid(index) else {
            return decodeRecent(encodeRecent(recent))
        }
        return Array(([index] + recent.filter {
            $0 != index
        }).prefix(count))
    }
    static func loadRecent() -> [Int] {
        decodeRecent(UserDefaults.standard.string(
            forKey: recentDefaultsKey))
    }
    static func saveRecent(_ recent: [Int]) {
        UserDefaults.standard.set(
            encodeRecent(recent), forKey: recentDefaultsKey)
    }
}
