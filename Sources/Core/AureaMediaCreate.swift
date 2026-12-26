// In-chat image/video creation card logic (2026-12-26).
// Pure logic only: no UI/device frameworks, unit-testable.
//
// Backend contract (existing, measured 2026-12-26):
// - POST https://aureaswap.com/api/ai/chat with the same
//   signed-in JWT as ordinary chat.
// - Image: {feature:"image_sns", text, extra:{aspect_ratio}}
//   (image_eyecatch is the other existing feature; the
//   chat card uses image_sns). GET probe reported
//   image_configured:false, so image creation carries a
//   準備中 pill and stays disabled until the probe flips.
//   Existing pricing: free up to 2/day, then
//   0.05 credits per image. No new pricing is set here.
// - Video: {feature:"video_generation", text,
//   resolution:"480p"|"720p"|"1080p", seconds}, then
//   poll {feature:"video_generation_poll", job_id,
//   poll_token}. Probe media[] reported the provider
//   connected, status "preparing", verified:false, and
//   sell credits/second 480p 0.06 / 720p 0.12 /
//   1080p 0.27, charged only on completion. The card
//   keeps the 準備中 pill while the probe says so and
//   starts only after the user confirms on the card.
// - On-device (free) video creation is not implemented;
//   the card shows it as 準備中, never as available.
// Nothing here navigates away from the chat.
import Foundation

enum AureaMediaCreate {
    enum Kind: String, Equatable {
        case image, video
    }

    enum Ratio: String, Equatable, CaseIterable {
        case square, landscape, portrait
        var aspectRatio: String {
            switch self {
            case .square: return "1:1"
            case .landscape: return "16:9"
            case .portrait: return "9:16"
            }
        }
    }

    enum Phase: String, Equatable {
        case editing, running, done, failed
    }

    /// One creation request detected from a chat message,
    /// or an edit of the previous media in this chat.
    struct Request: Equatable {
        var kind: Kind
        var prompt: String
        var ratio: Ratio
        var seconds: Int        // video only: 5 or 10
        var resolution: String  // video only
        var isEdit: Bool
    }

    /// Card state. Transitions go through the functions
    /// below so a second tap can never double-start a
    /// charged job.
    struct Card: Equatable {
        var request: Request
        var phase: Phase = .editing
        var resultURL: String? = nil
        var errorText: String = ""
        var charged: Double? = nil
        var jobId: String? = nil
        var pollToken: String? = nil

        var canStart: Bool { phase != .running }

        /// Full gate for the create button: signed in,
        /// no emergency stop, and image creation only
        /// once the probe reports it configured (the
        /// 準備中 pill is never faked away).
        func canStart(signedIn: Bool,
                      emergencyStopped: Bool,
                      probe: Probe) -> Bool {
            guard canStart, signedIn, !emergencyStopped
            else { return false }
            if request.kind == .image,
               !probe.imageConfigured { return false }
            return true
        }

        mutating func begin() -> Bool {
            guard canStart else { return false }
            phase = .running
            errorText = ""
            resultURL = nil
            charged = nil
            jobId = nil
            pollToken = nil
            return true
        }

        mutating func finish(url: String,
                             charged: Double?) {
            phase = .done
            resultURL = url
            self.charged = charged
            errorText = ""
        }

        mutating func fail(_ message: String) {
            phase = .failed
            errorText = message
        }

        /// もう一度作る / 直す return to editing with the
        /// same settings; the prompt may be replaced by
        /// an edit instruction first.
        mutating func backToEditing(prompt: String? = nil) {
            if let prompt, !prompt.isEmpty {
                request.prompt = prompt
            }
            phase = .editing
            errorText = ""
        }
    }

    /// GET /api/ai/chat probe slice the card needs.
    /// Defaults are the honest measured state
    /// (2026-12-26): image not configured, video
    /// preparing/unverified, existing per-second prices.
    struct Probe: Equatable {
        var imageConfigured: Bool = false
        var videoPreparing: Bool = true
        var creditsPerSecond: [String: Double] = [
            "480p": 0.06, "720p": 0.12, "1080p": 0.27,
        ]

