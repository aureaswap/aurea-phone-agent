// エージェント専用電話番号（SMS受信用, 準備中,
// 2026-12-26). The user can save the agent's own
// SMS number on-device so forms (e.g. the bulk
// account wizard) can offer it as a candidate:
// 「保存したエージェント番号を使う」.
//
// Safety shape:
// - The number lives only in the Keychain vault
//   (AureaKeychainVault, WhenUnlockedThisDeviceOnly,
//   no iCloud sync). It is never written to
//   UserDefaults, logs, reports or the server.
// - Everywhere it is displayed it is masked to the
//   last 4 digits only (•••• 1234).
// - A form field is filled only after the user's
//   explicit approval (confirmation). Without
//   approval the value never leaves the vault.
// - Receiving SMS confirmation codes is NOT wired:
//   no real line is contracted yet, so it stays
//   準備中. The code auto-fill decision exists as
//   a receiver only and always refuses for now;
//   even once wired it requires approval first.
// - Emergency stop blocks offering and filling.
import Foundation

enum AureaAgentSmsNumber {
    static let title = "エージェント専用番号（SMS）"
    static let preparing = "準備中"
    static let note =
        "SMS確認に使うエージェント専用番号をこの端末内にだけ"
        + "暗号化して保存します。表示は末尾4桁だけです。"
        + "フォームへ入れるのは、あなたが承認した時だけです。"
    static let smsCodeNote =
        "SMS確認コードの受信・自動入力は準備中です"
        + "（実回線はまだ契約していません）。"
        + "使えるようになっても、コードを入れる前に必ず承認を求めます。"
    static let useSavedLabel = "保存したエージェント番号を使う"
    static let approveLabel = "承認して入れる"

    /// Keychain vault slot. The site label is what
    /// the vault list shows; the number itself is
    /// the secret and is never listed.
    static let vaultSite = "エージェント専用番号"
    static let vaultUsername = "SMS"

    /// Normalise for storage: full-width digits and
    /// ＋ become ASCII, spaces / hyphens / parens /
    /// dots are dropped. Anything else is kept so
    /// validation can reject it.
    static func normalize(_ raw: String) -> String {
        var out = ""
        for ch in raw.trimmingCharacters(in: .whitespaces) {
            switch ch {
            case "０"..."９":
                let v = ch.unicodeScalars.first!.value - 0xFF10
                out += String(Int(v))
            case "＋":
                out += "+"
            case " ", "\u{3000}", "-", "(", ")", ".", "−":
                continue
            default:
                out.append(ch)
            }
        }
        return out
    }

    enum Check: Equatable {
        case ok
        case ng(String)
    }

    /// E.164 (+81… style, 8–15 digits) or Japanese
    /// domestic (0… 10–11 digits). Letters and other
    /// shapes are rejected.
    static func validate(_ raw: String) -> Check {
        let n = normalize(raw)
        if n.isEmpty {
            return .ng("電話番号を入力してください。")
        }
        if n.hasPrefix("+") {
            let digits = n.dropFirst()
            let ok = (8...15).contains(digits.count)
                && digits.allSatisfy { $0.isASCII && $0.isNumber }
                && digits.first != "0"
            return ok ? .ok
                : .ng("国際形式（+国番号…）の形を確認してください。")
        }
        let ok = n.hasPrefix("0")
            && (10...11).contains(n.count)
            && n.allSatisfy { $0.isASCII && $0.isNumber }
        return ok ? .ok
            : .ng("電話番号の形を確認してください"
                  + "（例：090… または +81…）。")
    }

    static func isValid(_ raw: String) -> Bool {
        validate(raw) == .ok
    }

    /// Masked display: last 4 digits only, ever.
    static func masked(_ raw: String) -> String {
        let digits = normalize(raw)
            .filter { $0.isASCII && $0.isNumber }
        guard digits.count >= 4 else { return "••••" }
        return "•••• " + String(digits.suffix(4))
    }

    // MARK: - Form candidate (approval required)

    enum FillDecision: Equatable {
        case fill
        case denyNoApproval
        case denyEmergencyStop
        case denyNoSavedNumber
    }

    /// Offer the candidate only when a valid number
    /// is saved and the emergency stop is off.
    static func canOffer(
        saved: String?, emergencyStopped: Bool
    ) -> Bool {
        guard !emergencyStopped, let saved else {
            return false
        }
        return isValid(saved)
    }

    static func fillDecision(
        approved: Bool, saved: String?,
        emergencyStopped: Bool
    ) -> FillDecision {
        if emergencyStopped { return .denyEmergencyStop }
        guard let saved, isValid(saved) else {
            return .denyNoSavedNumber
        }
        if !approved { return .denyNoApproval }
        return .fill
    }

    /// The value for a form field. Nil unless the
    /// user approved and the stop is off — there is
    /// no path that fills without approval.
    static func valueForForm(
        approved: Bool, saved: String?,
        emergencyStopped: Bool
    ) -> String? {
        guard fillDecision(
            approved: approved, saved: saved,
            emergencyStopped: emergencyStopped) == .fill,
            let saved else { return nil }
        return normalize(saved)
    }

    // MARK: - SMS code receiver (準備中, no line yet)

