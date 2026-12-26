// Chat work bar (2026-12-26): task chips above the
// composer (research / create / fix / summarize /
// translate / plan). Composition reference only; tapping
// a chip only fills a prompt starter, sending stays the
// user's tap through the existing send path, so attach /
// stamp / voice / quote / reactions are unchanged.
// Same 16-language table as Web chat-workbar.js.
import Foundation

enum AureaChatWorkbar {
    static let taskCount = 6
    static let languages = ["ja", "en", "zh-cn", "zh-tw", "ko", "es", "fr", "de", "pt", "ru", "ar", "hi", "id", "vi", "th", "tr"]
    // 6 labels, chars, attached, quoted, clear, expand,
    // shrink, hint, then 6 prompt starters.
    static let table: [String: [String]] = [
        "ja": ["調べる", "作る", "直す", "要約", "翻訳", "計画", "文字", "添付", "引用中", "消す", "広げる", "戻す", "下書きはこの端末に自動保存", "次を調べて、出典付きで具体的に答えて：", "次を作って。完成形で出して：", "次を直して。直した全文と変更点を出して：", "次を要約して。大事な数字と期限は残して：", "次を翻訳して。自然な言い回しで：", "次の計画を立てて。順番と所要時間も付けて："],
        "en": ["Research", "Create", "Fix", "Summarize", "Translate", "Plan", "chars", "attached", "Quoting", "Clear", "Expand", "Shrink", "Draft auto-saves on this device", "Research this and answer concretely with sources: ", "Create this and deliver the finished version: ", "Fix this. Show the full corrected text and what changed: ", "Summarize this, keeping key numbers and deadlines: ", "Translate this in natural wording: ", "Make a plan for this, with order and time needed: "],
        "zh-cn": ["查一下", "制作", "修改", "总结", "翻译", "计划", "字", "附件", "引用中", "清除", "展开", "收起", "草稿自动保存在本机", "查一下这个，带出处具体回答：", "做这个，直接给完成版：", "改这个，给出全文和修改点：", "总结这个，保留重要数字和期限：", "翻译这个，用自然说法：", "为这个做计划，带顺序和所需时间："],
        "zh-tw": ["查一下", "製作", "修改", "總結", "翻譯", "計畫", "字", "附件", "引用中", "清除", "展開", "收起", "草稿自動保存在本機", "查一下這個，附出處具體回答：", "做這個，直接給完成版：", "改這個，給出全文和修改點：", "總結這個，保留重要數字和期限：", "翻譯這個，用自然說法：", "為這個做計畫，附順序和所需時間："],
        "ko": ["조사", "만들기", "고치기", "요약", "번역", "계획", "자", "첨부", "인용 중", "지우기", "넓히기", "줄이기", "초안은 이 기기에 자동 저장", "이것을 조사해서 출처와 함께 구체적으로 답해줘: ", "이것을 만들어서 완성본으로 줘: ", "이것을 고쳐줘. 전체와 변경점을 보여줘: ", "이것을 요약해줘. 중요한 숫자와 기한은 남겨줘: ", "이것을 자연스럽게 번역해줘: ", "이것의 계획을 세워줘. 순서와 시간도 함께: "],
        "es": ["Investigar", "Crear", "Corregir", "Resumir", "Traducir", "Planear", "caracteres", "adjuntos", "Citando", "Borrar", "Ampliar", "Reducir", "El borrador se guarda en este dispositivo", "Investiga esto y responde con fuentes: ", "Crea esto y entrega la versión final: ", "Corrige esto. Muestra el texto completo y los cambios: ", "Resume esto, conservando cifras y plazos clave: ", "Traduce esto con naturalidad: ", "Haz un plan para esto, con orden y tiempo: "],
        "fr": ["Rechercher", "Créer", "Corriger", "Résumer", "Traduire", "Planifier", "caractères", "pièces jointes", "Citation", "Effacer", "Agrandir", "Réduire", "Brouillon enregistré sur cet appareil", "Recherche ceci et réponds avec des sources : ", "Crée ceci et donne la version finale : ", "Corrige ceci. Montre le texte complet et les changements : ", "Résume ceci en gardant chiffres et délais clés : ", "Traduis ceci naturellement : ", "Fais un plan pour ceci, avec ordre et durée : "],
        "de": ["Recherchieren", "Erstellen", "Korrigieren", "Zusammenfassen", "Übersetzen", "Planen", "Zeichen", "Anhänge", "Zitat", "Löschen", "Erweitern", "Verkleinern", "Entwurf wird auf diesem Gerät gespeichert", "Recherchiere das und antworte mit Quellen: ", "Erstelle das als fertige Version: ", "Korrigiere das. Zeige den ganzen Text und die Änderungen: ", "Fasse das zusammen, wichtige Zahlen und Fristen behalten: ", "Übersetze das natürlich: ", "Mache einen Plan dafür, mit Reihenfolge und Zeit: "],
        "pt": ["Pesquisar", "Criar", "Corrigir", "Resumir", "Traduzir", "Planejar", "caracteres", "anexos", "Citando", "Limpar", "Expandir", "Reduzir", "Rascunho salvo neste dispositivo", "Pesquise isto e responda com fontes: ", "Crie isto e entregue a versão final: ", "Corrija isto. Mostre o texto completo e as mudanças: ", "Resuma isto, mantendo números e prazos-chave: ", "Traduza isto de forma natural: ", "Faça um plano para isto, com ordem e tempo: "],
        "ru": ["Исследовать", "Создать", "Исправить", "Кратко", "Перевести", "План", "символов", "вложений", "Цитата", "Очистить", "Развернуть", "Свернуть", "Черновик сохраняется на этом устройстве", "Исследуй это и ответь конкретно с источниками: ", "Создай это и дай готовый вариант: ", "Исправь это. Покажи полный текст и изменения: ", "Сократи это, сохранив ключевые цифры и сроки: ", "Переведи это естественно: ", "Составь план для этого, с порядком и временем: "],
        "ar": ["بحث", "إنشاء", "تصحيح", "تلخيص", "ترجمة", "خطة", "حرف", "مرفقات", "اقتباس", "مسح", "توسيع", "تصغير", "المسودة تُحفظ على هذا الجهاز", "ابحث في هذا وأجب بشكل محدد مع المصادر: ", "أنشئ هذا وقدّم النسخة النهائية: ", "صحّح هذا. اعرض النص الكامل والتغييرات: ", "لخّص هذا مع الحفاظ على الأرقام والمواعيد المهمة: ", "ترجم هذا بصياغة طبيعية: ", "ضع خطة لهذا مع الترتيب والوقت اللازم: "],
        "hi": ["खोजें", "बनाएँ", "सुधारें", "सारांश", "अनुवाद", "योजना", "अक्षर", "संलग्न", "उद्धरण", "मिटाएँ", "बढ़ाएँ", "घटाएँ", "ड्राफ्ट इस डिवाइस पर स्वतः सहेजा जाता है", "इसे खोजकर स्रोतों के साथ ठोस उत्तर दें: ", "इसे बनाकर तैयार संस्करण दें: ", "इसे सुधारें। पूरा पाठ और बदलाव दिखाएँ: ", "इसका सारांश दें, मुख्य आंकड़े और समय-सीमा रखें: ", "इसका स्वाभाविक अनुवाद करें: ", "इसके लिए योजना बनाएँ, क्रम और समय सहित: "],
        "id": ["Riset", "Buat", "Perbaiki", "Ringkas", "Terjemahkan", "Rencana", "karakter", "lampiran", "Mengutip", "Hapus", "Perluas", "Perkecil", "Draf tersimpan otomatis di perangkat ini", "Riset ini dan jawab konkret dengan sumber: ", "Buat ini dan berikan versi final: ", "Perbaiki ini. Tampilkan teks lengkap dan perubahannya: ", "Ringkas ini, simpan angka dan tenggat penting: ", "Terjemahkan ini secara alami: ", "Buat rencana untuk ini, dengan urutan dan waktu: "],
        "vi": ["Nghiên cứu", "Tạo", "Sửa", "Tóm tắt", "Dịch", "Kế hoạch", "ký tự", "đính kèm", "Đang trích dẫn", "Xóa", "Mở rộng", "Thu gọn", "Bản nháp tự lưu trên thiết bị này", "Nghiên cứu điều này và trả lời cụ thể kèm nguồn: ", "Tạo điều này và đưa bản hoàn chỉnh: ", "Sửa điều này. Hiển thị toàn văn và thay đổi: ", "Tóm tắt điều này, giữ số liệu và hạn chót quan trọng: ", "Dịch điều này một cách tự nhiên: ", "Lập kế hoạch cho điều này, kèm thứ tự và thời gian: "],
        "th": ["ค้นคว้า", "สร้าง", "แก้ไข", "สรุป", "แปล", "วางแผน", "ตัวอักษร", "ไฟล์แนบ", "กำลังอ้างอิง", "ล้าง", "ขยาย", "ย่อ", "แบบร่างบันทึกอัตโนมัติในเครื่องนี้", "ค้นคว้าเรื่องนี้และตอบอย่างเป็นรูปธรรมพร้อมแหล่งที่มา: ", "สร้างสิ่งนี้และส่งฉบับสมบูรณ์: ", "แก้ไขสิ่งนี้ แสดงข้อความเต็มและจุดที่เปลี่ยน: ", "สรุปสิ่งนี้ โดยเก็บตัวเลขและกำหนดสำคัญไว้: ", "แปลสิ่งนี้อย่างเป็นธรรมชาติ: ", "วางแผนสำหรับสิ่งนี้ พร้อมลำดับและเวลาที่ใช้: "],
        "tr": ["Araştır", "Oluştur", "Düzelt", "Özetle", "Çevir", "Planla", "karakter", "ek", "Alıntı", "Temizle", "Genişlet", "Daralt", "Taslak bu cihazda otomatik kaydedilir", "Bunu araştır ve kaynaklarla somut cevap ver: ", "Bunu oluştur ve bitmiş hâlini ver: ", "Bunu düzelt. Tam metni ve değişiklikleri göster: ", "Bunu özetle, önemli sayı ve tarihleri koru: ", "Bunu doğal bir dille çevir: ", "Bunun için sıra ve süreyle plan yap: "],
    ]
    static func words(lang: String) -> [String] {
        table[lang] ?? table["en"]!
    }
    static func currentLang() -> String {
        AureaChatStamps.currentLang()
    }
    static func label(_ index: Int, lang: String) -> String {
        guard index >= 0, index < taskCount else { return "" }
        return words(lang: lang)[index]
    }
    static func starter(_ index: Int, lang: String) -> String {
        guard index >= 0, index < taskCount else { return "" }
        return words(lang: lang)[13 + index]
    }
    /// Fill rule shared with Web/Android: empty draft gets
    /// the starter; existing text is kept under it.
    static func filledDraft(current: String, task: Int,
                            lang: String) -> String {
        let s = starter(task, lang: lang)
        if s.isEmpty { return current }
        return current.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty
            ? s : s + "\n" + current
    }
    static func statusText(draft: String, attached: Int,
                           quoting: Bool, lang: String) -> String {
        let w = words(lang: lang)
        var parts = ["\(draft.count) " + w[6]]
        if attached > 0 { parts.append(w[7] + " \(attached)") }
        if quoting { parts.append(w[8]) }
        parts.append(w[12])
        return parts.joined(separator: " · ")
    }
}
