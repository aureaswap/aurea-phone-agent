// みんなのGPU貸し借り市場 (2026-12-26): a peer-to-peer
// market where users lend their own GPU PC to other
// users — not a resold third-party cloud. The market
// is the main surface: provider listings, rent
// applications, per-job provider approval, isolated
// execution, payout split and reviews / track record.
// Dedicated-PC and cloud-Windows plans are auxiliary
// options only.
//
// In preparation: no real machine, job, review or
// payment is wired, and real counts stay 0. Other
// users' code is never run directly — approved job
// kinds inside a sandbox only, per-job provider
// approval, emergency stop first. Rates are a
// proposal only (provider 70 / platform 30). No
// earnings are promised or guaranteed.
import Foundation

enum AureaGpuSharing {
    static let label = "みんなのGPU貸し借り市場"
    static let preparing = "準備中"
    static let note =
        "ユーザー同士でGPUパソコンを貸し借りする市場です。" +
        "提供者一覧から借りる申込をして、提供者がジョブごとに承認し、" +
        "隔離実行のあと分配（提案）とレビュー・実績表示につながります。" +
        "実数は提供者0人・ジョブ0件・レビュー0件で、すべて準備中です。" +
        "収益の約束・保証はありません。"
    static let sampleLabel =
        "サンプル表示（実在の提供者・申込・レビューではありません）"
    static let auxiliaryNote =
        "専用PC・クラウドWindowsは、市場で借りられない時の補助の選択肢です" +
        "（準備中）。主役はユーザー同士の貸し借りです。"
    static let realProviders = 0
    static let realJobs = 0
    static let realReviews = 0
    static let proposedProviderShare = 0.70
    static let allowedKinds: Set<String> = [
        "image_gen", "video_gen", "llm_inference",
        "embedding", "render", "training_small",
    ]

    struct Section: Equatable {
        let id: String
        let name: String
        let detail: String
    }

    /// Market flow, in the order a user moves through it.
    static let sections: [Section] = [
        Section(id: "providers", name: "提供者一覧",
                detail: "貸せるGPU・空き時間・レビュー・実績を見て選ぶ（準備中）"),
        Section(id: "apply", name: "借りる申込",
                detail: "ジョブの種類と時間を選んで申し込む（準備中）"),
        Section(id: "approval", name: "提供者の承認",
                detail: "提供者がジョブごとに許可する／しないを選ぶ（準備中）"),
        Section(id: "isolated_run", name: "隔離実行",
                detail: "許可された種類だけを隔離の中で実行する（準備中）"),
        Section(id: "payout", name: "分配",
                detail: "実際に支払われた分から提供者へ分配する（料率は提案・準備中）"),
        Section(id: "reviews", name: "レビュー・実績",
                detail: "完了したジョブの評価と実績だけを表示する（準備中）"),
    ]

    /// Auxiliary options, never the headline.
    static let auxiliary = ["専用PC（補助）", "クラウドWindows（補助）"]

    enum Gate: Equatable {
        case blockedEmergencyStop, blockedKind
        case blockedIsolation, blockedSelfDealing
        case waitingProviderApproval, readyPreparing
    }

    static func gate(
        kind: String, sandbox: Bool,
        networkEgress: Bool, secretsPresent: Bool,
        selfDealing: Bool, providerApproved: Bool,
        emergencyStopped: Bool
    ) -> Gate {
        if emergencyStopped { return .blockedEmergencyStop }
        if !allowedKinds.contains(kind) { return .blockedKind }
        if !sandbox || networkEgress || secretsPresent {
            return .blockedIsolation
        }
        if selfDealing { return .blockedSelfDealing }
        if !providerApproved { return .waitingProviderApproval }
        return .readyPreparing
    }

    /// Proposal only; real paid usage after refunds.
    static func providerPayout(
        paidCredits: Double, refundedCredits: Double,
        selfDealing: Bool
    ) -> Double {
        if selfDealing { return 0 }
        return max(0, paidCredits - refundedCredits)
            * proposedProviderShare
    }

    // ---- Reviews / track record (design, 準備中) ----
    // Only reviews from completed jobs by other users
    // count. Self-reviews and invalid ratings are
    // excluded so a provider cannot inflate a record.
    struct Review: Equatable {
        let renterId: String
        let providerId: String
        let rating: Int // 1...5
        let jobCompleted: Bool
    }

    struct TrackRecord: Equatable {
        let completedJobs: Int
        let reviewCount: Int
        let averageRating: Double? // nil when no reviews

        var line: String {
            if reviewCount == 0 {
                return "完了ジョブ\(completedJobs)件・レビュー0件" +
                    "（実績はまだありません・準備中）"
            }
            return "完了ジョブ\(completedJobs)件・レビュー" +
                "\(reviewCount)件・平均" +
                String(format: "%.1f", averageRating ?? 0)
        }
    }

