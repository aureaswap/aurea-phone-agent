// ユーザーID・電話番号検索 inside AUREA Dive, 準備中
// (2026-12-26). LINE-style personal user ID: set your
// own ID, search by ID, send a friend request; phone
// number search is opt-in only.
//
// Honest state: server wiring is NOT connected yet.
// Real users are 0; shown people are labelled
// サンプル, ID uniqueness is not checked, and no
// request is sent. Phone search is consent-based and
// OFF by default: only people who turned it ON are
// searchable, the number itself is never shown, and
// contacts are never bulk-uploaded. Stranger contact
// is restricted by default, block / report apply,
// and nothing sends during emergency stop.
import Foundation

enum AureaUserIdSearch {
    static let title = "ユーザーID・検索"
    static let preparing = "準備中"
    static let note =
        "自分のユーザーIDを決めて、IDや電話番号で友達を探せる入口です。"
        + "実配線は準備中で、実在のユーザーはまだ0件です。"
        + "表示中の人はサンプルで、IDの重複チェックと友達申請の送信はまだしません。"
    static let sampleLabel =
        "サンプル表示（実在のユーザーではありません）"
    static let changeNote =
        "ユーザーIDの変更は月1回までが目安です。変更すると前のIDでは探せなくなります。"
    static let phoneNote =
        "電話番号検索は本人同意制で、既定はOFFです。ONにした人だけが検索対象になり、"
        + "番号そのものは表示しません。連絡先の一括アップロードはしません。"

    static let reserved: Set<String> = [
        "aurea", "aureadive", "admin", "official", "support",
        "system", "vert", "help", "info", "root",
    ]

    struct Person: Equatable, Identifiable {
        var id: String { userId }
        let userId: String
        let displayName: String
        let sample: Bool
        let phoneSearchOptIn: Bool
        /// Hash only, never a raw number. Samples hold none.
        var phoneHash: String = ""
    }

    /// Sample people, always labelled. No phone numbers.
    static let samplePeople: [Person] = [
        Person(userId: "sample_user_a",
               displayName: "サンプルユーザーA",
               sample: true, phoneSearchOptIn: true),
        Person(userId: "sample_user_b",
               displayName: "サンプルユーザーB",
               sample: true, phoneSearchOptIn: false),
        Person(userId: "sample_user_c",
               displayName: "サンプルユーザーC",
               sample: true, phoneSearchOptIn: true),
    ]

    static let reportReasons: [String] = [
        "迷惑行為", "個人情報の投稿", "なりすまし", "その他",
    ]

