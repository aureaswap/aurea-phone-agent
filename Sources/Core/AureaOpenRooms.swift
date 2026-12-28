// オープンチャット（部屋） inside AUREA Dive, 準備中
// (2026-12-26). LINE open-chat style rooms: create
// (name / description / public or invite-only /
// category), list + search, join / leave, in-room
// messages, participants, report / block.
//
// Honest state: server wiring is NOT connected yet.
// Real rooms are 0; shown rooms are labelled
// サンプル, a created room is only an on-device
// draft, and nothing is sent. No invented member
// counts. Stranger contact is restricted by
// default, personal data is masked before the
// send confirmation, and nothing sends during
// emergency stop.
import Foundation

enum AureaOpenRooms {
    static let title = "オープンチャット"
    static let preparing = "準備中"
    static let note =
        "テーマごとの部屋で、みんなで話せる入口です。"
        + "公式部屋は3つあります。公式部屋の下の表示は"
        + "サンプルで、実在の部屋としては0件です。"
        + "作成した部屋はこの端末内の下書きとしてだけ"
        + "残り、投稿などの追加機能は準備中です。"
    static let sampleLabel =
        "サンプル表示（実在の部屋・参加者ではありません）"
    static let inviteSearchNote =
        "相手の招待は、ユーザーID・検索と同じ「ID・電話番号・メールで探す」完全一致検索で見つけて招待できます（Museメール・AUREAエージェントメール・所有確認済みの自分のドメインのメール含む）。"

    enum Visibility: String, CaseIterable {
        case `public`, invite
        var label: String {
            self == .public ? "公開" : "招待制"
        }
    }

    static let categories: [String] = [
        "雑談", "AI・テクノロジー", "ゲーム", "学び",
        "地域", "趣味", "仕事", "その他",
    ]

    struct Room: Equatable, Identifiable {
        let id: String
        let name: String
        let description: String
        let visibility: Visibility
        let category: String
        let sample: Bool
    }

    /// Official rooms created 2026-12-27 (user order).
    /// Posting stays preparing until SQL #682 E2E passes.
    static let officialRooms: [Room] = [
        Room(id: "official_android_ai", name: "AUREA android AI",
             description: "Android版AUREA AIの使い方・不具合・要望を話す公式部屋です。",
             visibility: .public,
             category: "AI・テクノロジー", sample: false),
        Room(id: "official_iphone_ai", name: "AUREA iPhone AI",
             description: "iPhone版AUREA AIの使い方・不具合・要望を話す公式部屋です。",
             visibility: .public,
             category: "AI・テクノロジー", sample: false),
        Room(id: "official_windows", name: "AUREA Windows",
             description: "Windows版AUREAの使い方・不具合・要望を話す公式部屋です。",
             visibility: .public,
             category: "AI・テクノロジー", sample: false),
    ]

    /// Sample rooms, always labelled. No member counts.
    static let sampleRooms: [Room] = [
        Room(id: "sample_ai",
             name: "AIの使い方を話す部屋（サンプル）",
             description: "AIの便利な使い方を共有する部屋の見本です。",
             visibility: .public,
             category: "AI・テクノロジー", sample: true),
        Room(id: "sample_game",
             name: "ゲーム好きの雑談部屋（サンプル）",
             description: "好きなゲームの話をする部屋の見本です。",
             visibility: .public,
             category: "ゲーム", sample: true),
        Room(id: "sample_local",
             name: "近所のお知らせ部屋（サンプル）",
             description: "招待された人だけが入れる部屋の見本です。",
             visibility: .invite,
             category: "地域", sample: true),
    ]

    static let sampleParticipants: [String] = [
        "サンプル参加者A", "サンプル参加者B", "サンプル参加者C",
    ]

    static let sampleMessages: [(String, String)] = [
        ("サンプル参加者A", "こんにちは（サンプル）"),
        ("サンプル参加者B",
         "部屋のテーマについて話しましょう（サンプル）"),
    ]

    static let reportReasons: [String] = [
        "迷惑行為", "個人情報の投稿", "なりすまし", "その他",
    ]