    static func trackRecord(
        providerId: String,
        completedJobsByRenter: [String],
        reviews: [Review]
    ) -> TrackRecord {
        let counted = reviews.filter {
            $0.providerId == providerId &&
                $0.renterId != providerId &&
                $0.jobCompleted && (1...5).contains($0.rating)
        }
        // Completed jobs rented from oneself never count.
        let completed = completedJobsByRenter.filter {
            $0 != providerId
        }.count
        return TrackRecord(
            completedJobs: completed,
            reviewCount: counted.count,
            averageRating: counted.isEmpty ? nil
                : Double(counted.map(\.rating).reduce(0, +))
                    / Double(counted.count))
    }

    /// Real record today: everything is honestly zero.
    static let realTrackRecord = TrackRecord(
        completedJobs: 0, reviewCount: 0, averageRating: nil)

    // ---- Application flow: apply -> approval ----
    enum ApplicationState: Equatable {
        case waitingApproval, approvedPreparing
        case declined, blocked

        var label: String {
            switch self {
            case .waitingApproval: return "承認待ち"
            case .approvedPreparing:
                return "承認済み（準備中・実行しません）"
            case .declined: return "見送り"
            case .blocked: return "申込できません"
            }
        }
    }

    /// One rent application. Approval never executes:
    /// the best state is approvedPreparing. A provider
    /// cannot apply to themselves, and the emergency
    /// stop blocks both applying and approving.
    static func applicationState(
        renterId: String,
        providerId: String,
        kind: String,
        providerDecision: Bool?, // nil = not decided
        emergencyStopped: Bool
    ) -> ApplicationState {
        if emergencyStopped { return .blocked }
        if renterId == providerId { return .blocked }
        if !allowedKinds.contains(kind) { return .blocked }
        guard let decision = providerDecision else {
            return .waitingApproval
        }
        return decision ? .approvedPreparing : .declined
    }

    // ---- Provider-set hourly pricing (2026-12-26) ----
    // Providers set their own price per hour in credits
    // (1 credit = 1 USD equivalent). Guidance ranges by
    // VRAM are a proposal only: real listings today are
    // 0, so they are not market rates, and a price
    // outside the range is allowed. Specs stay linked
    // to the price in one listing value.
    struct Listing: Equatable {
        let gpu: String
        let vramGb: Int
        let ramGb: Int
        let cpu: String
        let os: String
        let network: String
        let hoursPerDay: Int
        let benchmarkVerified: Bool
        let pricePerHour: Double // credits, provider-set

        var specsLine: String {
            "\(gpu) · \(vramGb)GB VRAM · \(ramGb)GB RAM · " +
            "\(cpu) · \(os) · \(network) · \(hoursPerDay)h · " +
            (benchmarkVerified ? "検証済み" : "スペック未検証")
        }
    }

    /// Proposal-only guidance (min, max) credits/hour.
    static func priceGuidance(vramGb: Int) -> (Double, Double) {
        switch vramGb {
        case ...8: return (0.05, 0.30)
        case ...12: return (0.10, 0.60)
        case ...24: return (0.25, 1.20)
        default: return (0.50, 2.50)
        }
    }

    /// Valid provider price: 0.01...10 credits/hour.
    static func validPrice(_ price: Double) -> Bool {
        price.isFinite && price >= 0.01 && price <= 10
    }

    static func outsideGuidance(
        price: Double, vramGb: Int
    ) -> Bool {
        let g = priceGuidance(vramGb: vramGb)
        return price < g.0 || price > g.1
    }

    /// Renter estimate. Provider share uses the 70%
    /// proposal; nil for invalid price or hours.
    static func estimate(
        pricePerHour: Double, hours: Double
    ) -> (total: Double, provider: Double)? {
        guard validPrice(pricePerHour), hours.isFinite,
              hours > 0, hours <= 720 else { return nil }
        let total = (pricePerHour * hours * 100).rounded() / 100
        return (total,
                (total * proposedProviderShare * 100).rounded() / 100)
    }

    enum ListingSort { case priceAsc, priceDesc, vramDesc }

