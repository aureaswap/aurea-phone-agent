// 作品ギャラリー (preparing) in-app screen, 2026-12-27.
// Published+reviewed real works are 0, shown honestly as
// 0 — never sample-filled. Invite link and share text
// are really generated on-device from the user's input;
// nothing is sent or posted automatically.
import SwiftUI

struct AureaGalleryView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var inviteCode = ""
    @State private var inviteResult: String? = nil
    @State private var shareTitle = ""
    @State private var shareResult: String? = nil
    @State private var joined: Bool =
        UserDefaults.standard.bool(
            forKey: "aurea_gallery_event_joined")

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    Text(AureaCommunityGrowth.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    gallerySection
                    rankingSection
                    inviteSection
                    shareSection
                    eventSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaCommunityGrowth.title)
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
        .accessibilityIdentifier("gallery-sheet")
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("VertFace")
                .resizable().scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(
                    Aurea.gold, lineWidth: 1.5))
                .accessibilityHidden(true)
            Text(AureaCommunityGrowth.title)
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(.white)
            Spacer()
            Text(AureaCommunityGrowth.preparing)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(Aurea.gold))
        }
    }

    private var gallerySection: some View {
        section("みんなの作品") {
            let shown = AureaCommunityGrowth.gallery(
                AureaCommunityGrowth.realWorks)
            if shown.isEmpty {
                Text(AureaCommunityGrowth.emptyGalleryLine)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            let day = Int(
                Date().timeIntervalSince1970 / 86_400)
            if let pick = AureaCommunityGrowth.todaysPick(
                AureaCommunityGrowth.realWorks,
                epochDay: day) {
                Text("今日のおすすめ: " + pick.id)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Aurea.gold)
            } else {
                Text("今日のおすすめ：公開作品が0件のため"
                    + "まだありません")
                    .font(.system(size: 13))
                    .foregroundStyle(Aurea.muted)
            }
        }
    }

    private var rankingSection: some View {
        section("週間ランキング") {
            let rows = AureaCommunityGrowth.weeklyRanking([])
            if rows.isEmpty {
                Text("参加者はまだいません（0人）。"
                    + "参加ボタンを押した人だけが集計されます。")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
        }
    }

    private var inviteSection: some View {
        section("招待リンクを作る") {
            field("自分の招待コード（英数字・_・-、4〜32文字）",
                  text: $inviteCode)
            Button("招待リンクを作る") {
                inviteResult = AureaCommunityGrowth
                    .inviteLink(code: inviteCode)
                if inviteResult == nil {
                    notice = "招待コードの形を確認してください"
                        + "（英数字・_・-、4〜32文字）。"
                }
            }
            .frame(minHeight: 48)
            if let inviteResult {
                Text(inviteResult)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.gold)
                    .textSelection(.enabled)
            }
        }
    }

    private var shareSection: some View {
        section("シェア文を作る") {
            field("作品タイトル", text: $shareTitle)
            Button("シェア文を作る（投稿は本人が行います）") {
                shareResult = AureaCommunityGrowth
                    .shareCard(title: shareTitle)
                if shareResult == nil {
                    notice = "タイトルを入力してください。"
                        + "収益保証の表現は生成しません。"
                }
            }
            .frame(minHeight: 48)
            if let shareResult {
                Text(shareResult)
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.gold)
                    .textSelection(.enabled)
            }
        }
    }

    private var eventSection: some View {
        section("イベント・初心者入口") {
            Text("話す → 1つコピー → 自分のを公開")
                .font(.system(size: 14))
                .foregroundStyle(Aurea.muted)
            Button(joined
                ? "イベント参加を記録済み（準備中）"
                : "イベントに参加する（準備中）") {
                let state = AureaCommunityGrowth.eventJoin(
                    joined: true,
                    emergencyStopped: emergencyStopped,
                    signedIn: true)
                if state == "joined_preparing" {
                    joined = true
                    UserDefaults.standard.set(
                        true,
                        forKey: "aurea_gallery_event_joined")
                    notice = "参加をこの端末内に記録しました。"
                        + "実イベントは準備中です。"
                } else {
                    notice = "緊急停止中です。参加はしません。"
                }
            }
            .frame(minHeight: 48)
        }
    }

    private func field(
        _ hint: String, text: Binding<String>
    ) -> some View {
        TextField(hint, text: text)
            .font(.system(size: 16))
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Aurea.navy))
            .foregroundStyle(.white)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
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
}
