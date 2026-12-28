// アカウント一括作成・紐付けウィザード（準備中,
// 2026-12-26). The user picks a display name, a
// desired ID and an email once, selects sites from
// the connector catalog, and the wizard walks them
// one by one.
//
// Safety shape (the point of this feature):
// - The same password is NEVER reused across sites.
//   Each site gets its own strong generated
//   password, saved only in the on-device Keychain
//   vault. Plaintext is never shown, logged or
//   sent anywhere.
// - What the user decides is profile only:
//   表示名 / 希望ID / メール. There is no field
//   for a shared password, by design.
// - Creation runs only inside each site's terms.
//   本人確認 / SMS / 画像認証 / 規約同意 are
//   本人1点: the wizard prepares everything up to
//   that final screen and stops there. No CAPTCHA
//   solving, no duplicate-account farming, no
//   terms bypass.
// - Emergency stop blocks every step.
//
// Sequential creation route (2026-12-27): after
// preparation, plans are walked ONE at a time.
// For the current site the user opens a web search
// for the official sign-up page (no invented URLs),
// copies 表示名 / 希望ID / メール, and copies that
// site's vault password after explicit confirmation
// (local-only pasteboard with expiry). The user
// completes 本人確認 / SMS / 画像認証 / 規約同意
// on the official page, then marks 完了 / 失敗;
// progress persists on-device. No auto-submit.
import Foundation
import Security

enum AureaBulkAccountWizard {
    static let title = "アカウント一括作成"
    static let preparing = "準備中"
    static let note =
        "表示名・希望ID・メールを一度決めて、"
        + "コネクタ一覧から選んだサイトを1件ずつ順番に作ります。"
        + "パスワードはサイトごとに自動生成し、使い回しません。"
        + "各サイトの公式登録画面で、本人確認・SMS・画像認証・"
        + "規約同意は本人が行い、終わったらここで完了にします。"
    static let noReuseNote =
        "同じID/パスワードを全サイトに使い回す形にはしません。"
        + "1サイト漏れても他が守られるよう、"
        + "サイトごとに違う強いパスワードを保管庫に暗号文だけで保存します。"
    static let sampleLabel =
        "進捗はこの端末内の記録です。登録の送信は"
        + "各サイトの公式画面で本人が行います。"
    static let currentLabel = "いま作るサイト"
    static let passwordCopyNote =
        "パスワードは確認した時だけコピーでき、"
        + "約60秒でクリップボードから消えます。"
        + "画面には表示しません。"
    /// No selection cap (user order 2026-12-26):
    /// any number of sites may be chosen. Work
    /// runs as a queue, one site at a time in
    /// small batches, so a huge selection never
    /// freezes the screen.
    static let selectNote =
        "コネクタ一覧から何件でも選べます。"
        + "選んだサイトはキューで1件ずつ順番に準備するので、"
        + "たくさん選んでも画面は固まりません。"
    /// Sites prepared per queue batch before the
    /// UI gets a turn to redraw progress.
    static let queueBatchSize = 10
    static let passwordLength = 20

    /// What the user decides. No password field.
    struct Profile: Equatable {
        var displayName: String
        var desiredId: String
        var email: String
    }

    enum Check: Equatable {
        case ok
        case ng(String)
    }

    static func normalizeId(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("@") { s.removeFirst() }
        return s.lowercased()
    }

    static func validateProfile(_ p: Profile) -> Check {
        let name = p.displayName
            .trimmingCharacters(in: .whitespaces)
        if name.isEmpty { return .ng("表示名を入力してください。") }
        if name.count > 40 { return .ng("表示名は40文字までです。") }
        let id = normalizeId(p.desiredId)
        let idOk = (4...20).contains(id.count) && id.allSatisfy {
            $0.isASCII && ($0.isLowercase || $0.isNumber || $0 == "_")
        }
        if !idOk {
            return .ng("希望IDは英小文字・数字・_ の4〜20文字です。")
        }
        let email = p.email.trimmingCharacters(in: .whitespaces)
        let parts = email.split(separator: "@")
        let emailOk = parts.count == 2
            && !parts[0].isEmpty
            && parts[1].contains(".")
            && !email.contains(" ")
        if !emailOk { return .ng("メールの形を確認してください。") }
        if email.count > 120 { return .ng("メールは120文字までです。") }
        return .ok
    }

    /// Per-site step the user must do themselves.
    enum UserStep: String, Equatable {
        case identity = "本人確認"
        case sms = "SMS認証"
        case captcha = "画像認証"
        case terms = "規約同意"
        case emailVerify = "メール確認"
    }

    enum Status: String, Equatable {
        case waiting = "待機"
        case preparing = "準備中"
        case userWait = "本人待ち"
        case done = "完了"
        case failed = "失敗"
        case stopped = "停止"
    }

