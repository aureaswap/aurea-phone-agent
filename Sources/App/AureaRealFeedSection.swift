// Real account feed section shared by 通知一覧 /
// 入力待ち・承認 / 司令塔 (2026-12-27). Loads your
// real account notifications (same production RPC as
// the web bell) and the device-link status on appear.
// Signed-out / failed states never show a count.
// Mark-read is a real write and is refused during
// emergency stop. Agent-direction rows elsewhere on
// these screens stay labelled サンプル（準備中）.
import SwiftUI

struct AureaRealFeedSection: View {
    var emergencyStopped: Bool = false
    /// Full list (通知一覧) vs summary only (司令塔).
    var fullList: Bool = true
    @State private var feed:
        AureaRealAccountFeed.FeedState = .notLoaded
    @State private var device:
        AureaRealAccountFeed.DeviceLinkState? = nil
    @State private var notice: String? = nil

    private let client = AureaRealAccountFeedClient()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("あなた宛の実通知と端末連動")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.white)
            Text(AureaRealAccountFeed.feedLine(feed))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Aurea.gold)
            if case .loaded(_, let items) = feed {
                if items.isEmpty {
                    Text("実通知はまだありません（実数0件）。")
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                }
                ForEach(fullList ? items
                        : Array(items.filter { !$0.read }
                            .prefix(5))) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text((item.read ? "既読" : "未読")
                             + (item.kind.isEmpty
                                ? "" : "／" + item.kind))
                            .font(.system(
                                size: 12,
                                weight: item.read
                                    ? .regular : .bold))
                            .foregroundStyle(
                                item.read
                                    ? Aurea.muted : Aurea.gold)
                        Text(item.title.isEmpty
                             ? "（件名なし）" : item.title)
                            .font(.system(
                                size: 15,
                                weight: item.read
                                    ? .regular : .bold))
                            .foregroundStyle(Color.white)
                        if !item.body.isEmpty {
                            Text(item.body)
                                .font(.system(size: 13))
                                .foregroundStyle(Aurea.muted)
                        }
                        if !item.read && fullList {
                            Button("既読にする") {
                                markRead(item.id)
                            }
                            .frame(minHeight: 48)
                        }
                    }
                    .padding(.vertical, 6)
                }
                if fullList,
                   case .loaded(let unread, _) = feed,
                   unread > 0 {
                    Button("実通知をすべて既読にする") {
                        markAllRead()
                    }
                    .frame(minHeight: 48)
                }
            }
            Text(AureaRealAccountFeed.deviceLine(device))
                .font(.system(size: 13))
                .foregroundStyle(Aurea.muted)
            Button("再読み込み") {
                Task { await load() }
            }
            .frame(minHeight: 48)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Aurea.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .task { await load() }
        .alert("お知らせ", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } })) {
            Button("閉じる", role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
    }

    private func load() async {
        feed = .loading
        feed = await client.loadNotifications()
        device = await client.loadDeviceLink()
    }

    private func markRead(_ id: String) {
        if emergencyStopped {
            notice = "緊急停止中のため既読にしません。"
            return
        }
        Task {
            let ok = await client.markRead(
                id: id, emergencyStopped: emergencyStopped)
            if ok {
                await load()
            } else {
                notice = "既読にできませんでした。"
            }
        }
    }

    private func markAllRead() {
        if emergencyStopped {
            notice = "緊急停止中のため既読にしません。"
            return
        }
        Task {
            let ok = await client.markAllRead(
                emergencyStopped: emergencyStopped)
            if ok {
                await load()
            } else {
                notice = "既読にできませんでした。"
            }
        }
    }
}