    static let safety: [(String, String)] = [
        ("電話番号検索は同意制・既定OFF",
         "ONにした人だけが対象。番号そのものは表示しない"),
        ("連絡先の一括アップロードなし",
         "アドレス帳をまとめて送ることはしない"),
        ("知らない人からの連絡制限",
         "友達以外からの連絡は既定で制限（下で変更可）"),
        ("通報・ブロック",
         "いつでも通報でき、ブロックした相手からは申請も連絡も来ない"),
        ("緊急停止", "緊急停止中は申請・送信しない"),
    ]

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["User ID & Search", "In preparation", "My user ID", "Search by ID", "Search by phone", "Add friend"],
        "ja": ["ユーザーID・検索", "準備中", "自分のユーザーID", "IDで検索", "電話番号で検索", "友達追加"],
        "zh-cn": ["用户ID与搜索", "准备中", "我的用户ID", "按ID搜索", "按电话号码搜索", "添加好友"],
        "zh-tw": ["使用者ID與搜尋", "準備中", "我的使用者ID", "依ID搜尋", "依電話號碼搜尋", "加入好友"],
        "ko": ["사용자 ID·검색", "준비 중", "내 사용자 ID", "ID로 검색", "전화번호로 검색", "친구 추가"],
        "es": ["ID de usuario y búsqueda", "En preparación", "Mi ID de usuario", "Buscar por ID", "Buscar por teléfono", "Añadir amigo"],
        "fr": ["ID utilisateur et recherche", "En préparation", "Mon ID utilisateur", "Rechercher par ID", "Rechercher par téléphone", "Ajouter un ami"],
        "de": ["Benutzer-ID & Suche", "In Vorbereitung", "Meine Benutzer-ID", "Nach ID suchen", "Nach Telefon suchen", "Freund hinzufügen"],
        "pt": ["ID de usuário e busca", "Em preparação", "Meu ID de usuário", "Buscar por ID", "Buscar por telefone", "Adicionar amigo"],
        "ru": ["ID пользователя и поиск", "Готовится", "Мой ID пользователя", "Поиск по ID", "Поиск по телефону", "Добавить друга"],
        "ar": ["معرف المستخدم والبحث", "قيد التحضير", "معرف المستخدم الخاص بي", "البحث بالمعرف", "البحث برقم الهاتف", "إضافة صديق"],
        "hi": ["यूज़र ID और खोज", "तैयारी में", "मेरी यूज़र ID", "ID से खोजें", "फ़ोन नंबर से खोजें", "दोस्त जोड़ें"],
        "id": ["ID pengguna & pencarian", "Sedang disiapkan", "ID pengguna saya", "Cari berdasarkan ID", "Cari berdasarkan telepon", "Tambah teman"],
        "vi": ["ID người dùng & tìm kiếm", "Đang chuẩn bị", "ID người dùng của tôi", "Tìm theo ID", "Tìm theo số điện thoại", "Thêm bạn"],
        "th": ["รหัสผู้ใช้และการค้นหา", "กำลังเตรียม", "รหัสผู้ใช้ของฉัน", "ค้นหาด้วยรหัส", "ค้นหาด้วยหมายเลขโทรศัพท์", "เพิ่มเพื่อน"],
        "tr": ["Kullanıcı kimliği ve arama", "Hazırlanıyor", "Kullanıcı kimliğim", "Kimlikle ara", "Telefonla ara", "Arkadaş ekle"],
    ]

    /// Normalise: trim, drop a leading @, lowercase.
    static func normalizeId(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("@") { s.removeFirst() }
        return s.lowercased()
    }

    static func validateUserId(_ raw: String) -> String? {
        let id = normalizeId(raw)
        if id.count < 4 {
            return "ユーザーIDは4文字以上で入力してください。"
        }
        if id.count > 20 {
            return "ユーザーIDは20文字以内で入力してください。"
        }
        let ok = id.allSatisfy {
            ($0 >= "a" && $0 <= "z")
                || ($0 >= "0" && $0 <= "9") || $0 == "_"
        }
        if !ok { return "ユーザーIDは英数字と_だけが使えます。" }
        if id.hasPrefix("_") || id.hasSuffix("_") {
            return "ユーザーIDの最初と最後に_は使えません。"
        }
        if reserved.contains(id) {
            return "そのユーザーIDは使えません。"
        }
        return nil
    }

    /// Change is about once a month (30 days).
    static func canChangeId(
        lastChangedEpochDay: Int, todayEpochDay: Int
    ) -> Bool {
        lastChangedEpochDay <= 0
            || todayEpochDay - lastChangedEpochDay >= 30
    }

    static func daysUntilChange(
        lastChangedEpochDay: Int, todayEpochDay: Int
    ) -> Int {
        canChangeId(lastChangedEpochDay: lastChangedEpochDay,
                    todayEpochDay: todayEpochDay)
            ? 0 : 30 - (todayEpochDay - lastChangedEpochDay)
    }

    /// Exact ID match (LINE-style).
    static func searchById(
        people: [Person], rawQuery: String
    ) -> [Person] {
        if validateUserId(rawQuery) != nil { return [] }
        let q = normalizeId(rawQuery)
        return people.filter { normalizeId($0.userId) == q }
    }

    /// Digits only; a leading +81 becomes 0 (JP).
    static func normalizePhone(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
        if s.hasPrefix("+81") {
            s = "0" + String(s.dropFirst(3))
        } else if s.hasPrefix("+") {
            s.removeFirst()
        }
        return s.filter { $0.isNumber }
    }

    static func validatePhone(_ raw: String) -> String? {
        let d = normalizePhone(raw)
        if d.count < 10 {
            return "電話番号は10桁以上で入力してください。"
        }
        if d.count > 15 {
            return "電話番号は15桁以内で入力してください。"
        }
        return nil
    }

    /// Phone search by hash: only opt-in people match.
    static func searchByPhoneHash(
        people: [Person], phoneHash: String
    ) -> [Person] {
        if phoneHash.isEmpty { return [] }
        return people.filter {
            $0.phoneSearchOptIn && $0.phoneHash == phoneHash
        }
    }

    enum Gate: Equatable {
        case blockedEmergencyStop
        case blockedInvalid
        case blockedSelf
        case blockedBlockedPerson
        case blockedAlreadyRequested
        case blockedChangeTooSoon
        case readyPreparing
    }

    static func setIdGate(
        valid: Bool, changeAllowed: Bool,
        emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !valid { return .blockedInvalid }
        if !changeAllowed { return .blockedChangeTooSoon }
        return .readyPreparing
    }

    static func requestGate(
        target: Person, ownUserId: String,
        blocked: Set<String>, requested: Set<String>,
        emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !ownUserId.isEmpty
            && normalizeId(target.userId) == normalizeId(ownUserId) {
            return .blockedSelf
        }
        if blocked.contains(target.userId) {
            return .blockedBlockedPerson
        }
        if requested.contains(target.userId) {
            return .blockedAlreadyRequested
        }
        return .readyPreparing
    }

    static func gateNotice(_ gate: Gate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。申請・送信はしません。"
        case .blockedInvalid:
            return "入力内容を確認してください。"
        case .blockedSelf:
            return "自分自身には申請できません。"
        case .blockedBlockedPerson:
            return "ブロック中の相手には申請できません。"
        case .blockedAlreadyRequested:
            return "すでに申請済みです（この端末内の記録）。"
        case .blockedChangeTooSoon:
            return "ユーザーIDの変更は月1回までが目安です。もう少し待ってください。"
        case .readyPreparing:
            return "確認できました。実配線が終わるまで送信はしません（準備中）。"
        }
    }
}