    static let safety: [(String, String)] = [
        ("通報・ブロック",
         "部屋・参加者をいつでも通報でき、ブロックもできる"),
        ("知らない人からの連絡制限",
         "友達以外からの連絡は既定で制限（下で変更可）"),
        ("個人情報の自動伏せ字",
         "電話番号・郵便番号・メールは送る前に伏せる"),
        ("緊急停止", "緊急停止中は送信しない"),
        ("招待制の部屋",
         "招待制は検索に出ず、招待された人だけが参加できる"),
    ]

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Open Chat Rooms", "In preparation", "Create room", "Join", "Leave", "Search rooms"],
        "ja": ["オープンチャット", "準備中", "部屋を作る", "参加する", "退出する", "部屋を検索"],
        "zh-cn": ["公开聊天室", "准备中", "创建房间", "加入", "退出", "搜索房间"],
        "zh-tw": ["公開聊天室", "準備中", "建立房間", "加入", "退出", "搜尋房間"],
        "ko": ["오픈채팅방", "준비 중", "방 만들기", "참여하기", "나가기", "방 검색"],
        "es": ["Salas abiertas", "En preparación", "Crear sala", "Unirse", "Salir", "Buscar salas"],
        "fr": ["Salons ouverts", "En préparation", "Créer un salon", "Rejoindre", "Quitter", "Rechercher"],
        "de": ["Offene Räume", "In Vorbereitung", "Raum erstellen", "Beitreten", "Verlassen", "Räume suchen"],
        "pt": ["Salas abertas", "Em preparação", "Criar sala", "Entrar", "Sair", "Buscar salas"],
        "ru": ["Открытые комнаты", "Готовится", "Создать комнату", "Вступить", "Покинуть", "Поиск комнат"],
        "ar": ["غرف مفتوحة", "قيد التحضير", "إنشاء غرفة", "انضمام", "مغادرة", "بحث عن غرفة"],
        "hi": ["ओपन चैट रूम", "तैयारी में", "रूम बनाएँ", "शामिल हों", "छोड़ें", "रूम खोजें"],
        "id": ["Ruang obrolan terbuka", "Sedang disiapkan", "Buat ruang", "Bergabung", "Keluar", "Cari ruang"],
        "vi": ["Phòng trò chuyện mở", "Đang chuẩn bị", "Tạo phòng", "Tham gia", "Rời phòng", "Tìm phòng"],
        "th": ["ห้องแชทเปิด", "กำลังเตรียม", "สร้างห้อง", "เข้าร่วม", "ออกจากห้อง", "ค้นหาห้อง"],
        "tr": ["Açık sohbet odaları", "Hazırlanıyor", "Oda oluştur", "Katıl", "Ayrıl", "Oda ara"],
    ]

    static func validateRoom(
        name: String, description: String, category: String
    ) -> String? {
        let trimmed = name.trimmingCharacters(
            in: .whitespacesAndNewlines)
        if trimmed.count < 2 {
            return "部屋の名前は2文字以上で入力してください。"
        }
        if trimmed.count > 40 {
            return "部屋の名前は40文字以内で入力してください。"
        }
        if description.count > 200 {
            return "説明は200文字以内で入力してください。"
        }
        if !categories.contains(category) {
            return "カテゴリを選んでください。"
        }
        return nil
    }

    /// Public search: invite-only rooms never appear.
    static func search(
        rooms: [Room], query: String, category: String?
    ) -> [Room] {
        let q = query.trimmingCharacters(
            in: .whitespacesAndNewlines).lowercased()
        return rooms.filter { room in
            room.visibility == .public
                && (category == nil || room.category == category)
                && (q.isEmpty
                    || room.name.lowercased().contains(q)
                    || room.description.lowercased().contains(q)
                    || room.category.lowercased().contains(q))
        }
    }

    enum Gate: Equatable {
        case blockedEmergencyStop
        case blockedInviteOnly
        case blockedNotJoined
        case blockedNoConfirm
        case blockedInvalid
        case readyPreparing
    }

    static func createGate(
        valid: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !valid { return .blockedInvalid }
        return .readyPreparing
    }

    static func joinGate(
        room: Room, invited: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if room.visibility == .invite && !invited {
            return .blockedInviteOnly
        }
        return .readyPreparing
    }

    static func messageGate(
        joined: Bool, confirmed: Bool, emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !joined { return .blockedNotJoined }
        if !confirmed { return .blockedNoConfirm }
        return .readyPreparing
    }

    static func gateNotice(_ gate: Gate) -> String {
        switch gate {
        case .blockedEmergencyStop:
            return "緊急停止中です。送信・参加はしません。"
        case .blockedInviteOnly:
            return "招待制の部屋です。招待された人だけが参加できます。"
        case .blockedNotJoined:
            return "参加していない部屋には送れません。"
        case .blockedNoConfirm:
            return "送信前に内容の確認が必要です。"
        case .blockedInvalid:
            return "入力内容を確認してください。"
        case .readyPreparing:
            return "確認できました。実配線が終わるまで送信はしません（準備中）。"
        }
    }

    /// On-device draft encode/decode (tab-separated).
    static func encodeDraft(_ room: Room) -> String {
        [room.id, room.name, room.description,
         room.visibility.rawValue, room.category]
            .map { $0.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\t", with: "\\t")
                .replacingOccurrences(of: "\n", with: "\\n") }
            .joined(separator: "\t")
    }

    static func decodeDraft(_ raw: String) -> Room? {
        if raw.isEmpty { return nil }
        let parts = raw.components(separatedBy: "\t").map {
            $0.replacingOccurrences(of: "\\t", with: "\t")
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        guard parts.count == 5,
              let vis = Visibility(rawValue: parts[3]),
              validateRoom(name: parts[1],
                           description: parts[2],
                           category: parts[4]) == nil
        else { return nil }
        return Room(id: parts[0], name: parts[1],
                    description: parts[2], visibility: vis,
                    category: parts[4], sample: false)
    }
}