    enum SmsCodeDecision: Equatable {
        case denyNoApproval
        case denyEmergencyStop
        case denyPreparing
    }

    /// Receiver only: no real SMS line is contracted,
    /// so a code is never auto-filled today. Once
    /// wired, approval stays mandatory.
    static func smsCodeDecision(
        approved: Bool, emergencyStopped: Bool
    ) -> SmsCodeDecision {
        if emergencyStopped { return .denyEmergencyStop }
        if !approved { return .denyNoApproval }
        return .denyPreparing
    }

    // MARK: - On-device storage (Keychain vault)

    static func save(_ raw: String) -> Bool {
        guard isValid(raw) else { return false }
        return AureaKeychainVault().put(
            site: vaultSite, username: vaultUsername,
            secret: normalize(raw))
    }

    /// Transient read for masked display / approved
    /// fill only. Callers must not log or persist it.
    static func saved() -> String? {
        guard let value = AureaKeychainVault().get(
            site: vaultSite, username: vaultUsername),
            isValid(value) else { return nil }
        return value
    }

    static func savedMasked() -> String? {
        saved().map(masked)
    }

    @discardableResult
    static func delete() -> Bool {
        AureaKeychainVault().delete(
            site: vaultSite, username: vaultUsername)
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    /// [title, preparing, useSaved, approve,
    ///  smsCodePreparing, maskedOnly]
    static let labels: [String: [String]] = [
        "en": ["Agent SMS number", "In preparation", "Use the saved agent number", "Approve and fill", "SMS code receiving is in preparation", "Only the last 4 digits are shown"],
        "ja": ["エージェント専用番号（SMS）", "準備中", "保存したエージェント番号を使う", "承認して入れる", "SMS確認コードの受信は準備中です", "表示は末尾4桁だけです"],
        "zh-cn": ["代理专用号码（SMS）", "准备中", "使用已保存的代理号码", "批准并填入", "SMS验证码接收准备中", "仅显示末尾4位"],
        "zh-tw": ["代理專用號碼（SMS）", "準備中", "使用已儲存的代理號碼", "核准並填入", "SMS驗證碼接收準備中", "僅顯示末尾4位"],
        "ko": ["에이전트 전용 번호(SMS)", "준비 중", "저장한 에이전트 번호 사용", "승인하고 입력", "SMS 인증 코드 수신은 준비 중입니다", "끝 4자리만 표시됩니다"],
        "es": ["Número SMS del agente", "En preparación", "Usar el número del agente guardado", "Aprobar y rellenar", "La recepción de códigos SMS está en preparación", "Solo se muestran los últimos 4 dígitos"],
        "fr": ["Numéro SMS de l'agent", "En préparation", "Utiliser le numéro d'agent enregistré", "Approuver et remplir", "La réception de codes SMS est en préparation", "Seuls les 4 derniers chiffres sont affichés"],
        "de": ["SMS-Nummer des Agenten", "In Vorbereitung", "Gespeicherte Agentennummer verwenden", "Genehmigen und ausfüllen", "SMS-Code-Empfang ist in Vorbereitung", "Nur die letzten 4 Ziffern werden gezeigt"],
        "pt": ["Número SMS do agente", "Em preparação", "Usar o número do agente salvo", "Aprovar e preencher", "O recebimento de códigos SMS está em preparação", "Apenas os últimos 4 dígitos são exibidos"],
        "ru": ["SMS-номер агента", "Готовится", "Использовать сохранённый номер агента", "Одобрить и заполнить", "Приём SMS-кодов готовится", "Показываются только последние 4 цифры"],
        "ar": ["رقم SMS الخاص بالوكيل", "قيد التحضير", "استخدم رقم الوكيل المحفوظ", "الموافقة والتعبئة", "استقبال رموز SMS قيد التحضير", "تظهر آخر 4 أرقام فقط"],
        "hi": ["एजेंट SMS नंबर", "तैयारी में", "सहेजा गया एजेंट नंबर इस्तेमाल करें", "मंज़ूर करके भरें", "SMS कोड प्राप्ति तैयारी में है", "केवल अंतिम 4 अंक दिखते हैं"],
        "id": ["Nomor SMS agen", "Sedang disiapkan", "Gunakan nomor agen tersimpan", "Setujui dan isi", "Penerimaan kode SMS sedang disiapkan", "Hanya 4 digit terakhir yang ditampilkan"],
        "vi": ["Số SMS của trợ lý", "Đang chuẩn bị", "Dùng số trợ lý đã lưu", "Phê duyệt và điền", "Nhận mã SMS đang chuẩn bị", "Chỉ hiển thị 4 số cuối"],
        "th": ["เบอร์ SMS ของเอเจนต์", "กำลังเตรียม", "ใช้เบอร์เอเจนต์ที่บันทึกไว้", "อนุมัติและกรอก", "การรับรหัส SMS กำลังเตรียม", "แสดงเฉพาะ 4 หลักสุดท้าย"],
        "tr": ["Ajan SMS numarası", "Hazırlanıyor", "Kayıtlı ajan numarasını kullan", "Onayla ve doldur", "SMS kodu alma hazırlanıyor", "Yalnızca son 4 hane gösterilir"],
    ]
}
