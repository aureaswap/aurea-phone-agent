// AUREA Dive build 81: AIを動かす・販売デスク sheet.
// All five areas live inside the smartphone AI app:
// ① run-AI list ② listing draft ③ make-and-sell flow
// ④ sales desk ⑤ agent payment (limit / approval /
// history). Drafts only: nothing is published, posted,
// replied or paid for real; unconnected parts say 準備中.
// State is on-device UserDefaults only.
#if !LAB_PAD
import SwiftUI

struct AureaSellDeskView: View {
    @ObservedObject private var safety = AureaSafety.shared
    var close: () -> Void

    @State private var statuses:
        [String: AureaRunAi.Status] = [:]
    @State private var notice = ""
    @State private var draftTitle = ""
    @State private var draftDetail = ""
    @State private var draftPrice = ""
    @State private var destination:
        AureaListingDraft.Destination = .market
    @State private var draft: AureaListingDraft.Draft?
    @State private var flowDone = 0
    @State private var payLimit = ""
    @State private var payLabel = ""
    @State private var payAmount = ""
    @State private var payHistory:
        [AureaAgentPay.Entry] = []

    private let defaults = UserDefaults.standard

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(AureaRunAi.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.ink)
                if safety.emergencyStopped {
                    Text(AureaRunAi.startBlockReason(
                        emergencyStopped: true) ?? "")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.stop)
                }
                if !notice.isEmpty {
                    Text(notice).font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                runSection
                draftSection
                flowSection
                deskSection
                paySection
                Button("閉じる") { close() }
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("sell-desk-sheet")
        .onAppear { load() }
    }

    private func heading(_ text: String, icon: String)
        -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(Aurea.gold)
            Text(text).font(.headline)
                .foregroundStyle(Theme.ink)
            Text("準備中")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Aurea.gold.opacity(0.25),
                            in: Capsule())
                .foregroundStyle(Theme.ink)
        }
    }

    // ① AIを動かす一覧
    private var runSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("AIを動かす", icon: "play.circle")
            Text(AureaRunAi.approvalNote)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            ForEach(AureaRunAi.Kind.allCases,
                    id: \.rawValue) { kind in
                let status = statuses[kind.rawValue]
                    ?? .idle
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(kind.label)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Text(status.label)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.ink2)
                    }
                    Text(kind.detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                    HStack(spacing: 12) {
                        if status == .waitingApproval {
                            Button("許可する") {
                                setStatus(
                                    kind,
                                    AureaRunAi
                                        .statusAfterApproval(
                                            approved: true))
                            }
                            .frame(maxWidth: .infinity,
                                   minHeight: 44)
                            .buttonStyle(InstrumentKey(
                                fill: Theme.hero))
                            .accessibilityIdentifier(
                                "run-approve-\(kind.rawValue)")
                            Button("許可しない") {
                                setStatus(
                                    kind,
                                    AureaRunAi
                                        .statusAfterApproval(
                                            approved: false))
                            }
                            .frame(maxWidth: .infinity,
                                   minHeight: 44)
                            .foregroundStyle(Theme.stop)
                        } else if status == .running {
                            Button("停止する") {
                                setStatus(
                                    kind,
                                    AureaRunAi
                                        .statusAfterStop())
                            }
                            .frame(maxWidth: .infinity,
                                   minHeight: 44)
                            .foregroundStyle(Theme.stop)
                            .accessibilityIdentifier(
                                "run-stop-\(kind.rawValue)")
                        } else {
                            Button("開始する") {
                                start(kind)
                            }
                            .frame(maxWidth: .infinity,
                                   minHeight: 44)
                            .buttonStyle(InstrumentKey(
                                fill: Theme.hero))
                            .disabled(!AureaRunAi.canStart(
                                emergencyStopped:
                                    safety.emergencyStopped,
                                status: status))
                            .accessibilityIdentifier(
                                "run-start-\(kind.rawValue)")
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("run-ai-list")
    }

    private func start(_ kind: AureaRunAi.Kind) {
        if let reason = AureaRunAi.startBlockReason(
            emergencyStopped: safety.emergencyStopped) {
            notice = reason
            return
        }
        setStatus(kind,
                  AureaRunAi.statusAfterStartRequest())
        notice = "「\(kind.label)」の承認待ちです。"
            + "許可するまで実行されません。"
    }

    private func setStatus(_ kind: AureaRunAi.Kind,
                           _ status: AureaRunAi.Status) {
        statuses[kind.rawValue] = status
        save()
    }

    // ② 自動出品下書き
    private var draftSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("自動出品の下書き", icon: "tag")
            Text(AureaListingDraft.handoffNote)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            TextField("題名（80文字まで）",
                      text: $draftTitle)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("draft-title")
            TextField("説明", text: $draftDetail,
                      axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12) {
                TextField("価格（USD・任意）",
                          text: $draftPrice)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                Picker("出品先", selection: $destination) {
                    ForEach(
                        AureaListingDraft.Destination
                            .allCases, id: \.rawValue) {
                        Text($0.label).tag($0)
                    }
                }
                .pickerStyle(.segmented)
            }
            Button("AI下書きを作る") { makeDraft() }
                .frame(maxWidth: .infinity, minHeight: 48)
                .buttonStyle(InstrumentKey(
                    fill: Theme.hero))
                .accessibilityIdentifier("draft-make")
            if let draft {
                Text("\(draft.destination.label)向け"
                     + "「\(draft.title)」")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                if !draft.detail.isEmpty {
                    Text(draft.detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                Text(AureaListingDraft.priceLine(draft))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text("状態: \(draft.stage.label)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                if draft.stage == .waitingConfirm {
                    Button("内容を確認しました") {
                        self.draft = AureaListingDraft
                            .confirm(draft)
                        save()
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .buttonStyle(InstrumentKey(
                        fill: Theme.hero))
                    .accessibilityIdentifier(
                        "draft-confirm")
                } else if draft.stage == .confirmed {
                    Button("\(draft.destination.label)"
                           + "へ引き継ぐ（準備中）") {
                        self.draft = AureaListingDraft
                            .handOff(draft)
                        notice = AureaListingDraft
                            .handoffNote
                        save()
                    }
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .buttonStyle(InstrumentKey(
                        fill: Theme.hero))
                    .accessibilityIdentifier(
                        "draft-handoff")
                }
            }
        }
        .accessibilityIdentifier("listing-draft")
    }

    private func makeDraft() {
        let price = draftPrice.isEmpty
            ? nil : Double(draftPrice)
        guard draftPrice.isEmpty || price != nil,
              let made = AureaListingDraft.makeDraft(
                title: draftTitle, detail: draftDetail,
                priceUSD: price,
                destination: destination) else {
            notice = "題名を入れてください"
                + "（価格は0より大きいUSDで）。"
            return
        }
        draft = made
        notice = "下書きを作りました。"
            + "内容を確認してから引き継げます。"
        save()
    }

    // ③ 作って売る導線8段階
    private var flowSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("作って売る導線", icon: "list.number")
            Text("進み具合: "
                 + AureaMakeSellFlow.progress(
                    doneCount: flowDone)
                 + "（"
                 + String(AureaMakeSellFlow.percent(
                    doneCount: flowDone))
                 + "%）")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
            ProgressView(
                value: Double(AureaMakeSellFlow.percent(
                    doneCount: flowDone)),
                total: 100)
            ForEach(Array(AureaMakeSellFlow.stages
                        .enumerated()), id: \.offset) {
                index, stage in
                HStack(spacing: 8) {
                    Text("\(index + 1). \(stage)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text(AureaMakeSellFlow.stageState(
                        index: index, doneCount: flowDone))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                }
            }
            HStack(spacing: 12) {
                Button("1段階戻す") {
                    flowDone = max(0, flowDone - 1)
                    save()
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
                .disabled(flowDone == 0)
                Button("この段階を済みにする") {
                    flowDone = min(
                        AureaMakeSellFlow.stages.count,
                        flowDone + 1)
                    save()
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(InstrumentKey(
                    fill: Theme.hero))
                .disabled(flowDone
                    >= AureaMakeSellFlow.stages.count)
                .accessibilityIdentifier("flow-advance")
            }
        }
        .accessibilityIdentifier("make-sell-flow")
    }

    // ④ 販売デスク
    private var deskSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("販売サポート", icon: "storefront")
            deskLine(AureaSalesDesk.todayLine(
                draftTitle: draft?.title))
            deskLine(AureaSalesDesk.priceSuggestion(
                ownPriceUSD: draft?.priceUSD))
            deskLine(AureaSalesDesk.snsDraft(
                title: draft?.title ?? ""))
            deskLine(AureaSalesDesk.replyDraft())
            deskLine(AureaSalesDesk.deliveryDraft(
                title: draft?.title ?? ""))
        }
        .accessibilityIdentifier("sales-desk")
    }

    private func deskLine(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity,
                   alignment: .leading)
            .textSelection(.enabled)
    }

    // ⑤ エージェント専用決済（準備中・実支払いなし）
    private var paySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("エージェント専用決済",
                    icon: "creditcard")
            Text(AureaAgentPay.preparingNote)
                .font(.footnote)
                .foregroundStyle(Theme.ink2)
            Text(AureaAgentPay.limitLine(
                limitUSD: Double(payLimit)))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
            HStack(spacing: 12) {
                TextField("上限（USD）", text: $payLimit)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                Button("上限を設定する") { save() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("pay-limit")
            }
            TextField("用途（例: 素材の購入）",
                      text: $payLabel)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12) {
                TextField("金額（USD）", text: $payAmount)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                Button("承認を依頼する") { requestPay() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("pay-request")
            }
            if payHistory.isEmpty {
                Text("履歴はまだありません。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(Array(payHistory.enumerated()),
                    id: \.offset) { index, entry in
                HStack(spacing: 8) {
                    Text(entry.line)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    if !entry.approved {
                        Button("許可する") {
                            approvePay(index)
                        }
                        .frame(minHeight: 44)
                        .accessibilityIdentifier(
                            "pay-approve-\(index)")
                    }
                }
            }
        }
        .accessibilityIdentifier("agent-pay")
    }

    private func requestPay() {
        let amount = Double(payAmount) ?? 0
        let limit = Double(payLimit) ?? 0
        if let reason = AureaAgentPay.requestBlockReason(
            amountUSD: amount, limitUSD: limit) {
            notice = reason
            return
        }
        let label = payLabel.trimmingCharacters(
            in: .whitespacesAndNewlines)
        payHistory = AureaAgentPay.appended(
            payHistory,
            AureaAgentPay.Entry(
                label: label.isEmpty ? "用途未記入" : label,
                amountUSD: amount, approved: false,
                at: Date().timeIntervalSince1970))
        notice = "承認待ちに記録しました。"
            + "実際の支払いは行われません（準備中）。"
        save()
    }

    private func approvePay(_ index: Int) {
        guard payHistory.indices.contains(index)
        else { return }
        payHistory[index].approved = true
        notice = "承認を記録しました。"
            + "実際の支払いは行われません（準備中）。"
        save()
    }

    // MARK: - On-device persistence

    private func load() {
        if let data = defaults.data(
            forKey: "aurea.sellDesk.statuses"),
           let decoded = try? JSONDecoder().decode(
            [String: AureaRunAi.Status].self,
            from: data) {
            statuses = decoded
        }
        if let data = defaults.data(
            forKey: "aurea.sellDesk.draft"),
           let decoded = try? JSONDecoder().decode(
            AureaListingDraft.Draft.self, from: data) {
            draft = decoded
            draftTitle = decoded.title
            draftDetail = decoded.detail
            destination = decoded.destination
            if let price = decoded.priceUSD {
                draftPrice = AureaListingDraft
                    .formatUSD(price)
            }
        }
        flowDone = defaults.integer(
            forKey: "aurea.sellDesk.flowDone")
        payLimit = defaults.string(
            forKey: "aurea.sellDesk.payLimit") ?? ""
        if let data = defaults.data(
            forKey: "aurea.sellDesk.payHistory"),
           let decoded = try? JSONDecoder().decode(
            [AureaAgentPay.Entry].self, from: data) {
            payHistory = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(statuses) {
            defaults.set(
                data, forKey: "aurea.sellDesk.statuses")
        }
        if let draft,
           let data = try? JSONEncoder().encode(draft) {
            defaults.set(
                data, forKey: "aurea.sellDesk.draft")
        }
        defaults.set(flowDone,
                     forKey: "aurea.sellDesk.flowDone")
        defaults.set(payLimit,
                     forKey: "aurea.sellDesk.payLimit")
        if let data = try? JSONEncoder()
            .encode(payHistory) {
            defaults.set(
                data, forKey: "aurea.sellDesk.payHistory")
        }
    }
}
#endif