    struct SitePlan: Equatable, Identifiable {
        let connectorId: String
        let siteName: String
        let category: String
        let userSteps: [UserStep]
        var status: Status = .waiting
        var vaultSaved: Bool = false
        var id: String { connectorId }
        var statusLine: String {
            siteName + "：" + status.rawValue
                + (status == .userWait
                    ? "（" + userSteps.map(\.rawValue)
                        .joined(separator: "・") + "）"
                    : "")
        }
    }

    /// Catalog lookup by id, built once. The site
    /// list uses it to draw each row's real brand
    /// logo tile (AureaConnectTile).
    static let catalogById: [String: AureaConnectItem] =
        Dictionary(
            AureaConnectCatalog.items.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first })

    /// True when a real brand logo is bundled for
    /// this site (277 marks: Gmail, Google
    /// カレンダー, Google ドライブ, Telegram …).
    /// Sites without one fall back to a category
    /// symbol tile, never a letter or emoji.
    static func hasBrandLogo(connectorId: String) -> Bool {
        AureaConnectLogos.logo(for: connectorId) != nil
    }

    private static func matchingItems(
        query: String
    ) -> [AureaConnectItem] {
        let q = query.trimmingCharacters(in: .whitespaces)
            .lowercased()
        return AureaConnectCatalog.items.filter {
            q.isEmpty
                || $0.name.lowercased().contains(q)
                || $0.category.lowercased().contains(q)
        }
    }

    /// How many sites match the search (for the
    /// "もっと表示" paging label). Selection itself
    /// has no cap; paging only limits how many
    /// rows are drawn at once.
    static func selectableCount(query: String = "") -> Int {
        matchingItems(query: query).count
    }

    /// Sites the wizard may offer: connector catalog
    /// entries only, no selection cap. `limit` only
    /// pages how many rows the screen draws at once
    /// (default: all). Preparing connectors are
    /// still listed (creation wiring is 準備中 for
    /// every site today) but never marked connected.
    static func selectableSites(
        query: String = "", limit: Int = .max
    ) -> [SitePlan] {
        matchingItems(query: query)
            .prefix(limit)
            .map { item in
                SitePlan(
                    connectorId: item.id,
                    siteName: item.name,
                    category: item.category,
                    userSteps: userSteps(forCategory: item.category))
            }
    }

    /// Queue batches for preparing `count` sites:
    /// consecutive ranges of at most `size`, covering
    /// every index exactly once, in order. The view
    /// processes one batch, redraws progress, then
    /// continues — any count stays responsive.
    static func queueBatches(
        count: Int, size: Int = queueBatchSize
    ) -> [Range<Int>] {
        guard count > 0, size > 0 else { return [] }
        return stride(from: 0, to: count, by: size).map {
            $0..<min($0 + size, count)
        }
    }

    /// Conservative default: every site needs terms
    /// consent + email verification by the user;
    /// money / SNS categories also expect SMS or
    /// identity checks. Never auto-passed.
    static func userSteps(
        forCategory category: String
    ) -> [UserStep] {
        if category.contains("お金")
            || category.contains("ウォレット") {
            return [.identity, .sms, .terms]
        }
        if category.contains("SNS") {
            return [.sms, .captcha, .terms]
        }
        return [.emailVerify, .terms]
    }

    enum Gate: Equatable {
        case blockedEmergencyStop
        case blockedProfile
        case blockedNoSelection
        case blockedNoConsent
        case readyPreparing
    }

    static func gate(
        profile: Profile, selectedCount: Int,
        consent: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if validateProfile(profile) != .ok {
            return .blockedProfile
        }
        if selectedCount <= 0 { return .blockedNoSelection }
        // No upper bound: any number may be queued.
        if !consent { return .blockedNoConsent }
        return .readyPreparing
    }

    static func gateNotice(_ gate: Gate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。作成・紐付けは実行しません。"
        case .blockedProfile:
            return "表示名・希望ID・メールを確認してください。"
        case .blockedNoSelection:
            return "作るサイトを1つ以上選んでください。"
        case .blockedNoConsent:
            return "内容を確認して同意してください。"
        case .readyPreparing:
            return "準備できました。サイトごとに違うパスワードを"
                + "保管庫へ保存しました。1件ずつ順番に、公式登録画面で"
                + "本人確認・SMS・画像認証・規約同意を本人が行い、"
                + "終わったら完了にしてください。"
        }
    }

    private static let pwLower = Array("abcdefghjkmnpqrstuvwxyz")
    private static let pwUpper = Array("ABCDEFGHJKMNPQRSTUVWXYZ")
    private static let pwDigits = Array("23456789")
    private static let pwSymbols = Array("!@#%^&*-_=+")

    private static func secureIndex(_ bound: Int) -> Int {
        var value: UInt32 = 0
        let status = withUnsafeMutableBytes(of: &value) {
            SecRandomCopyBytes(
                kSecRandomDefault, MemoryLayout<UInt32>.size,
                $0.baseAddress!)
        }
        precondition(status == errSecSuccess)
        // Rejection-free enough for password generation:
        // modulo bias is negligible at these bounds and
        // the source is the system CSPRNG.
        return Int(value % UInt32(bound))
    }

    /// Strong per-site password. Callers must save it
    /// straight into the vault and never display,
    /// log or reuse it for another site.
    static func generatePassword(
        length: Int = passwordLength
    ) -> String {
        let all = pwLower + pwUpper + pwDigits + pwSymbols
        var chars: [Character] = [
            pwLower[secureIndex(pwLower.count)],
            pwUpper[secureIndex(pwUpper.count)],
            pwDigits[secureIndex(pwDigits.count)],
            pwSymbols[secureIndex(pwSymbols.count)],
        ]
        while chars.count < length {
            chars.append(all[secureIndex(all.count)])
        }
        for i in stride(from: length - 1, through: 1, by: -1) {
            chars.swapAt(i, secureIndex(i + 1))
        }
        return String(chars)
    }

    /// True when every password differs (no reuse).
    static func allUnique(_ passwords: [String]) -> Bool {
        passwords.count == Set(passwords).count
    }

    /// Progress summary from real on-device records.
    static func progressLine(_ plans: [SitePlan]) -> String {
        if plans.isEmpty { return "選択中のサイトは0件です。" }
        let done = plans.filter { $0.status == .done }.count
        let userWait = plans.filter {
            $0.status == .userWait
        }.count
        let failed = plans.filter { $0.status == .failed }.count
        return "全\(plans.count)件・完了\(done)件"
            + "・本人待ち\(userWait)件・失敗\(failed)件"
    }


    /// Index of the site to create now (first 本人待ち).
    static func currentIndex(
        _ plans: [SitePlan]
    ) -> Int? {
        plans.firstIndex { $0.status == .userWait }
    }

    static func currentPlan(
        _ plans: [SitePlan]
    ) -> SitePlan? {
        guard let idx = currentIndex(plans)
        else { return nil }
        return plans[idx]
    }

    /// Allowed moves, by the user's tap only:
    /// 本人待ち -> 完了 / 失敗, 失敗 -> 本人待ち.
    static func markStatus(
        _ plans: [SitePlan], connectorId: String,
        next: Status
    ) -> [SitePlan] {
        plans.map { plan in
            guard plan.connectorId == connectorId
            else { return plan }
            let allowed: Bool
            switch plan.status {
            case .userWait:
                allowed = next == .done || next == .failed
            case .failed:
                allowed = next == .userWait
            default:
                allowed = false
            }
            guard allowed else { return plan }
            var copy = plan
            copy.status = next
            return copy
        }
    }

    struct CopyField: Equatable, Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }

    /// Copyable profile fields. Password excluded.
    static func copyFields(
        _ profile: Profile
    ) -> [CopyField] {
        [
            CopyField(
                label: "表示名",
                value: profile.displayName
                    .trimmingCharacters(in: .whitespaces)),
            CopyField(
                label: "希望ID",
                value: normalizeId(profile.desiredId)),
            CopyField(
                label: "メール",
                value: profile.email
                    .trimmingCharacters(in: .whitespaces)),
        ]
    }

    /// Search query for the official sign-up page.
    /// No sign-up URLs are invented.
    static func officialSearchQuery(
        siteName: String
    ) -> String {
        siteName.trimmingCharacters(in: .whitespaces)
            + " 公式 新規登録"
    }

    static func officialSearchURL(
        siteName: String
    ) -> URL? {
        var components = URLComponents(
            string: "https://www.google.com/search")
        components?.queryItems = [URLQueryItem(
            name: "q",
            value: officialSearchQuery(
                siteName: siteName))]
        return components?.url
    }

    /// Persisted progress: id|status|vaultSaved.
    /// Status raw values are Japanese labels, so the
    /// record stores a stable ASCII code instead.
    static func statusCode(_ status: Status) -> String {
        switch status {
        case .waiting: return "waiting"
        case .preparing: return "preparing"
        case .userWait: return "user_wait"
        case .done: return "done"
        case .failed: return "failed"
        case .stopped: return "stopped"
        }
    }

    static func statusFromCode(
        _ code: String
    ) -> Status? {
        switch code {
        case "waiting": return .waiting
        case "preparing": return .preparing
        case "user_wait": return .userWait
        case "done": return .done
        case "failed": return .failed
        case "stopped": return .stopped
        default: return nil
        }
    }

    static func encodePlans(
        _ plans: [SitePlan]
    ) -> String {
        plans.map { plan in
            plan.connectorId + "|"
                + statusCode(plan.status) + "|"
                + (plan.vaultSaved ? "1" : "0")
        }.joined(separator: "\n")
    }

    static func decodePlans(
        _ encoded: String,
        catalog: [SitePlan]? = nil
    ) -> [SitePlan] {
        if encoded.isEmpty { return [] }
        let base = catalog ?? selectableSites()
        let byId = Dictionary(
            base.map { ($0.connectorId, $0) },
            uniquingKeysWith: { first, _ in first })
        return encoded.split(separator: "\n")
            .compactMap { line in
                let parts = line.split(separator: "|")
                guard parts.count == 3,
                      var plan = byId[String(parts[0])],
                      let status = statusFromCode(
                        String(parts[1]))
                else { return nil }
                plan.status = status
                plan.vaultSaved = parts[2] == "1"
                return plan
            }
    }

    static func currentLine(
        _ plans: [SitePlan]
    ) -> String {
        guard let idx = currentIndex(plans)
        else {
            return plans.isEmpty
                ? "選択中のサイトは0件です。"
                : "本人待ちは0件です。" + progressLine(plans)
        }
        let current = plans[idx]
        return currentLabel + "（\(idx + 1)/"
            + "\(plans.count)件目）：" + current.siteName
            + "・本人1点：" + current.userSteps
                .map(\.rawValue).joined(separator: "・")
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Bulk account creation", "In preparation", "Display name", "Desired ID", "Email", "Choose sites", "Waiting for you", "Choose any number of sites"],
        "ja": ["アカウント一括作成", "準備中", "表示名", "希望ID", "メール", "サイトを選ぶ", "本人待ち", "何件でも選べます"],
        "zh-cn": ["批量创建账号", "准备中", "显示名", "希望ID", "邮箱", "选择站点", "等待本人", "可选任意数量"],
        "zh-tw": ["批量建立帳號", "準備中", "顯示名", "希望ID", "信箱", "選擇站點", "等待本人", "可選任意數量"],
        "ko": ["계정 일괄 생성", "준비 중", "표시 이름", "희망 ID", "이메일", "사이트 선택", "본인 대기", "몇 개든 선택할 수 있습니다"],
        "es": ["Creación de cuentas en lote", "En preparación", "Nombre visible", "ID deseado", "Correo", "Elegir sitios", "Esperándote", "Elige cualquier cantidad de sitios"],
        "fr": ["Création de comptes en lot", "En préparation", "Nom affiché", "ID souhaité", "E-mail", "Choisir les sites", "En attente de vous", "Choisissez autant de sites que vous voulez"],
        "de": ["Konten in Serie erstellen", "In Vorbereitung", "Anzeigename", "Wunsch-ID", "E-Mail", "Seiten wählen", "Wartet auf dich", "Beliebig viele Seiten wählen"],
        "pt": ["Criação de contas em lote", "Em preparação", "Nome de exibição", "ID desejado", "E-mail", "Escolher sites", "Aguardando você", "Escolha quantos sites quiser"],
        "ru": ["Массовое создание аккаунтов", "Готовится", "Отображаемое имя", "Желаемый ID", "Почта", "Выбрать сайты", "Ожидает вас", "Можно выбрать любое количество сайтов"],
        "ar": ["إنشاء الحسابات دفعة واحدة", "قيد التحضير", "اسم العرض", "المعرف المطلوب", "البريد", "اختر المواقع", "بانتظارك", "اختر أي عدد من المواقع"],
        "hi": ["एक साथ खाते बनाना", "तैयारी में", "प्रदर्शन नाम", "चाहा गया ID", "ईमेल", "साइट चुनें", "आपकी प्रतीक्षा", "कितनी भी साइट चुन सकते हैं"],
        "id": ["Pembuatan akun massal", "Sedang disiapkan", "Nama tampilan", "ID yang diinginkan", "Email", "Pilih situs", "Menunggu Anda", "Pilih situs sebanyak apa pun"],
        "vi": ["Tạo tài khoản hàng loạt", "Đang chuẩn bị", "Tên hiển thị", "ID mong muốn", "Email", "Chọn trang", "Đang chờ bạn", "Chọn bao nhiêu trang cũng được"],
        "th": ["สร้างบัญชีทีละหลายบัญชี", "กำลังเตรียม", "ชื่อที่แสดง", "ID ที่ต้องการ", "อีเมล", "เลือกเว็บไซต์", "รอคุณ", "เลือกกี่เว็บไซต์ก็ได้"],
        "tr": ["Toplu hesap oluşturma", "Hazırlanıyor", "Görünen ad", "İstenen kimlik", "E-posta", "Siteleri seç", "Seni bekliyor", "İstediğin kadar site seçebilirsin"],
    ]
}
