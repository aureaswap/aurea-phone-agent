// サービス入口 in-app (2026-12-26): points / EXP /
// check-in, Market & Works orders and sales, and
// affiliate revenue from the same live RPCs as the
// web (reward_me, reward_checkin, order_my_orders,
// affiliate_my_network / affiliate_my_shares /
// affiliate_dashboard_state / affiliate_my_clicks).
// Login required; every number is a real server
// value or an explicit 0件 / 未登録 / ログインが
// 必要です state. Check-in is claimable in-app.
// Dedicated PC and agent team stay 準備中: only an
// application into the shared service_applications
// intake is recorded (no contract, no charge,
// existing prices only).
import Foundation

enum AureaServiceHub {
    static let title = "サービス入口"
    static let preparing = "準備中"
    static let note =
        "ポイント・チェックイン・注文・売上・"
        + "アフィリエイト収益はログイン中のアカウントの"
        + "実データを表示します。専用PCと"
        + "エージェントチームは準備中で、申込の受付だけ"
        + "行います（契約・課金はしません）。"
    static let signInLine =
        "ログインが必要です。プロフィールのサインインから"
        + "入ると、ここに実データが表示されます。"
    static let notRegisteredLine =
        "Rewardsに未登録です。公式ページで登録すると、"
        + "ポイント・EXP・チェックインがここに表示されます。"
    static let checkinLabel = "チェックインを受け取る"
    static let checkinDoneToday =
        "今日のチェックインは受け取り済みです。"
    static let applyNote =
        "申込だけを受け付けます。契約・課金は行われません（準備中）。"
    static let applyOk =
        "申込を受け付けました。開始できるようになったら"
        + "ご案内します（準備中）。"
    static let applyFail =
        "申込を送れませんでした。通信を確認してもう一度どうぞ。"
    static let loadFail =
        "読み込めませんでした。通信を確認して"
        + "「再読み込み」を押してください。"

    /// 16言語ラベル（画面は既存画面と同じく日本語表示）。
    static let labels: [String: [String]] = [
        "en": ["Services", "Points & EXP", "Check-in",
               "Dedicated PC", "Agent team",
               "Market orders & sales",
               "Works orders & sales", "Affiliate revenue", "Auto affiliate plan"],
        "ja": ["サービス入口", "ポイント・EXP", "チェックイン",
               "専用PC", "エージェントチーム",
               "Market 注文・売上", "Works 注文・売上",
               "アフィリエイト収益", "自動アフィリエイトプラン"],
        "zh-cn": ["服务入口", "积分与EXP", "签到", "专用PC",
                  "智能体团队", "Market 订单与销售",
                  "Works 订单与销售", "联盟收益", "自动联盟计划"],
        "zh-tw": ["服務入口", "點數與EXP", "簽到", "專用PC",
                  "智能體團隊", "Market 訂單與銷售",
                  "Works 訂單與銷售", "聯盟收益", "自動聯盟計劃"],
        "ko": ["서비스 입구", "포인트·EXP", "체크인", "전용 PC",
               "에이전트 팀", "Market 주문·매출",
               "Works 주문·매출", "제휴 수익", "자동 제휴 플랜"],
        "es": ["Servicios", "Puntos y EXP", "Registro diario",
               "PC dedicado", "Equipo de agentes",
               "Pedidos y ventas de Market",
               "Pedidos y ventas de Works",
               "Ingresos de afiliado", "Plan de afiliación automática"],
        "fr": ["Services", "Points et EXP", "Pointage",
               "PC dédié", "Équipe d'agents",
               "Commandes et ventes Market",
               "Commandes et ventes Works",
               "Revenus d'affiliation", "Plan d'affiliation automatique"],
        "de": ["Dienste", "Punkte & EXP", "Check-in",
               "Dedizierter PC", "Agententeam",
               "Market-Bestellungen & Umsatz",
               "Works-Bestellungen & Umsatz",
               "Affiliate-Einnahmen", "Automatischer Affiliate-Plan"],
        "pt": ["Serviços", "Pontos e EXP", "Check-in",
               "PC dedicado", "Equipe de agentes",
               "Pedidos e vendas do Market",
               "Pedidos e vendas do Works",
               "Receita de afiliado", "Plano de afiliado automático"],
        "ru": ["Сервисы", "Очки и EXP", "Отметка",
               "Выделенный ПК", "Команда агентов",
               "Заказы и продажи Market",
               "Заказы и продажи Works",
               "Партнёрский доход", "План автоматического партнёрства"],
        "ar": ["الخدمات", "النقاط وEXP", "تسجيل الحضور",
               "حاسوب مخصص", "فريق الوكلاء",
               "طلبات ومبيعات Market",
               "طلبات ومبيعات Works", "أرباح الشراكة", "خطة الشراكة التلقائية"],
        "hi": ["सेवाएँ", "पॉइंट और EXP", "चेक-इन",
               "समर्पित PC", "एजेंट टीम",
               "Market ऑर्डर और बिक्री",
               "Works ऑर्डर और बिक्री", "एफिलिएट आय", "ऑटो एफिलिएट प्लान"],
        "id": ["Layanan", "Poin & EXP", "Check-in",
               "PC khusus", "Tim agen",
               "Pesanan & penjualan Market",
               "Pesanan & penjualan Works",
               "Pendapatan afiliasi", "Rencana afiliasi otomatis"],
        "vi": ["Dịch vụ", "Điểm & EXP", "Điểm danh",
               "PC riêng", "Đội ngũ agent",
               "Đơn hàng & doanh số Market",
               "Đơn hàng & doanh số Works",
               "Thu nhập liên kết", "Kế hoạch liên kết tự động"],
        "th": ["บริการ", "แต้มและ EXP", "เช็คอิน",
               "PC เฉพาะ", "ทีมเอเจนต์",
               "คำสั่งซื้อและยอดขาย Market",
               "คำสั่งซื้อและยอดขาย Works",
               "รายได้พันธมิตร", "แผนพันธมิตรอัตโนมัติ"],
        "tr": ["Hizmetler", "Puan ve EXP", "Giriş kaydı",
               "Özel PC", "Ajan ekibi",
               "Market sipariş ve satışları",
               "Works sipariş ve satışları",
               "Ortaklık geliri", "Otomatik ortaklık planı"],
    ]