    static func sortFilter(
        _ rows: [Listing], sort: ListingSort,
        minVramGb: Int, verifiedOnly: Bool
    ) -> [Listing] {
        rows.filter {
            $0.vramGb >= minVramGb &&
                (!verifiedOnly || $0.benchmarkVerified)
        }.sorted {
            switch sort {
            case .priceAsc: return $0.pricePerHour < $1.pricePerHour
            case .priceDesc: return $0.pricePerHour > $1.pricePerHour
            case .vramDesc: return $0.vramGb > $1.vramGb
            }
        }
    }

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["GPU lending market", "Providers", "Apply to rent", "Provider approval", "Isolated run", "Payout split", "Reviews & track record"],
        "ja": ["みんなのGPU貸し借り市場", "提供者一覧", "借りる申込", "提供者の承認", "隔離実行", "分配", "レビュー・実績"],
        "zh-cn": ["GPU互借市场", "提供者列表", "申请租用", "提供者批准", "隔离运行", "分成", "评价与实绩"],
        "zh-tw": ["GPU互借市場", "提供者列表", "申請租用", "提供者批准", "隔離執行", "分成", "評價與實績"],
        "ko": ["GPU 대여 시장", "제공자 목록", "대여 신청", "제공자 승인", "격리 실행", "분배", "리뷰·실적"],
        "es": ["Mercado de alquiler de GPU", "Proveedores", "Solicitar alquiler", "Aprobación del proveedor", "Ejecución aislada", "Reparto", "Reseñas y historial"],
        "fr": ["Marché de location GPU", "Fournisseurs", "Demander une location", "Approbation du fournisseur", "Exécution isolée", "Répartition", "Avis et historique"],
        "de": ["GPU-Verleihmarkt", "Anbieter", "Miete beantragen", "Anbieterfreigabe", "Isolierte Ausführung", "Auszahlungsaufteilung", "Bewertungen & Bilanz"],
        "pt": ["Mercado de aluguel de GPU", "Provedores", "Solicitar aluguel", "Aprovação do provedor", "Execução isolada", "Divisão do pagamento", "Avaliações e histórico"],
        "ru": ["Рынок аренды GPU", "Поставщики", "Заявка на аренду", "Одобрение поставщика", "Изолированный запуск", "Распределение", "Отзывы и история"],
        "ar": ["سوق تأجير GPU", "المزودون", "طلب الاستئجار", "موافقة المزود", "تشغيل معزول", "تقسيم العائد", "التقييمات والسجل"],
        "hi": ["GPU किराया बाज़ार", "प्रदाता सूची", "किराए के लिए आवेदन", "प्रदाता की मंज़ूरी", "अलग-थलग संचालन", "भुगतान बँटवारा", "समीक्षा और रिकॉर्ड"],
        "id": ["Pasar sewa GPU", "Daftar penyedia", "Ajukan sewa", "Persetujuan penyedia", "Eksekusi terisolasi", "Pembagian hasil", "Ulasan & rekam jejak"],
        "vi": ["Chợ cho thuê GPU", "Danh sách nhà cung cấp", "Đăng ký thuê", "Nhà cung cấp phê duyệt", "Chạy cách ly", "Chia doanh thu", "Đánh giá & thành tích"],
        "th": ["ตลาดเช่า GPU", "รายชื่อผู้ให้บริการ", "สมัครเช่า", "ผู้ให้บริการอนุมัติ", "รันแบบแยกส่วน", "แบ่งรายได้", "รีวิวและผลงาน"],
        "tr": ["GPU kiralama pazarı", "Sağlayıcılar", "Kiralama başvurusu", "Sağlayıcı onayı", "İzole çalıştırma", "Ödeme paylaşımı", "Yorumlar ve geçmiş"],
    ]

    // Terms shown to both sides (2026-12-26). Planned shape
    // while in preparation; split/hold are proposals only.
    static let termsProviderTitle = "提供者の条件"
    static let termsProvider: [String] = [
        "自分の利用が常に優先。貸し出しで自分のパソコンを乗っ取られない",
        "緊急停止で受付も実行中ジョブもいつでも即止まる",
        "ジョブは1件ずつ承認。申込は断ることもできる",
        "提供できる時間と1時間あたりのレンタル料は自分で設定",
        "スペックは正直に載せる。実機ベンチマーク確認まで未検証表示",
        "承認した時間はオンラインに保ち、止める時は早めに知らせる",
    ]
    static let termsRenterTitle = "借りる人の条件"
    static let termsRenter: [String] = [
        "承認済みの種類だけ：画像・動画・推論・埋め込み・レンダリング・小さな学習",
        "隔離実行だけ。シェル・任意コード・マイニング・提供者ファイルへのアクセス禁止",
        "秘密情報・パスワード・キー・他人の個人情報を持ち込まない",
        "提供者が承認するまで課金も開始もなし。申込は承認待ち",
        "開始前はキャンセル可。提供者が止めた未使用分は返金対象の予定",
        "外部通信は既定で遮断。開いたインターネットが必要なジョブは不可",
    ]
    static let termsSharedTitle = "共通の条件"
    static let termsShared: [String] = [
        "分配は提案のみ：返金後の実支払いの提供者70％・プラットフォーム30％、未確定",
        "保留は提案：30日後にクレジット支払い。無料クレジット・自分借りは対象外",
        "支払い開始前に税務確認が必要。収益は課税所得になる場合がある",
        "トラブルはジョブ記録で扱う。条件違反アカウントは停止の場合あり",
        "今の実数は提供者0人・ジョブ0件・収益0。収益の約束はしない",
    ]
}
