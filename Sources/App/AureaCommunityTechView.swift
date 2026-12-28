// みんなの最新技術 (preparing) in-app screen, 2026-12-27.
// Real posts are 0 and samples are labelled. Drafts are
// the user's own input, kept on-device only, checked by
// the real AureaCommunityTech.review gate in place.
// Nothing is sent, published or executed; emergency stop
// blocks drafting and copying.
import SwiftUI

struct AureaCommunityTechView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var notice: String? = nil
    @State private var titleInput = ""
    @State private var descInput = ""
    @State private var howInput = ""
    @State private var linkInput = ""
    @State private var licenseInput = "own-original"
    @State private var drafts: [AureaCommunityTech.Draft] =
        AureaCommunityTech.decodeDrafts(
            UserDefaults.standard.string(
                forKey: "aurea_community_tech_drafts") ?? "[]")

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    Text(AureaCommunityTech.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    samplesSection
                    draftSection
                    draftsSection
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaCommunityTech.title)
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
        .accessibilityIdentifier("community-tech-sheet")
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
            Text(AureaCommunityTech.title)
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(.white)
            Spacer()
            Text(AureaCommunityTech.preparing)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(Capsule().fill(Aurea.gold))
        }
    }

    private var samplesSection: some View {
        section("投稿一覧（実在の投稿は0件）") {
            ForEach(
                Array(AureaCommunityTech.samples.enumerated()),
                id: \.offset
            ) { _, post in
                VStack(alignment: .leading, spacing: 4) {
                    Text(post.title + "／サンプル")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    Text(post.description)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.muted)
                    Text("ライセンス: " + post.license
                        + "／作成者: " + post.author)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.gold)
                    Button("コピーして下書きにする（準備中）") {
                        copySample(post)
                    }
                    .frame(minHeight: 44)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func copySample(_ post: AureaCommunityTech.Post) {
        guard let copy = AureaCommunityTech.copyToUse(
            post, copier: "me"),
            let draft = AureaCommunityTech.makeDraft(
                id: UUID().uuidString,
                title: copy.title,
                description: copy.description,
                howTo: copy.howTo, link: copy.link,
                license: copy.license, author: "me",
                lineageParent: copy.lineageParent,
                emergencyStopped: emergencyStopped)
        else {
            notice = emergencyStopped
                ? "緊急停止中です。コピーはしません。"
                : "コピーできませんでした。"
            return
        }
        save(draft)
        notice = "下書きにコピーしました（この端末内のみ）。"
            + "系譜: " + (draft.lineageParent ?? "なし")
            + "。公開は準備中です。"
    }

    private var draftSection: some View {
        section("技術を投稿する（下書き・準備中）") {
            field("タイトル（2〜80文字）", text: $titleInput)
            field("説明（10〜1000文字）", text: $descInput)
            field("使い方（10〜2000文字）", text: $howInput)
            field("リンク（https:// のみ・任意）",
                  text: $linkInput)
            field("ライセンス（例: MIT / own-original）",
                  text: $licenseInput)
            Button("審査点検して下書き保存（送信しません）") {
                saveDraft()
            }
            .frame(minHeight: 48)
        }
    }

    private func saveDraft() {
        guard let draft = AureaCommunityTech.makeDraft(
            id: UUID().uuidString, title: titleInput,
            description: descInput, howTo: howInput,
            link: linkInput, license: licenseInput,
            author: "me",
            emergencyStopped: emergencyStopped)
        else {
            notice = "緊急停止中です。下書き保存はしません。"
            return
        }
        save(draft)
        notice = AureaCommunityTech.verdictLine(draft.verdict)
            + "。下書きはこの端末内にだけ保存しました。"
    }

    private func save(_ draft: AureaCommunityTech.Draft) {
        drafts.insert(draft, at: 0)
        UserDefaults.standard.set(
            AureaCommunityTech.encodeDrafts(drafts),
            forKey: "aurea_community_tech_drafts")
    }

    private var draftsSection: some View {
        section("自分の下書き（この端末内）") {
            if drafts.isEmpty {
                Text("下書きはまだありません（0件）")
                    .font(.system(size: 14))
                    .foregroundStyle(Aurea.muted)
            }
            ForEach(drafts) { draft in
                VStack(alignment: .leading, spacing: 4) {
                    Text(draft.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    Text(AureaCommunityTech
                        .verdictLine(draft.verdict)
                        + "／ライセンス: " + draft.license)
                        .font(.system(size: 13))
                        .foregroundStyle(Aurea.gold)
                }
                .padding(.vertical, 4)
            }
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
