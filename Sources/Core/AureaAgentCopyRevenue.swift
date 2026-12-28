import Foundation

/// Agent copy revenue (2026-12-26, 準備中): publish an agent, others
/// copy it, real paid revenue is shared with the creator and the
/// copy lineage. All rates below are PROPOSALS, not final. Only real
/// paid events split; free credits and self-dealing earn nothing.
/// No real payout happens in the app yet.
enum AureaAgentCopyRevenue {
    // Proposal rates (operator decision required, not final).
    static let platformBps = 3000        // 30% proposal
    static let directCreatorBps = 5000   // 50% proposal
    static let lineagePoolBps = 2000     // 20% proposal, max 5, halving
    static let lineageMaxDepth = 5
    static let holdDays = 30             // proposal
    static let minPayoutCredits = 10     // proposal

    // MARK: - Sheet display (2026-12-27)
    // Measured live 2026-12-27: /api/preparing/status
    // (200) has no copy-revenue key and no dedicated
    // copy-revenue endpoint was found; the nearest
    // receiver, /api/agent-creator-rebate/status, is a
    // different scheme and also preparing with
    // granted_by_this_api: false. Rates below stay
    // proposals until the operator decides, so the
    // sheet only explains and simulates — publishing,
    // copying and payout do not execute yet.
    static let title = "コピー収益分配"
    static let preparing = "準備中"
    static let note =
        "エージェントを公開し、他の人がコピーして"
        + "有料で使われたときに、その実売上を作成者と"
        + "コピー元へ分配する仕組みです。分配率は"
        + "まだ提案段階で未確定です。無料クレジットや"
        + "自分自身の利用では分配は発生しません。"
    static let proposalNote =
        "下の数字はすべて提案です。確定した料率では"
        + "ありません。試算しても残高には入りません。"

    static var proposalLines: [String] {
        [
            "プラットフォーム: \(platformBps / 100)%（提案）",
            "直接の作成者: \(directCreatorBps / 100)%（提案）",
            "コピー元への分配プール: "
                + "\(lineagePoolBps / 100)%（提案・最大"
                + "\(lineageMaxDepth)世代）",
            "保留期間: \(holdDays)日（提案）",
            "最低受け取り額: \(minPayoutCredits)"
                + "クレジット（提案）",
        ]
    }

    /// Simulation input guard: whole credits only,
    /// bounded so the split math cannot overflow.
    static func normalizedGross(_ raw: String) -> Int? {
        let trimmed = raw.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard let value = Int(trimmed),
              (0...1_000_000).contains(value) else {
            return nil
        }
        return value
    }

    /// One-creator simulation (no lineage): the same
    /// split() the real payout would use, labelled as
    /// a trial calculation by the sheet.
    static func simulate(grossCredits: Int) -> Split {
        let agent = Agent(
            agentId: "simulation-agent",
            creatorId: "simulation-creator",
            published: true)
        return split(
            agent: agent, agents: [:],
            payerId: "simulation-payer",
            grossCredits: grossCredits)
    }

    static func reasonText(_ reason: String) -> String {
        switch reason {
        case "ok":
            return "実売上があった場合の試算です。"
        case "no_real_revenue":
            return "分配できる実売上がありません。"
        case "self_dealing":
            return "自分自身の利用では作成者分配は"
                + "発生しません。"
        case "not_published":
            return "公開されていないエージェントは"
                + "コピーできません。"
        case "own_agent":
            return "自分のエージェントはコピー対象外です。"
        case "copy_not_allowed":
            return "作成者がコピーを許可していません。"
        case "creator_approval_needed":
            return "作成者の承認が必要です。"
        default:
            return "準備中です。"
        }
    }

    struct Agent {
        let agentId: String
        let creatorId: String
        var parentAgentId: String? = nil
        var copyPolicy: String = "allow" // allow | ask | no
        var published: Bool = false
    }

    struct Split {
        let platform: Int
        let payouts: [String: Int]
        let distributable: Int
        let reason: String
    }

    static func lineage(_ agent: Agent,
                        agents: [String: Agent]) -> [Agent] {
        var out: [Agent] = []
        var seen: Set<String> = [agent.agentId]
        var cur = agent
        while let pid = cur.parentAgentId, out.count < lineageMaxDepth {
            guard let parent = agents[pid],
                  seen.insert(parent.agentId).inserted else { break }
            out.append(parent)
            cur = parent
        }
        return out
    }

    static func split(agent: Agent, agents: [String: Agent],
                      payerId: String, grossCredits: Int,
                      refundedCredits: Int = 0,
                      paymentFeeCredits: Int = 0,
                      paid: Bool = true) -> Split {
        let distributable = grossCredits - refundedCredits - paymentFeeCredits
        guard paid, distributable > 0 else {
            return Split(platform: 0, payouts: [:],
                         distributable: 0, reason: "no_real_revenue")
        }
        let selfDealing = payerId == agent.creatorId
        var platform = distributable * platformBps / 10000
        let direct = selfDealing
            ? 0 : distributable * directCreatorBps / 10000
        let pool = distributable * lineagePoolBps / 10000
        var payouts: [String: Int] = [:]
        if direct > 0 { payouts[agent.creatorId] = direct }
        let ancestors = lineage(agent, agents: agents).filter {
            $0.creatorId != payerId && $0.creatorId != agent.creatorId
        }
        var remaining = pool
        for (i, anc) in ancestors.enumerated() {
            let share = i < ancestors.count - 1
                ? min(pool / (1 << (i + 1)), remaining) : remaining
            if share > 0 {
                payouts[anc.creatorId, default: 0] += share
                remaining -= share
            }
        }
        platform += distributable - platform
            - payouts.values.reduce(0, +)
        return Split(platform: platform, payouts: payouts,
                     distributable: distributable,
                     reason: selfDealing ? "self_dealing" : "ok")
    }

    static func canCopy(_ agent: Agent, copierId: String,
                        approved: Bool = false) -> (Bool, String) {
        if !agent.published { return (false, "not_published") }
        if copierId == agent.creatorId { return (false, "own_agent") }
        if agent.copyPolicy == "no" { return (false, "copy_not_allowed") }
        if agent.copyPolicy == "ask", !approved {
            return (false, "creator_approval_needed")
        }
        return (true, "ok")
    }

    static let labels: [String: String] = [
        "en": "Copy an agent, creators share the revenue (in preparation)",
        "ja": "エージェントをコピーすると作成者にも分配（準備中）",
        "ko": "에이전트 복사 시 제작자 분배 (준비 중)",
        "zh-cn": "复制智能体，创作者分享收益（准备中）",
        "zh-tw": "複製代理，創作者分享收益（準備中）",
        "es": "Copia un agente, los creadores comparten (en preparación)",
        "pt": "Copie um agente, criadores compartilham (em preparação)",
        "fr": "Copiez un agent, les créateurs partagent (en préparation)",
        "de": "Agent kopieren, Ersteller teilen (in Vorbereitung)",
        "ru": "Копия агента, создатели делят доход (в подготовке)",
        "ar": "انسخ وكيلًا ويشارك المبدعون (قيد التحضير)",
        "hi": "एजेंट कॉपी, निर्माता आय साझा (तैयारी में)",
        "id": "Salin agen, kreator berbagi (dalam persiapan)",
        "th": "คัดลอกเอเจนต์ ผู้สร้างร่วมแบ่ง (กำลังเตรียมการ)",
        "vi": "Sao chép tác nhân, người tạo chia sẻ (đang chuẩn bị)",
        "tr": "Ajanı kopyala, oluşturucular paylaşır (hazırlanıyor)",
    ]
}