    struct RewardsState: Equatable {
        var registered: Bool
        var points: Int?
        var level: Int?
        var totalXp: Int?
        var nextLevelXp: Int?
        var checkedInToday: Bool
    }

    static func rewardsLines(
        _ state: RewardsState?) -> [String] {
        guard let state else { return [loadFail] }
        guard state.registered else {
            return [notRegisteredLine]
        }
        var rows = ["ポイント残高: \(state.points ?? 0) pt"]
        if let level = state.level {
            rows.append("レベル: Lv \(level)"
                + (state.totalXp.map { "（\($0) EXP）" } ?? ""))
        }
        if let next = state.nextLevelXp,
           let total = state.totalXp,
           let level = state.level, level < 99 {
            rows.append(
                "次のレベルまであと \(max(next - total, 0)) EXP")
        }
        rows.append(state.checkedInToday
            ? checkinDoneToday
            : "今日のチェックインはまだです。")
        return rows
    }

    static func checkinResultLine(
        ok: Bool, message: String?,
        points: Int?, xp: Int?) -> String {
        if ok {
            var parts: [String] = []
            if let points, points > 0 {
                parts.append("+\(points) pt")
            }
            if let xp, xp > 0 { parts.append("+\(xp) EXP") }
            return "チェックインを受け取りました。"
                + (parts.isEmpty ? ""
                   : "（\(parts.joined(separator: " · "))）")
        }
        let text = (message ?? "").lowercased()
        if text.contains("already")
            || text.contains("checked")
            || text.contains("duplicate") {
            return checkinDoneToday
        }
        if text.contains("not_registered") {
            return notRegisteredLine
        }
        return "受け取れませんでした。通信を確認してもう一度どうぞ。"
    }

    struct OrderRow: Equatable {
        var listingId: String
        var title: String
        var price: Double
        var currency: String
        var status: String
        var createdAt: String
        var received: Bool
    }

    struct OrdersSummary: Equatable {
        var receivedCount: Int
        var placedCount: Int
        var completedReceived: Int
        var salesByCurrency: [String: Double]
        var rows: [OrderRow]
    }

    static func summarizeOrders(
        orders: [OrderRow],
        siteByListing: [String: String],
        site: String) -> OrdersSummary {
        let mine = orders.filter {
            siteByListing[$0.listingId] == site
        }
        let received = mine.filter(\.received)
        let completed = received.filter {
            $0.status == "completed"
        }
        var sales: [String: Double] = [:]
        for order in completed {
            sales[order.currency, default: 0] += order.price
        }
        return OrdersSummary(
            receivedCount: received.count,
            placedCount: mine.count { !$0.received },
            completedReceived: completed.count,
            salesByCurrency: sales,
            rows: Array(mine.prefix(10)))
    }