        static func parse(_ body: [String: Any]) -> Probe {
            var probe = Probe()
            if let configured =
                body["image_configured"] as? Bool {
                probe.imageConfigured = configured
            } else if let configured =
                body["image_configured"] as? NSNumber {
                probe.imageConfigured =
                    configured.boolValue
            }
            if let media = body["media"] as? [[String: Any]],
               let video = media.first(where: {
                   ($0["id"] as? String)
                       == "video_generation"
               }) {
                let status = video["status"] as? String
                let verified =
                    (video["verified"] as? Bool)
                    ?? (video["verified"] as? NSNumber)?
                        .boolValue ?? false
                let live =
                    (video["live"] as? Bool)
                    ?? (video["live"] as? NSNumber)?
                        .boolValue ?? false
                probe.videoPreparing =
                    !(live && verified
                      && status != "preparing")
                if let prices = video[
                    "sell_credits_per_second"]
                    as? [String: Any] {
                    for key in ["480p", "720p", "1080p"] {
                        if let value = prices[key]
                            as? NSNumber {
                            probe.creditsPerSecond[key] =
                                value.doubleValue
                        }
                    }
                }
            }
            return probe
        }

        func isPreparing(_ kind: Kind) -> Bool {
            kind == .image ? !imageConfigured
                           : videoPreparing
        }
    }

    /// Existing pricing only. Image: free up to 2/day,
    /// then 0.05 credits each (estimate nil = the free
    /// quota may cover it; the note says so). Video:
    /// seconds x the probe's per-second price, charged
    /// only on completion.
    static let imageFreePerDay = 2
    static let imageCreditsEach = 0.05

    static func estimate(_ request: Request,
                         probe: Probe) -> Double? {
        guard request.kind == .video else { return nil }
        let perSecond =
            probe.creditsPerSecond[request.resolution]
            ?? 0.12
        return Double(request.seconds) * perSecond
    }

