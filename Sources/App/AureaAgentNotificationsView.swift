// 通知一覧 (preparing) in-app screen. Both
// directions in one list: agent -> user and
// user -> agent, with filter chips, unread dots
// and a gold frame on 入力待ち items. Real
// notifications are 0; shown items are labelled
// サンプル, tapping only marks read and shows the
// detail / approval card, and reply / approve /
// reject never send or execute anything real.
import SwiftUI

struct AureaAgentNotificationsView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    /// Approval decisions live in ONE place only:
    /// 入力待ち・承認 (AureaAgentInboxView). This screen
    /// never approves/rejects; it only links there.
    var openInbox: () -> Void = {}
    @State private var notice: String? = nil
    @State private var items =
        AureaAgentNotifications.sampleItems
    @State private var filter:
        AureaAgentNotifications.Filter = .all
    @State private var selectedId: String? = nil
    @State private var composer = ""

    private var shown: [AureaAgentNotifications.Item] {
        AureaAgentNotifications.filtered(
            items, filter: filter)
    }

    private var selected: AureaAgentNotifications.Item? {
        items.first { $0.id == selectedId }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image("VertFace")
                            .resizable().scaledToFill()
                            .frame(width: 36, height: 36)
                            .clipShape(Circle())
                            .overlay(Circle().strokeBorder(
                                Aurea.gold, lineWidth: 1.5))
                            .accessibilityHidden(true)
                        Text(AureaAgentNotifications.title)
                            .font(.system(size: 22,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaAgentNotifications.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaAgentNotifications.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaAgentNotifications.sampleLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    Text(AureaAgentNotifications.realCountLine
                         + "表示中サンプルの未読"
                         + "\(AureaAgentNotifications.unreadCount(items))件・"
                         + "入力待ち"
                         + "\(AureaAgentNotifications.needsInputCount(items))件です。")
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)

                    filterSection
                    listSection
                    if let selected {
                        detailSection(selected)
                    }
                    emergencySection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAgentNotifications.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { close() }
                }
            }
            .alert("お知らせ", isPresented: Binding(
                get: { notice != nil },
                set: { if !$0 { notice = nil } })) {
                Button("閉じる", role: .cancel) {
                    notice = nil
                }
            } message: {
                Text(notice ?? "")
            }
        }
    }

    private var filterSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(
                        AureaAgentNotifications.Filter.allCases,
                        id: \.rawValue) { candidate in
                        chip(candidate.label,
                             on: candidate == filter) {
                            filter = candidate
                        }
                        .accessibilityIdentifier(
                            "agent-notifications-filter-"
                                + candidate.rawValue)
                    }
                }
            }
            Button(AureaAgentNotifications.markAllReadLabel) {
                items = AureaAgentNotifications
                    .markAllRead(items)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "agent-notifications-mark-all-read")
        }
    }

    private var listSection: some View {
        section("通知") {
            if shown.isEmpty {
                Text(AureaAgentNotifications.emptyLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(shown) { item in
                Button { open(item) } label: {
                    row(item)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(
                    "agent-notifications-row-" + item.id)
            }
        }
    }

    private func row(
        _ item: AureaAgentNotifications.Item
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                if !item.isRead {
                    Circle()
                        .fill(Aurea.gold)
                        .frame(width: 10, height: 10)
                        .accessibilityLabel("未読")
                }
                Text(item.direction.label)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Aurea.muted)
                Text(item.kind.label)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule()
                        .fill(Aurea.gold))
                if item.needsInput {
                    Text("入力待ち")
                        .font(.system(size: 11,
                                      weight: .bold))
                        .foregroundStyle(Aurea.gold)
                }
                Spacer()
                Text(item.isRead ? "既読" : "未読")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Aurea.muted)
            }
            Text(item.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
            Text(item.body)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14)
            .fill(Aurea.navy))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(
                item.needsInput ? Aurea.gold : Aurea.line,
                lineWidth: item.needsInput ? 2 : 1))
    }

    private func open(
        _ item: AureaAgentNotifications.Item
    ) {
        items = AureaAgentNotifications.markRead(
            items, id: item.id)
        selectedId = item.id
        composer = ""
    }

    private func detailSection(
        _ item: AureaAgentNotifications.Item
    ) -> some View {
        section("詳細") {
            Text(item.direction.label + "・"
                 + item.kind.label
                 + (item.needsInput ? "・入力待ち" : ""))
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Aurea.gold)
            Text(item.title)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
            Text(item.body)
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Text(AureaAgentNotifications.sampleLabel)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Aurea.gold)
            if item.needsDecision {
                approvalCard(item)
            }
            if item.direction == .agent {
                replyComposer
            }
        }
    }

    private func approvalCard(
        _ item: AureaAgentNotifications.Item
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AureaAgentNotifications.approvalTitle)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
            Text("承認・却下は「入力待ち・承認」の1画面で"
                 + "行います。ここでは決めません（実配線は準備中）。")
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Button("入力待ち・承認を開く") { openInbox() }
                .frame(maxWidth: .infinity, minHeight: 48)
                .accessibilityIdentifier(
                    "agent-notifications-open-inbox")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14)
            .fill(Aurea.navy))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(Aurea.gold, lineWidth: 2))
    }

    private var replyComposer: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("返信を入力（準備中・送信しません）",
                      text: $composer)
                .font(.system(size: 16))
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Aurea.navy))
                .foregroundStyle(.white)
                .accessibilityIdentifier(
                    "agent-notifications-reply-field")
            Button(AureaAgentNotifications.replyLabel
                   + "（準備中）") {
                send(kind: .reply)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .accessibilityIdentifier(
                "agent-notifications-reply-send")
        }
    }

    private func send(
        kind: AureaAgentNotifications.Kind
    ) {
        let text = composer.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let gate = AureaAgentNotifications.sendGate(
            kind: kind, hasInput: !text.isEmpty,
            emergencyStopped: emergencyStopped)
        notice = AureaAgentNotifications.sendNotice(
            gate, kind: kind)
    }

    private var emergencySection: some View {
        section("緊急停止") {
            Text(AureaAgentNotifications.emergencyLine(
                emergencyStopped: emergencyStopped))
                .font(.system(size: 14))
                .foregroundStyle(emergencyStopped
                                 ? Aurea.warn : Aurea.muted)
        }
    }

    private func section(
        _ title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Aurea.card))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Aurea.line, lineWidth: 1))
    }

    private func chip(
        _ label: String, on: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(on ? Color.black : .white)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule()
                    .fill(on ? Aurea.gold : Aurea.navy))
                .overlay(Capsule().strokeBorder(
                    Aurea.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