    static func amountText(
        _ amount: Double, _ currency: String) -> String {
        let rounded = (amount * 10000).rounded() / 10000
        let num = rounded == rounded.rounded()
            ? String(Int(rounded))
            : String(rounded)
        return currency.isEmpty ? num : "\(num) \(currency)"
    }

    static func statusLabel(_ status: String) -> String {
        switch status {
        case "placed": return "注文受付"
        case "accepted": return "受付済み"
        case "completed": return "完了"
        case "cancelled": return "キャンセル"
        case "expired": return "期限切れ"
        default: return status
        }
    }

    static func ordersLines(
        _ summary: OrdersSummary?) -> [String] {
        guard let summary else { return [loadFail] }
        var rows = [
            "受けた注文: \(summary.receivedCount)件"
                + "（完了 \(summary.completedReceived)件）",
            "出した注文: \(summary.placedCount)件",
        ]
        if summary.salesByCurrency.isEmpty {
            rows.append("売上（完了分）: 0")
        } else {
            rows.append("売上（完了分）: "
                + summary.salesByCurrency.keys.sorted()
                    .map {
                        amountText(
                            summary.salesByCurrency[$0] ?? 0, $0)
                    }
                    .joined(separator: " · "))
        }
        if summary.rows.isEmpty {
            rows.append("注文はまだありません（0件）。")
        } else {
            for order in summary.rows {
                rows.append(
                    "・\(order.title.isEmpty ? "（無題）" : order.title) "
                    + "\(amountText(order.price, order.currency))"
                    + " / \(statusLabel(order.status))"
                    + " / \(String(order.createdAt.prefix(10)))"
                    + (order.received
                       ? "（受けた注文）" : "（出した注文）"))
            }
        }
        return rows
    }

    struct AffiliateState: Equatable {
        var available: Bool
        var directCount: Int
        var totalCount: Int
        var recordedByCurrency: [String: Double]
        var paidByCurrency: [String: Double]
        var thisMonthByCurrency: [String: Double]
        var clicks: Int?
        var registrations: Int?
    }

    static func affiliateLines(
        _ state: AffiliateState?) -> [String] {
        guard let state else { return [loadFail] }
        guard state.available else {
            return ["アフィリエイトの実データはまだ表示できません。"
                + "ログインとウォレット連携の状態を確認してください。"]
        }
        func sumText(_ map: [String: Double]) -> String {
            map.isEmpty ? "0" : map.keys.sorted()
                .map { amountText(map[$0] ?? 0, $0) }
                .joined(separator: " / ")
        }
        var rows = [
            "直紹介: \(state.directCount)人"
                + "（全体 \(state.totalCount)人）",
            "記録済み収益: \(sumText(state.recordedByCurrency))",
            "支払い済み: \(sumText(state.paidByCurrency))",
            "今月: \(sumText(state.thisMonthByCurrency))",
        ]
        if let clicks = state.clicks {
            rows.append("クリック: \(clicks)件"
                + " / 登録: \(state.registrations ?? 0)件")
        }
        return rows
    }

    struct ApplyPlan: Equatable, Identifiable {
        var service: String
        var plan: String
        var label: String
        var line: String
        var id: String { service + "/" + plan }
    }

    static let dedicatedPcPlans: [ApplyPlan] = [
        ApplyPlan(
            service: "dedicated_pc", plan: "linux_min",
            label: "Linux最小 初期$49/月$29/10クレジット",
            line: "Linux最小：初期$49・月$29・毎月10クレジット"),
        ApplyPlan(
            service: "dedicated_pc", plan: "linux_standard",
            label: "Linux標準 初期$49/月$49/34クレジット",
            line: "Linux標準：初期$49・月$49・毎月34クレジット"),
        ApplyPlan(
            service: "dedicated_pc", plan: "windows_standard",
            label: "Windows標準 初期$99/月$99/100クレジット",
            line: "Windows標準：初期$99・月$99・毎月100クレジット"),
    ]

    static let agentTeamPlan = ApplyPlan(
        service: "agent_team", plan: "agent_team",
        label: "エージェントチーム 初期$4,980〜$24,800"
            + "＋月額$980〜$4,980",
        line: "初期$4,980〜$24,800＋月額$980〜$4,980")

