// AUREA Dive build 77: today summary / approval inbox
// / help / service entrances sheet. Real on-device
// values only; unconnected items stay 準備中. Permit
// and deny use the same engine gate as the approval
// card. Weekly free quota, profile/name and official
// SNS are parallel-track items and are not duplicated.
#if !LAB_PAD
import SwiftUI

enum AureaAllInOneSection: String, Identifiable {
    case today, approvals, help, services
    var id: String { rawValue }
    var title: String {
        switch self {
        case .today: return AureaTodaySummary.title
        case .approvals: return AureaApprovalInbox.title
        case .help: return AureaHelpGuide.title
        case .services: return AureaServiceEntrances.title
        }
    }
}

struct AureaAllInOneView: View {
    @ObservedObject var engine: AureaAgentEngine
    @ObservedObject private var safety = AureaSafety.shared
    @ObservedObject private var prefs =
        AureaPhonePreferences.shared
    let initial: AureaAllInOneSection
    var close: () -> Void
    @Environment(\.openURL) private var openURL
    // Build 79: remaining weekly free percent, only
    // from a real RPC reply (nil stays 準備中 line).
    @State private var freeQuotaPercent: Int? = nil
    @State private var showServiceHub = false
    @State private var showAppStore = false
    // Bumped after the calendar connect answer so the
    // morning lines re-read today's plans.
    @State private var calendarTick = 0

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    todaySection.id(AureaAllInOneSection.today)
                    approvalsSection
                        .id(AureaAllInOneSection.approvals)
                    helpSection.id(AureaAllInOneSection.help)
                    servicesSection
                        .id(AureaAllInOneSection.services)
                    Button("閉じる") { close() }
                        .frame(maxWidth: .infinity,
                               minHeight: 44)
                        .foregroundStyle(Theme.ink2)
                }
                .padding(20)
            }
            .onAppear {
                proxy.scrollTo(initial, anchor: .top)
            }
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("all-in-one-sheet")
        .task {
            freeQuotaPercent = await AureaAccountClient()
                .weeklyFreeState().remainingPct
        }
        .sheet(isPresented: $showServiceHub) {
            AureaServiceHubView(
                emergencyStopped: safety.emergencyStopped,
                close: { showServiceHub = false })
        }
        .sheet(isPresented: $showAppStore) {
            AureaOfficialAppStoreView(
                emergencyStopped: safety.emergencyStopped,
                close: { showAppStore = false })
        }
    }

    private func heading(_ text: String,
                         icon: String,
                         preparing: Bool = false)
        -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Aurea.gold)
            Text(text).font(.headline)
                .foregroundStyle(Theme.ink)
            if preparing {
                Text("準備中")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Aurea.gold.opacity(0.25),
                                in: Capsule())
                    .foregroundStyle(Theme.ink)
            }
        }
    }

    /// 朝のまとめ等12件 (2026-12-26): real on-device
    /// values only (notice unread + approvals = 2/6).
    /// Plans / weather / mail stay 準備中.
    private var morningLines: [String] {
        _ = calendarTick
        let input = AureaMorningHelpers.localInput(
            noticesUnread: AureaNoticeInbox
                .unreadCount(prefs.notices),
            approvalWaiting:
                engine.pendingApproval == nil ? 0 : 1,
            plans: AureaCalendarToday.todayPlans())
        return [AureaMorningHelpers.statusLine(input)]
            + AureaMorningHelpers.morningLines(input)
            + AureaMorningHelpers.catalogLines()
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaTodaySummary.title,
                    icon: "sun.max")
            ForEach(AureaTodaySummary.lines(
                unreadNotices: AureaNoticeInbox
                    .unreadCount(prefs.notices),
                pendingApprovals:
                    engine.pendingApproval == nil ? 0 : 1,
                todayWorkCount: AureaTodaySummary
                    .todayCount(
                        timestamps: prefs.workLog
                            .map(\.at),
                        now: Date()),
                emergencyStopped: safety.emergencyStopped,
                freeQuotaPercent: freeQuotaPercent)
                + morningLines,
                    id: \.self) { line in
                Text(line).font(.subheadline)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
            }
            if !AureaCalendarToday.hasAccess {
                Button("カレンダーをつなぐ"
                       + "（朝のまとめ・準備中）") {
                    AureaCalendarToday.requestAccess { _ in
                        calendarTick += 1
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .accessibilityIdentifier(
                    "calendar-connect")
            }
        }
        .accessibilityIdentifier("today-summary")
    }

    private var approvalsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaApprovalInbox.title,
                    icon: "checkmark.shield")
            Text(AureaApprovalInbox.countLine(
                pending: engine.pendingApproval == nil
                    ? 0 : 1))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
            if let pending = engine.pendingApproval {
                Text(pending.label)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                Text("種類: \(pending.category)")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                HStack(spacing: 12) {
                    Button(AureaApprovalInbox.denyLabel) {
                        engine.answerApproval(
                            id: pending.id, false)
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .foregroundStyle(Theme.stop)
                    .accessibilityIdentifier(
                        "approval-inbox-deny")
                    Button(AureaApprovalInbox.permitLabel) {
                        engine.answerApproval(
                            id: pending.id, true)
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .buttonStyle(
                        InstrumentKey(fill: Theme.hero))
                    .font(.subheadline.bold())
                    .accessibilityIdentifier(
                        "approval-inbox-permit")
                }
            } else {
                Text(AureaApprovalInbox.emptyMessage)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            Text(AureaApprovalInbox.pcNote)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .accessibilityIdentifier("approval-inbox")
    }

    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaHelpGuide.title,
                    icon: "questionmark.circle")
            ForEach(AureaHelpGuide.sections,
                    id: \.heading) { section in
                VStack(alignment: .leading, spacing: 4) {
                    Text(section.heading)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.ink)
                    Text(section.body)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
            }
        }
        .accessibilityIdentifier("help-guide")
    }

    private var servicesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaServiceEntrances.title,
                    icon: "square.grid.2x2")
            Button("サービス入口を開く") {
                showServiceHub = true
            }
            .font(.subheadline.bold())
            .frame(maxWidth: .infinity, minHeight: 48)
            .buttonStyle(InstrumentKey(fill: Aurea.gold))
            .accessibilityIdentifier("service-hub-open")
            Button("公式アプリと更新（準備中）を開く") {
                showAppStore = true
            }
            .font(.subheadline.bold())
            .frame(maxWidth: .infinity, minHeight: 48)
            .buttonStyle(InstrumentKey(fill: Aurea.card))
            .accessibilityIdentifier("app-store-open")
            ForEach(AureaServiceEntrances.entries,
                    id: \.name) { entry in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(entry.name)
                            .font(.subheadline
                                .weight(.bold))
                            .foregroundStyle(Theme.ink)
                        if entry.preparing {
                            Text("準備中")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Aurea.gold.opacity(0.25),
                                    in: Capsule())
                                .foregroundStyle(Theme.ink)
                        }
                    }
                    Text(entry.detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    if let urlText = entry.url,
                       let url = URL(string: urlText) {
                        Button("公式ページを開く") {
                            openURL(url)
                        }
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "service-\(entry.name)")
                    }
                }
            }
            Text("有料プラン（Light $9/10・Standard "
                 + "$29/34・Pro $79/100）は"
                 + "「クレジット・有料プラン（準備中）」"
                 + "で確認できます。")
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
        }
        .accessibilityIdentifier("service-entrances")
    }
}
#endif