    static func formatCredits(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    // MARK: - Natural-language detection

    private static let videoWords = [
        "動画", "ビデオ", "ムービー", "映像",
        "video", "movie",
    ]
    private static let imageWords = [
        "画像", "イラスト", "写真", "絵", "ポスター",
        "バナー", "image", "picture", "illustration",
        "photo", "poster", "banner",
    ]
    private static let createVerbs = [
        "作って", "つくって", "作成", "生成", "描いて",
        "かいて", "ほしい", "欲しい", "ください",
        "お願い", "ちょうだい", "作りたい", "作れる",
        "create", "make", "generate", "draw", "design",
    ]
    /// How-to / explanation questions are conversation,
    /// not creation requests.
    private static let howToWords = [
        "方法", "やり方", "とは", "how to", "how do",
        "読み取", "説明して", "解析",
    ]

    /// Detect a creation request. [previous] is the last
    /// media request in this chat; with it, an edit
    /// instruction (「これを夜にして」) becomes a new
    /// request of the same kind. Returns nil for
    /// ordinary conversation / device operations.
    static func detect(_ raw: String,
                       previous: Request?) -> Request? {
        let text = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 500 else {
            return nil
        }
        let lower = text.lowercased()
        let hasVideo = videoWords.contains {
            lower.contains($0)
        }
        let hasImage = imageWords.contains {
            lower.contains($0)
        }
        let hasVerb = createVerbs.contains {
            lower.contains($0)
        }
        if (hasVideo || hasImage), hasVerb,
           !howToWords.contains(where: {
               lower.contains($0)
           }) {
            let kind: Kind = hasVideo ? .video : .image
            return Request(
                kind: kind,
                prompt: extractPrompt(text, kind: kind),
                ratio: ratioHint(lower, kind: kind),
                seconds: secondsHint(lower),
                resolution: resolutionHint(lower),
                isEdit: false)
        }
        if let previous, isEditInstruction(text) {
            var edited = previous
            edited.prompt = previous.prompt
                + "（修正: " + text + "）"
            edited.isEdit = true
            edited.ratio = ratioHint(
                lower, kind: previous.kind,
                fallback: previous.ratio)
            return edited
        }
        return nil
    }

    /// Edit of the previous media: points at it
    /// (これ/それ/さっきの…) with a change verb, or a
    /// short 「〜にして / 〜に変えて / 〜を直して」.
    /// Device settings (音量・画面・設定…) never match.
    static func isEditInstruction(_ text: String) -> Bool {
        let deviceWords = [
            "音量", "画面", "設定", "明るさ", "開い",
            "閉じ", "タップ", "volume", "brightness",
            "settings",
        ]
        if deviceWords.contains(where: {
            text.lowercased().contains($0)
        }) { return false }
        let pointers = [
            "これ", "それ", "この画像", "この動画",
            "さっきの", "前の画像", "前の動画",
        ]
        let changeVerbs = [
            "して", "変え", "直し", "修正", "edit",
            "change",
        ]
        if pointers.contains(where: { text.contains($0) }),
           changeVerbs.contains(where: {
               text.lowercased().contains($0)
           }) {
            return true
        }
        if text.count <= 40 {
            let endings = [
                "にして", "に変えて", "を直して",
                "を修正して", "にしてください",
            ]
            if endings.contains(where: {
                text.hasSuffix($0)
                    || text.hasSuffix($0 + "。")
            }) {
                return true
            }
        }
        return false
    }

    /// 「犬の画像を作って」->「犬」,
    /// 「海の動画を作って」->「海」,
    /// "create an image of a dog" -> "a dog".
    /// Falls back to the whole message when stripping
    /// would leave nothing.
    static func extractPrompt(_ text: String,
                              kind: Kind) -> String {
        var prompt = text
        // Hints are card settings, not prompt content.
        for token in ["10秒", "5秒", "1080p", "720p",
                      "480p", "縦長の", "横長の",
                      "正方形の"] {
            prompt = prompt.replacingOccurrences(
                of: token, with: "")
        }
        let suffixes = [
            "を作ってください", "作ってください",
            "を作って", "作って", "をつくって",
            "を生成してください", "を生成して",
            "生成してください", "生成して",
            "を作成してください", "を作成して",
            "作成してください", "作成して",
            "を描いてください", "を描いて", "描いて",
            "がほしい", "が欲しい", "をください",
            "ください", "お願いします", "お願い",
            "ちょうだい", "を作りたい", "作りたい",
        ]
        for suffix in suffixes {
            if prompt.hasSuffix(suffix) {
                prompt = String(
                    prompt.dropLast(suffix.count))
                break
            }
            if prompt.hasSuffix(suffix + "。") {
                prompt = String(
                    prompt.dropLast(suffix.count + 1))
                break
            }
        }
        let nouns = kind == .video
            ? ["の動画", "のビデオ", "のムービー",
               "の映像", "動画", "ビデオ", "ムービー",
               "映像"]
            : ["の画像", "のイラスト", "の写真",
               "のポスター", "のバナー", "の絵",
               "画像", "イラスト", "写真", "ポスター",
               "バナー", "絵"]
        for _ in 0..<2 {
            prompt = prompt.trimmingCharacters(
                in: CharacterSet(charactersIn:
                    " \t\n、。・のをがはにへで"))
            var stripped = false
            for noun in nouns
            where prompt.hasSuffix(noun) {
                prompt = String(
                    prompt.dropLast(noun.count))
                stripped = true
                break
            }
            if !stripped { break }
        }
        // English: "create an image of a dog".
        let lower = prompt.lowercased()
        for prefix in [
            "create an image of ", "create a picture of ",
            "create an illustration of ",
            "create a video of ", "make an image of ",
            "make a video of ", "generate an image of ",
            "generate a video of ", "draw ",
            "create ", "make ", "generate ",
        ] where lower.hasPrefix(prefix) {
            prompt = String(prompt.dropFirst(prefix.count))
            break
        }
        prompt = prompt.trimmingCharacters(
            in: CharacterSet(charactersIn:
                " \t\n、。・のをがはにへ"))
        return prompt.isEmpty ? text : prompt
    }

    static func ratioHint(_ lower: String, kind: Kind,
                          fallback: Ratio? = nil) -> Ratio {
        if lower.contains("縦長") || lower.contains("縦")
            || lower.contains("9:16")
            || lower.contains("portrait")
            || lower.contains("壁紙") {
            return .portrait
        }
        if lower.contains("横長") || lower.contains("横")
            || lower.contains("16:9")
            || lower.contains("landscape") {
            return .landscape
        }
        if lower.contains("正方形")
            || lower.contains("1:1")
            || lower.contains("square") {
            return .square
        }
        return fallback
            ?? (kind == .video ? .landscape : .square)
    }

    static func secondsHint(_ lower: String) -> Int {
        if lower.contains("10秒")
            || lower.contains("10 seconds")
            || lower.contains("10s") {
            return 10
        }
        return 5
    }

    static func resolutionHint(_ lower: String) -> String {
        if lower.contains("1080") { return "1080p" }
        if lower.contains("480") { return "480p" }
        return "720p"
    }

    // MARK: - Request bodies / response parsing

    /// POST body for one creation, existing contract.
    static func createBody(_ request: Request)
        -> [String: Any] {
        // Same contract as the Web chat card:
        // landscape image = image_eyecatch, portrait
        // adds a vertical-composition extra string,
        // video sends resolution + seconds.
        switch request.kind {
        case .image:
            var body: [String: Any] = [
                "feature": request.ratio == .landscape
                    ? "image_eyecatch" : "image_sns",
                "text": request.prompt,
            ]
            if request.ratio == .portrait {
                body["extra"] =
                    "Vertical portrait composition "
                    + "(tall aspect ratio)."
            }
            return body
        case .video:
            return [
                "feature": "video_generation",
                "text": request.prompt,
                "resolution": request.resolution,
                "seconds": request.seconds,
            ]
        }
    }

    static func pollBody(jobId: String,
                         pollToken: String)
        -> [String: Any] {
        [
            "feature": "video_generation_poll",
            "job_id": jobId,
            "poll_token": pollToken,
        ]
    }

    struct Result: Equatable {
        var url: String? = nil
        var jobId: String? = nil
        var pollToken: String? = nil
        var charged: Double? = nil
        var errorText: String? = nil

        var isDone: Bool { url != nil }
        var isFailed: Bool {
            url == nil && errorText != nil
        }
        var isRunning: Bool {
            url == nil && errorText == nil
                && jobId != nil
        }
    }

    /// Tolerant parse of a create/poll response: the
    /// result URL / job handle may sit at the top level
    /// or inside data/result/output. Only https URLs
    /// are accepted as finished media.
    static func parseResult(_ body: [String: Any])
        -> Result {
        var result = Result()
        let scopes: [[String: Any]] = [
            body,
            body["data"] as? [String: Any] ?? [:],
            body["result"] as? [String: Any] ?? [:],
            body["output"] as? [String: Any] ?? [:],
        ]
        let urlKeys = [
            "url", "image_url", "video_url",
            "output_url", "result_url", "media_url",
        ]
        for scope in scopes {
            if result.url == nil {
                for key in urlKeys {
                    if let value = scope[key] as? String,
                       value.hasPrefix("https://") {
                        result.url = value
                        break
                    }
                }
                if result.url == nil,
                   let urls = scope["urls"] as? [Any],
                   let first = urls.first as? String,
                   first.hasPrefix("https://") {
                    result.url = first
                }
            }
            if result.jobId == nil {
                result.jobId =
                    (scope["job_id"] as? String)
                    ?? (scope["jobId"] as? String)
                    ?? (scope["id"] as? String)
            }
            if result.pollToken == nil {
                result.pollToken =
                    (scope["poll_token"] as? String)
                    ?? (scope["pollToken"] as? String)
                    ?? (scope["token"] as? String)
            }
            if result.charged == nil {
                result.charged =
                    (scope["charged_credits"]
                        as? NSNumber)?.doubleValue
                    ?? (scope["charged"] as? NSNumber)?
                        .doubleValue
            }
        }
        let status = ((body["status"] as? String) ?? "")
            .lowercased()
        let failedStatuses = [
            "failed", "error", "cancelled", "canceled",
        ]
        if result.url == nil,
           failedStatuses.contains(status)
            || (body["ok"] as? Bool) == false {
            result.errorText =
                (body["message"] as? String)
                ?? (body["error"] as? String)
                ?? (body["text"] as? String)
                ?? "error"
        }
        return result
    }

    // MARK: - 16-language labels

    /// Rows: image title, video title, preparing,
    /// create, creating, done, failed, save, share,
    /// redo, edit, square, landscape, portrait, second
    /// unit, quality, credits, image price note, video
    /// price note, on-device video, close, content,
    /// sign-in needed, AI video, saved, emergency stop.
    /// Screen language follows the existing cards
    /// (Japanese UI); labels cover the same 16.
    static let labels: [String: [String]] = [
        "ja": ["画像を作成", "動画を作成", "準備中", "作成する", "作成中…", "完成しました", "作成できませんでした", "保存", "共有", "もう一度作る", "直す", "正方形", "横長", "縦長", "秒", "画質", "クレジット", "1日2枚まで無料、超えた分は1枚0.05クレジット", "AI動画は完了したときだけ課金されます", "端末で作成（無料）", "閉じる", "内容", "作成にはログインが必要です", "AI動画", "保存しました", "緊急停止中は作成できません"],
        "en": ["Create image", "Create video", "Preparing", "Create", "Creating…", "Done", "Could not create", "Save", "Share", "Create again", "Edit", "Square", "Landscape", "Portrait", "sec", "Quality", "credits", "Free up to 2 per day, then 0.05 credits each", "AI video is charged only when it completes", "Create on device (free)", "Close", "Content", "Sign in to create", "AI video", "Saved", "Cannot create during emergency stop"],
        "zh-cn": ["创建图片", "创建视频", "准备中", "创建", "创建中…", "已完成", "创建失败", "保存", "分享", "再做一次", "修改", "正方形", "横向", "竖向", "秒", "画质", "积分", "每天免费2张，超出每张0.05积分", "AI视频仅在完成时收费", "在本机创建（免费）", "关闭", "内容", "创建需要登录", "AI视频", "已保存", "紧急停止中无法创建"],
        "zh-tw": ["建立圖片", "建立影片", "準備中", "建立", "建立中…", "已完成", "建立失敗", "儲存", "分享", "再做一次", "修改", "正方形", "橫向", "直向", "秒", "畫質", "點數", "每天免費2張，超出每張0.05點數", "AI影片僅在完成時收費", "在本機建立（免費）", "關閉", "內容", "建立需要登入", "AI影片", "已儲存", "緊急停止中無法建立"],
        "ko": ["이미지 만들기", "동영상 만들기", "준비 중", "만들기", "만드는 중…", "완성했습니다", "만들지 못했습니다", "저장", "공유", "다시 만들기", "수정", "정사각형", "가로", "세로", "초", "화질", "크레딧", "하루 2장까지 무료, 이후 장당 0.05크레딧", "AI 동영상은 완료될 때만 과금됩니다", "기기에서 만들기 (무료)", "닫기", "내용", "만들려면 로그인이 필요합니다", "AI 동영상", "저장했습니다", "긴급 정지 중에는 만들 수 없습니다"],
        "es": ["Crear imagen", "Crear video", "En preparación", "Crear", "Creando…", "Listo", "No se pudo crear", "Guardar", "Compartir", "Crear de nuevo", "Editar", "Cuadrado", "Horizontal", "Vertical", "s", "Calidad", "créditos", "Gratis hasta 2 al día, luego 0,05 créditos cada una", "El video IA se cobra solo al completarse", "Crear en el dispositivo (gratis)", "Cerrar", "Contenido", "Inicia sesión para crear", "Video IA", "Guardado", "No se puede crear en parada de emergencia"],
        "fr": ["Créer une image", "Créer une vidéo", "En préparation", "Créer", "Création…", "Terminé", "Création impossible", "Enregistrer", "Partager", "Recréer", "Modifier", "Carré", "Paysage", "Portrait", "s", "Qualité", "crédits", "Gratuit jusqu'à 2 par jour, puis 0,05 crédit chacune", "La vidéo IA n'est facturée qu'à la fin", "Créer sur l'appareil (gratuit)", "Fermer", "Contenu", "Connectez-vous pour créer", "Vidéo IA", "Enregistré", "Création impossible en arrêt d'urgence"],
        "de": ["Bild erstellen", "Video erstellen", "In Vorbereitung", "Erstellen", "Wird erstellt…", "Fertig", "Erstellen fehlgeschlagen", "Speichern", "Teilen", "Nochmal erstellen", "Bearbeiten", "Quadratisch", "Querformat", "Hochformat", "Sek.", "Qualität", "Credits", "Bis zu 2 pro Tag kostenlos, danach 0,05 Credits pro Bild", "KI-Video wird nur bei Fertigstellung berechnet", "Auf dem Gerät erstellen (kostenlos)", "Schließen", "Inhalt", "Zum Erstellen anmelden", "KI-Video", "Gespeichert", "Bei Notstopp nicht möglich"],
        "pt": ["Criar imagem", "Criar vídeo", "Em preparação", "Criar", "Criando…", "Pronto", "Não foi possível criar", "Salvar", "Compartilhar", "Criar de novo", "Editar", "Quadrado", "Paisagem", "Retrato", "s", "Qualidade", "créditos", "Grátis até 2 por dia, depois 0,05 créditos cada", "O vídeo de IA só é cobrado ao concluir", "Criar no aparelho (grátis)", "Fechar", "Conteúdo", "Faça login para criar", "Vídeo de IA", "Salvo", "Não é possível criar na parada de emergência"],
        "ru": ["Создать изображение", "Создать видео", "Готовится", "Создать", "Создание…", "Готово", "Не удалось создать", "Сохранить", "Поделиться", "Создать снова", "Исправить", "Квадрат", "Горизонтально", "Вертикально", "сек", "Качество", "кредитов", "Бесплатно до 2 в день, далее 0,05 кредита за изображение", "ИИ-видео оплачивается только по завершении", "Создать на устройстве (бесплатно)", "Закрыть", "Содержание", "Для создания войдите", "ИИ-видео", "Сохранено", "Нельзя создать при аварийной остановке"],
        "ar": ["إنشاء صورة", "إنشاء فيديو", "قيد التحضير", "إنشاء", "جارٍ الإنشاء…", "اكتمل", "تعذر الإنشاء", "حفظ", "مشاركة", "إنشاء مرة أخرى", "تعديل", "مربع", "أفقي", "عمودي", "ثانية", "الجودة", "رصيد", "مجانًا حتى صورتين يوميًا، ثم 0.05 رصيد لكل صورة", "يُحتسب فيديو الذكاء الاصطناعي عند الاكتمال فقط", "الإنشاء على الجهاز (مجاني)", "إغلاق", "المحتوى", "سجّل الدخول للإنشاء", "فيديو ذكاء اصطناعي", "تم الحفظ", "لا يمكن الإنشاء أثناء الإيقاف الطارئ"],
        "hi": ["छवि बनाएँ", "वीडियो बनाएँ", "तैयारी में", "बनाएँ", "बन रहा है…", "तैयार है", "बन नहीं सका", "सहेजें", "साझा करें", "फिर से बनाएँ", "ठीक करें", "वर्ग", "क्षैतिज", "ऊर्ध्वाधर", "सेकंड", "गुणवत्ता", "क्रेडिट", "रोज़ 2 तक मुफ़्त, उसके बाद प्रति छवि 0.05 क्रेडिट", "AI वीडियो का शुल्क केवल पूरा होने पर लगता है", "डिवाइस पर बनाएँ (मुफ़्त)", "बंद करें", "सामग्री", "बनाने के लिए लॉग इन करें", "AI वीडियो", "सहेजा गया", "आपात रोक में नहीं बना सकते"],
        "id": ["Buat gambar", "Buat video", "Sedang disiapkan", "Buat", "Sedang membuat…", "Selesai", "Tidak dapat membuat", "Simpan", "Bagikan", "Buat lagi", "Perbaiki", "Persegi", "Lanskap", "Potret", "detik", "Kualitas", "kredit", "Gratis hingga 2 per hari, lalu 0,05 kredit per gambar", "Video AI hanya ditagih saat selesai", "Buat di perangkat (gratis)", "Tutup", "Isi", "Masuk untuk membuat", "Video AI", "Tersimpan", "Tidak bisa membuat saat berhenti darurat"],
        "vi": ["Tạo hình ảnh", "Tạo video", "Đang chuẩn bị", "Tạo", "Đang tạo…", "Hoàn thành", "Không tạo được", "Lưu", "Chia sẻ", "Tạo lại", "Sửa", "Vuông", "Ngang", "Dọc", "giây", "Chất lượng", "tín dụng", "Miễn phí tối đa 2 mỗi ngày, sau đó 0,05 tín dụng mỗi hình", "Video AI chỉ tính phí khi hoàn thành", "Tạo trên thiết bị (miễn phí)", "Đóng", "Nội dung", "Đăng nhập để tạo", "Video AI", "Đã lưu", "Không thể tạo khi dừng khẩn cấp"],
        "th": ["สร้างรูปภาพ", "สร้างวิดีโอ", "กำลังเตรียม", "สร้าง", "กำลังสร้าง…", "เสร็จแล้ว", "สร้างไม่ได้", "บันทึก", "แชร์", "สร้างอีกครั้ง", "แก้ไข", "สี่เหลี่ยมจัตุรัส", "แนวนอน", "แนวตั้ง", "วินาที", "คุณภาพ", "เครดิต", "ฟรีวันละ 2 รูป หลังจากนั้นรูปละ 0.05 เครดิต", "วิดีโอ AI คิดเงินเมื่อเสร็จเท่านั้น", "สร้างบนอุปกรณ์ (ฟรี)", "ปิด", "เนื้อหา", "เข้าสู่ระบบเพื่อสร้าง", "วิดีโอ AI", "บันทึกแล้ว", "สร้างไม่ได้ขณะหยุดฉุกเฉิน"],
        "tr": ["Görsel oluştur", "Video oluştur", "Hazırlanıyor", "Oluştur", "Oluşturuluyor…", "Tamamlandı", "Oluşturulamadı", "Kaydet", "Paylaş", "Yeniden oluştur", "Düzelt", "Kare", "Yatay", "Dikey", "sn", "Kalite", "kredi", "Günde 2 taneye kadar ücretsiz, sonra görsel başına 0,05 kredi", "AI video yalnızca tamamlanınca ücretlendirilir", "Cihazda oluştur (ücretsiz)", "Kapat", "İçerik", "Oluşturmak için giriş yapın", "AI video", "Kaydedildi", "Acil durdurmada oluşturulamaz"],
    ]

    static func label(_ index: Int,
                      lang: String = "ja") -> String {
        let rows = labels[lang] ?? labels["en"] ?? []
        return rows.indices.contains(index)
            ? rows[index] : ""
    }

    static func ratioLabel(_ ratio: Ratio,
                           lang: String = "ja") -> String {
        switch ratio {
        case .square: return label(11, lang: lang)
        case .landscape: return label(12, lang: lang)
        case .portrait: return label(13, lang: lang)
        }
    }

    /// Price line shown before creation, existing
    /// numbers only.
    static func priceLine(_ request: Request,
                          probe: Probe,
                          lang: String = "ja") -> String {
        switch request.kind {
        case .image:
            return label(17, lang: lang)
        case .video:
            let estimate = estimate(request, probe: probe)
                .map(formatCredits) ?? ""
            return "\(request.seconds)"
                + label(14, lang: lang)
                + " / \(request.resolution) / "
                + estimate + " " + label(16, lang: lang)
                + "。" + label(18, lang: lang)
        }
    }
}