    static func validApplyInput(
        name: String, email: String) -> Bool {
        let trimmed = name.trimmingCharacters(
            in: .whitespacesAndNewlines)
        return (1...80).contains(trimmed.count)
            && AureaAccountLogic.validEmail(email)
    }

    static func applyPayload(
        plan: ApplyPlan, name: String, email: String,
        notes: String) -> [String: Any] {
        [
            "service": plan.service,
            "plan": plan.plan,
            "plan_label": plan.label,
            "applicant_name": String(name.trimmingCharacters(
                in: .whitespacesAndNewlines).prefix(80)),
            "email": email.trimmingCharacters(
                in: .whitespacesAndNewlines),
            "notes": String(notes.trimmingCharacters(
                in: .whitespacesAndNewlines).prefix(1000)),
            "source": "aurea_dive_ios",
            "details": [
                "requested_via": "service_hub",
                "preparing": true,
            ],
        ]
    }
}

/// Live client for the service hub. Signed-in session
/// only; tokens are never logged or shown.
struct AureaServiceHubClient {
    var signedIn: Bool { AureaKeychain.signedIn }

    func rewardsState() async
        -> AureaServiceHub.RewardsState? {
        guard signedIn else { return nil }
        let json = await rpc("reward_me", [:])
        guard let status = json["http_status"] as? Int,
              (200...299).contains(status) else { return nil }
        let today = json["today"] as? [String: Any]
        return AureaServiceHub.RewardsState(
            registered: json["registered"] as? Bool ?? false,
            points: (json["points_balance"] as? NSNumber)?
                .intValue,
            level: (json["level"] as? NSNumber)?.intValue,
            totalXp: (json["total_xp"] as? NSNumber)?
                .intValue,
            nextLevelXp: (json["next_level_xp"] as? NSNumber)?
                .intValue,
            checkedInToday: today?["checkin"] as? Bool
                ?? false)
    }

    func claimCheckin() async -> String {
        guard signedIn else {
            return AureaServiceHub.signInLine
        }
        let json = await rpc("reward_checkin", [:])
        let status = json["http_status"] as? Int ?? 0
        let granted = json["granted"] as? [String: Any]
            ?? json
        return AureaServiceHub.checkinResultLine(
            ok: (200...299).contains(status),
            message: (json["message"] as? String)
                ?? (json["error"] as? String),
            points: (granted["points"] as? NSNumber)?
                .intValue
                ?? (granted["pt"] as? NSNumber)?.intValue,
            xp: (granted["xp"] as? NSNumber)?.intValue
                ?? (granted["exp"] as? NSNumber)?.intValue)
    }

    func ordersSummary(site: String) async
        -> AureaServiceHub.OrdersSummary? {
        guard signedIn else { return nil }
        let json = await rpc("order_my_orders", [:])
        guard let status = json["http_status"] as? Int,
              (200...299).contains(status) else { return nil }
        var orders: [AureaServiceHub.OrderRow] = []
        func addAll(_ key: String, received: Bool) {
            for row in json[key] as? [[String: Any]] ?? [] {
                orders.append(AureaServiceHub.OrderRow(
                    listingId: row["listing_id"] as? String
                        ?? "",
                    title: row["listing_title"] as? String
                        ?? "",
                    price: (row["price"] as? NSNumber)?
                        .doubleValue ?? 0,
                    currency: row["currency"] as? String ?? "",
                    status: row["status"] as? String ?? "",
                    createdAt: row["created_at"] as? String
                        ?? "",
                    received: received))
            }
        }
        addAll("received", received: true)
        addAll("placed", received: false)
        let ids = Array(Set(orders.map(\.listingId)
            .filter { !$0.isEmpty }))
        var siteByListing: [String: String] = [:]
        if !ids.isEmpty,
           let rows = await getListings(ids: ids) {
            for row in rows {
                if let id = row["id"] as? String,
                   let siteValue = row["site"] as? String {
                    siteByListing[id] = siteValue
                }
            }
        }
        return AureaServiceHub.summarizeOrders(
            orders: orders,
            siteByListing: siteByListing, site: site)
    }

