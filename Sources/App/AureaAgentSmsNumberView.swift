// エージェント専用番号（SMS）保存画面（準備中,
// 2026-12-26). Saves the agent's SMS number only
// in the Keychain vault, shows it masked to the
// last 4 digits, and never displays the full
// saved value. SMS code receiving stays 準備中
// (no real line contracted yet); filling a form
// or a code always needs the user's approval.
import SwiftUI

struct AureaAgentSmsNumberView: View {
    var emergencyStopped: Bool = false
    var close: () -> Void = {}
    @State private var input: String = ""
    @State private var savedMasked: String? =
        AureaAgentSmsNumber.savedMasked()
    @State private var notice: String? = nil
    @State private var confirmDelete: Bool = false

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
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
                        Text(AureaAgentSmsNumber.title)
                            .font(.system(size: 20,
                                          weight: .heavy))
                            .foregroundStyle(.white)
                        Spacer()
                        Text(AureaAgentSmsNumber.preparing)
                            .font(.system(size: 12,
                                          weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(Capsule()
                                .fill(Aurea.gold))
                    }
                    Text(AureaAgentSmsNumber.note)
                        .font(.system(size: 14))
                        .foregroundStyle(Aurea.muted)
                    Text(AureaAgentSmsNumber.smsCodeNote)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Aurea.gold)
                    section(AureaPhoneKycProvision.title) {
                        Text(AureaPhoneKycProvision.lead)
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                        ForEach(Array(AureaPhoneKycProvision.steps.enumerated()), id: \.offset) { i, s in
                            Text("\(i + 1). \(s)")
                                .font(.system(size: 13))
                                .foregroundStyle(.white)
                        }
                        Text("初期費用 $9.80 ＋ 月額（日本050 $15.80/月、米国・カナダ $5.80/月など）")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Aurea.gold)
                        Text("現在の状態：\(AureaPhoneKycProvision.status.label)（準備中・課金なし）")
                            .font(.system(size: 13))
                            .foregroundStyle(Aurea.muted)
                            .accessibilityIdentifier("phone-kyc-status")
                    }
                    if emergencyStopped {
                        Text("緊急停止中です。保存・入力は実行しません。")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.red)
                    }
                    section("保存中の番号") {
                        if let savedMasked {
                            Text(savedMasked)
                                .font(.system(size: 22,
                                              weight: .heavy))
                                .foregroundStyle(.white)
                                .accessibilityIdentifier(
                                    "agent-sms-masked")
                            Text("表示は末尾4桁だけです。"
                                 + "フォームへ入れる時は承認を求めます。")
                                .font(.system(size: 13))
                                .foregroundStyle(Aurea.muted)
                            Button("保存した番号を削除する",
                                   role: .destructive) {
                                confirmDelete = true
                            }
                            .font(.system(size: 15,
                                          weight: .bold))
                            .frame(maxWidth: .infinity,
                                   minHeight: 48)
                            .accessibilityIdentifier(
                                "agent-sms-delete")
                        } else {
                            Text("まだ保存していません。")
                                .font(.system(size: 14))
                                .foregroundStyle(Aurea.muted)
                        }
                    }
                    section("番号を保存・変更する") {
                        TextField("電話番号（例：090… または +81…）",
                                  text: $input)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.white
                                        .opacity(0.06)))
                            .accessibilityIdentifier(
                                "agent-sms-input")
                        Button("端末内に暗号化して保存する") {
                            save()
                        }
                        .font(.system(size: 16, weight: .bold))
                        .frame(maxWidth: .infinity,
                               minHeight: 48)
                        .accessibilityIdentifier(
                            "agent-sms-save")
                    }
                }
                .padding(16)
            }
            .background(Aurea.navy.ignoresSafeArea())
            .navigationTitle(AureaAgentSmsNumber.title)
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
            .confirmationDialog(
                "保存した番号を削除しますか？",
                isPresented: $confirmDelete,
                titleVisibility: .visible) {
                Button("削除する", role: .destructive) {
                    AureaAgentSmsNumber.delete()
                    savedMasked = nil
                    notice = "削除しました。"
                }
                Button("やめる", role: .cancel) {}
            }
        }
    }

    private func save() {
        if emergencyStopped {
            notice = "緊急停止中です。保存は実行しません。"
            return
        }
        if case .ng(let reason) =
            AureaAgentSmsNumber.validate(input) {
            notice = reason
            return
        }
        if AureaAgentSmsNumber.save(input) {
            savedMasked =
                AureaAgentSmsNumber.savedMasked()
            input = ""
            notice = "保存しました。表示は末尾4桁だけです。"
        } else {
            notice = "保存できませんでした。"
        }
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18)
            .fill(Color(red: 0x14 / 255, green: 0x1B / 255,
                        blue: 0x33 / 255)))
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(
                Color(red: 0x39 / 255, green: 0x41 / 255,
                      blue: 0x5F / 255), lineWidth: 1))
    }
}
