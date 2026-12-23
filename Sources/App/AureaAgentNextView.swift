// AUREA Dive build 85: timeline / calendar history /
// op learning loop / phone-SMS drafts / life concierge /
// meeting assistant / agent-dedicated 15 / language
// selection sheet, inside the smartphone AI app.
// Device-only records and drafts; no real call, send,
// payment or booking. State is on-device UserDefaults.
#if !LAB_PAD
import SwiftUI

struct AureaAgentNextView: View {
    @ObservedObject private var safety = AureaSafety.shared
    var close: () -> Void

    @State private var timeline:
        [AureaAgentNext.TlEntry] = []
    @State private var episodes:
        [AureaAgentNext.Episode] = []
    @State private var consent = false
    @State private var notice = ""
    @State private var inputText = ""
    @State private var smsDraft: AureaAgentNext.SmsDraft?
    @State private var draftText = ""
    @State private var language = "ja"

    private let defaults = UserDefaults.standard
    private var nowMs: Int64 {
        Int64(Date().timeIntervalSince1970 * 1000)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(AureaAgentNext.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Text(AureaAgentNext.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                if safety.emergencyStopped {
                    Text("緊急停止中です。記録・下書き・承認は"
                        + "できません。解除はメイン画面の"
                        + "赤いバーから。")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.stop)
                }
                if !notice.isEmpty {
                    Text(notice).font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                TextField("内容を入力（秘密情報は入れない）",
                          text: $inputText, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("agent-next-input")
                Toggle(AureaAgentNext.consentLabel,
                       isOn: $consent)
                    .onChange(of: consent) { _, _ in save() }
                    .accessibilityIdentifier(
                        "agent-next-consent")
                timelineSection
                calendarSection
                opSection
                phoneSection
                lifeSection
                meetingSection
                if !draftText.isEmpty {
                    Text(draftText).font(.footnote)
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "agent-next-draft")
                }
                dedicatedSection
                languageSection
                Button("閉じる") { close() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("agent-next-sheet")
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

    private func actionButton(
        _ label: String, enabled: Bool = true,
        id: String, action: @escaping () -> Void
    ) -> some View {
        Button(label, action: action)
            .frame(maxWidth: .infinity, minHeight: 48)
            .buttonStyle(InstrumentKey(fill: Theme.hero))
            .disabled(!enabled)
            .accessibilityIdentifier(id)
    }

    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.tlTitle, icon: "clock")
            Text(AureaAgentNext.timelineSummary(timeline))
                .font(.footnote).foregroundStyle(Theme.ink2)
            Text(AureaAgentNext.timelineLines(
                timeline, nowMs: nowMs))
                .font(.footnote).foregroundStyle(Theme.ink)
            actionButton(
                "あなたの指示として記録する",
                enabled: consent && !safety.emergencyStopped,
                id: "timeline-record") {
                if let next = AureaAgentNext.recordTimeline(
                    entries: timeline, consent: consent,
                    emergencyStopped: safety.emergencyStopped,
                    actor: .human, category: "その他",
                    title: inputText, status: .done,
                    atMs: nowMs) {
                    timeline = next
                    inputText = ""
                    notice = "記録しました。"
                } else {
                    notice = "記録できませんでした"
                        + "（同意・緊急停止・内容を確認）。"
                }
                save()
            }
        }
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.calTitle,
                    icon: "calendar")
            Text(AureaAgentNext.calendarMonthText(
                year: Calendar.current.component(
                    .year, from: Date()),
                month: Calendar.current.component(
                    .month, from: Date()),
                counts: AureaAgentNext.aggregateByDay(
                    timeline.map { $0.atMs }
                        + episodes.map { $0.atMs })))
                .font(.footnote.monospaced())
                .foregroundStyle(Theme.ink)
        }
    }

    private var opSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.opTitle,
                    icon: "arrow.triangle.2.circlepath")
            Text(AureaAgentNext.opNote)
                .font(.footnote).foregroundStyle(Theme.ink2)
            Text(AureaAgentNext.opEvaluation(episodes))
                .font(.footnote).foregroundStyle(Theme.ink)
            actionButton(
                "操作結果を記録する（作る・成功）",
                enabled: consent && !safety.emergencyStopped,
                id: "op-record") {
                if let next = AureaAgentNext.recordEpisode(
                    episodes: episodes, consent: consent,
                    emergencyStopped: safety.emergencyStopped,
                    category: "作る", outcome: "成功",
                    approvals: 1, recoveries: 0,
                    atMs: nowMs) {
                    episodes = next
                    notice = "記録しました。"
                } else {
                    notice = "記録できませんでした。"
                }
                save()
            }
        }
    }

    private var phoneSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.phoneTitle,
                    icon: "phone")
            Text(AureaAgentNext.phoneNote)
                .font(.footnote).foregroundStyle(Theme.ink2)
            if let draft = smsDraft {
                Text("下書き \(draft.maskedNumber)："
                    + "\(draft.body)（\(draft.state.label)）")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink)
                if draft.state == .waiting {
                    actionButton(
                        "承認する（送信は準備中）",
                        enabled: !safety.emergencyStopped,
                        id: "sms-approve") {
                        smsDraft = AureaAgentNext
                            .decideSmsDraft(draft,
                                            approve: true)
                        notice = "承認済みです。送信は準備中"
                            + "のため送られていません。"
                    }
                    Button("却下する") {
                        smsDraft = AureaAgentNext
                            .decideSmsDraft(draft,
                                            approve: false)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.stop)
                }
            }
            actionButton(
                "SMS返信の下書きを作る（承認待ち）",
                enabled: !safety.emergencyStopped,
                id: "sms-draft") {
                if let draft = AureaAgentNext.makeSmsDraft(
                    number: "", body: inputText,
                    emergencyStopped: safety.emergencyStopped) {
                    smsDraft = draft
                    inputText = ""
                    notice = "承認待ちの下書きを作りました。"
                } else {
                    notice = "下書きを作れませんでした"
                        + "（秘密情報・空欄・緊急停止を確認）。"
                }
            }
        }
    }

    private var lifeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.lifeTitle,
                    icon: "heart")
            ForEach(AureaAgentNext.lifeCategories,
                    id: \.id) { cat in
                actionButton(
                    cat.label + "の下書きを作る",
                    id: "life-\(cat.id)") {
                    if let draft = AureaAgentNext.lifeDraft(
                        categoryId: cat.id,
                        detail: inputText) {
                        draftText = draft.text
                        inputText = ""
                    } else {
                        notice = "下書きを作れませんでした"
                            + "（内容・秘密情報を確認）。"
                    }
                }
            }
        }
    }

    private var meetingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.meetingTitle,
                    icon: "person.2")
            Text(AureaAgentNext.meetingNote)
                .font(.footnote).foregroundStyle(Theme.ink2)
            actionButton(
                "会議メモから議事録の下書きを作る",
                enabled: consent && !safety.emergencyStopped,
                id: "meeting-draft") {
                if let draft = AureaAgentNext.meetingDraft(
                    consent: consent,
                    emergencyStopped: safety.emergencyStopped,
                    notes: inputText, privateQuestion: "") {
                    draftText = draft.text
                    inputText = ""
                } else {
                    notice = "作れませんでした"
                        + "（同意・内容・秘密情報を確認）。"
                }
            }
        }
    }

    private var dedicatedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.dedicatedTitle,
                    icon: "square.grid.2x2")
            Text(AureaAgentNext.dedicatedSummary())
                .font(.footnote).foregroundStyle(Theme.ink2)
            Text(AureaAgentNext.dedicatedLines())
                .font(.footnote).foregroundStyle(Theme.ink)
        }
    }

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(AureaAgentNext.languageTitle,
                    icon: "globe")
            Text("現在："
                + AureaAgentNext.langLabel(language)
                + "\n" + AureaAgentNext.languageNote)
                .font(.footnote).foregroundStyle(Theme.ink2)
            ForEach(AureaAgentNext.languages,
                    id: \.code) { lang in
                Button((lang.code == language ? "✓ " : "")
                    + lang.label) {
                    language = AureaAgentNext
                        .normalizeLang(lang.code)
                    defaults.set(
                        language,
                        forKey: AureaAgentNext
                            .languageDefaultsKey)
                    notice = "言語を\(lang.label)に保存しました。"
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier(
                    "language-\(lang.code)")
            }
        }
    }

    private func load() {
        timeline = AureaAgentNext.decodeTimeline(
            defaults.string(
                forKey: "aurea.agentNext.timeline"))
        episodes = AureaAgentNext.decodeEpisodes(
            defaults.string(
                forKey: "aurea.agentNext.episodes"))
        consent = defaults.bool(
            forKey: "aurea.agentNext.consent")
        language = AureaAgentNext.normalizeLang(
            defaults.string(
                forKey: AureaAgentNext.languageDefaultsKey))
    }

    private func save() {
        defaults.set(
            AureaAgentNext.encodeTimeline(timeline),
            forKey: "aurea.agentNext.timeline")
        defaults.set(
            AureaAgentNext.encodeEpisodes(episodes),
            forKey: "aurea.agentNext.episodes")
        defaults.set(consent,
                     forKey: "aurea.agentNext.consent")
    }
}
#endif