    func affiliateState() async
        -> AureaServiceHub.AffiliateState? {
        guard signedIn else { return nil }
        let net = await rpc("affiliate_my_network", [:])
        let shares = await rpc("affiliate_my_shares", [:])
        let dash = await rpc("affiliate_dashboard_state", [:])
        let clicks = await rpc("affiliate_my_clicks", [:])
        let available = (net["available"] as? Bool ?? false)
            || (shares["available"] as? Bool ?? false)
            || (dash["available"] as? Bool ?? false)
        var direct = 0
        var total = 0
        for row in net["levels"] as? [[String: Any]] ?? [] {
            let count = (row["count"] as? NSNumber)?
                .intValue ?? 0
            total += count
            if (row["level"] as? NSNumber)?.intValue == 1 {
                direct = count
            }
        }
        var recorded: [String: Double] = [:]
        var paid: [String: Double] = [:]
        for row in shares["rows"] as? [[String: Any]] ?? [] {
            let currency = row["currency"] as? String ?? ""
            let amount = (row["amount"] as? NSNumber)?
                .doubleValue ?? 0
            if row["status"] as? String == "paid" {
                paid[currency, default: 0] += amount
            } else {
                recorded[currency, default: 0] += amount
            }
        }
        var thisMonth: [String: Double] = [:]
        if let month = dash["this_month"] as? [String: Any] {
            for (currency, value) in month {
                thisMonth[currency] =
                    (value as? NSNumber)?.doubleValue ?? 0
            }
        }
        let clicksOk = clicks["available"] as? Bool ?? false
        return AureaServiceHub.AffiliateState(
            available: available,
            directCount: direct,
            totalCount: total,
            recordedByCurrency: recorded,
            paidByCurrency: paid,
            thisMonthByCurrency: thisMonth,
            clicks: clicksOk
                ? (clicks["clicks"] as? NSNumber)?.intValue ?? 0
                : nil,
            registrations: clicksOk
                ? (clicks["registrations"] as? NSNumber)?
                    .intValue ?? 0
                : nil)
    }

    func apply(
        plan: AureaServiceHub.ApplyPlan, name: String,
        email: String, notes: String) async -> Bool {
        guard AureaServiceHub.validApplyInput(
            name: name, email: email) else { return false }
        let reply = await post(
            path: "/rest/v1/service_applications",
            body: AureaServiceHub.applyPayload(
                plan: plan, name: name, email: email,
                notes: notes),
            preferMinimal: true)
        let status = reply["http_status"] as? Int ?? 0
        return (200...299).contains(status)
    }

    private func rpc(
        _ name: String, _ body: [String: Any])
        async -> [String: Any] {
        await post(
            path: "/rest/v1/rpc/\(name)", body: body,
            preferMinimal: false)
    }

    private func post(
        path: String, body: [String: Any],
        preferMinimal: Bool) async -> [String: Any] {
        guard let url = URL(
            string: AureaAccountClient.supabaseURL + path),
              let data = try? JSONSerialization.data(
                withJSONObject: body) else {
            return ["ok": false, "error": "bad_request",
                    "http_status": 0]
        }
        var request = URLRequest(
            url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json",
                         forHTTPHeaderField: "Content-Type")
        request.setValue(AureaAccountClient.anonKey,
                         forHTTPHeaderField: "apikey")
        request.setValue(
            "Bearer " + (AureaKeychain.jwt.isEmpty
                ? AureaAccountClient.anonKey
                : AureaKeychain.jwt),
            forHTTPHeaderField: "Authorization")
        if preferMinimal {
            request.setValue("return=minimal",
                             forHTTPHeaderField: "Prefer")
        }
        request.httpBody = data
        do {
            let (responseData, response) =
                try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            var json = (try? JSONSerialization.jsonObject(
                with: responseData)) as? [String: Any]
                ?? ["ok": false]
            if json["http_status"] == nil {
                json["http_status"] = code
            }
            return json
        } catch {
            return ["ok": false, "error": "network",
                    "http_status": 0]
        }
    }

    private func getListings(ids: [String]) async
        -> [[String: Any]]? {
        let path = "/rest/v1/listings?select=id,site&id=in.("
            + ids.joined(separator: ",") + ")"
        guard let url = URL(
            string: AureaAccountClient.supabaseURL + path)
        else { return nil }
        var request = URLRequest(
            url: url, timeoutInterval: 30)
        request.setValue(AureaAccountClient.anonKey,
                         forHTTPHeaderField: "apikey")
        request.setValue(
            "Bearer " + (AureaKeychain.jwt.isEmpty
                ? AureaAccountClient.anonKey
                : AureaKeychain.jwt),
            forHTTPHeaderField: "Authorization")
        do {
            let (data, response) =
                try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            guard (200...299).contains(code) else {
                return nil
            }
            return (try? JSONSerialization.jsonObject(
                with: data)) as? [[String: Any]]
        } catch {
            return nil
        }
    }
}
