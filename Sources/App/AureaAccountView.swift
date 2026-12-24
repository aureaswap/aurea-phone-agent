// AUREA Dive: sign-in + own affiliate code / agent
// email sheet (2026-12-23, 準備中, next build after 65).
// Shown from the gift button. Real code/address only
// after sign-in; 未サインイン / 未発行 / 準備中 are shown
// as-is and nothing is fabricated. Copy uses the
// pasteboard, share uses the system share sheet.
#if !LAB_PAD
import SwiftUI
import UIKit

struct AureaAccountView: View {
    var close: () -> Void

    private let client = AureaAccountClient()
    @State private var email = ""
    @State private var password = ""
    @State private var emailCode = ""
    @State private var busy = false
    @State private var notice = ""
    @State private var signedIn = AureaKeychain.signedIn
    @State private var affiliate:
        AureaAccountLogic.AffiliateState = .preparing
    @State private var mail: AureaAccountLogic.MailState =
        .preparing
    @State private var bindInput = ""
    @State private var copied = ""
    // Build 100: show 確認中 until the first refresh
    // lands, instead of flashing a false 準備中.
    @State private var loaded = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "gift.fill")
                        .font(.title2).foregroundStyle(Aurea.gold)
                    Text("あなたのアフィリエイトコードと"
                        + "エージェントメール")
                        .font(.headline).foregroundStyle(Theme.ink)
                }

                if signedIn {
                    if loaded {
                        affiliateSection
                        mailSection
                    } else {
                        Text("確認中…")
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                    Button("サインアウト") {
                        client.signOut()
                        signedIn = false
                        notice = "サインアウトしました。"
                        Task { await refresh() }
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
                } else {
                    signInSection
                }

                if !notice.isEmpty {
                    Text(notice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                        .accessibilityIdentifier("account-notice")
                }
                Button("閉じる") { close() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task { await refresh() }
    }

    private var signInSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(AureaAffiliateFinish.signInGuide
                + "エージェントメールアドレス"
                + "（名前@aureamail.com）も表示します。")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            TextField("メールアドレス", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .frame(minHeight: 44)
                .accessibilityIdentifier("account-email")
            SecureField("パスワード", text: $password)
                .textContentType(.password)
                .frame(minHeight: 44)
                .accessibilityIdentifier("account-password")
            Button(busy ? "サインイン中…" : "サインイン") {
                Task { await signInPassword() }
            }
            .disabled(busy)
            .frame(maxWidth: .infinity, minHeight: 44)
            .buttonStyle(InstrumentKey(fill: Theme.hero))
            .font(.subheadline.bold())
            .accessibilityIdentifier("account-signin")
            Button("Googleでサインイン") {
                signInGoogle()
            }
            .disabled(busy)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(Theme.ink2)
            .accessibilityIdentifier("account-google")
            Button("メールにコードを送る") {
                Task { await requestCode() }
            }
            .disabled(busy)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(Theme.ink2)
            HStack(spacing: 8) {
                TextField("メールに届いたコード", text: $emailCode)
                    .keyboardType(.numberPad)
                    .frame(minHeight: 44)
                Button("コードでサインイン") {
                    Task { await verifyCode() }
                }
                .disabled(busy)
                .frame(minHeight: 44)
            }
            Text("パスワードは保存しません。ログイン情報は"
                + "このiPhoneのKeychainにだけ保存されます。")
                .font(.footnote).foregroundStyle(Theme.ink2)
        }
    }

    private var affiliateSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("あなたの招待コード（6桁、あなた専用）")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            switch affiliate {
            case .issued(let code, let link):
                HStack(spacing: 8) {
                    Text(code)
                        .font(.title2.bold().monospaced())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("affiliate-code")
                    copyButton(code, label: "コードをコピー")
                    ShareLink(item: link) {
                        Label("共有", systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                }
                Text(link)
                    .font(.footnote).foregroundStyle(Theme.ink2)
                HStack(spacing: 8) {
                    TextField("もらった招待コードを入力",
                              text: $bindInput)
                        .autocapitalization(.allCharacters)
                        .frame(minHeight: 44)
                    Button("コードを紐づける") {
                        Task { await bind() }
                    }
                    .disabled(busy)
                    .frame(minHeight: 44)
                }
            case .signInRequired:
                Text("サインインするとコードが表示されます。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            case .preparing:
                Text("コードの発行は準備中です。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }

    private var mailSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("あなたのエージェントメール")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.ink)
            switch mail {
            case .issued(let address):
                HStack(spacing: 8) {
                    Text(address)
                        .font(.body.bold())
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("agent-mail")
                    copyButton(address, label: "アドレスをコピー")
                    ShareLink(item: address) {
                        Label("共有", systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                }
                Text("あなた本人のアドレスです"
                    + "（表示名「AUREA Agent」）。")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            case .notIssued:
                Text("まだ未発行です。名前を予約すると"
                    + "あなたのアドレスが発行されます。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Link(destination: URL(
                    string: "https://aureaswap.com/ai#ai-email")!) {
                    Label("アドレスを予約する",
                          systemImage: "arrow.up.right.square")
                        .frame(minHeight: 44)
                }
            case .signInRequired:
                Text("サインインすると、あなた本人の"
                    + "エージェントメールアドレスを表示します。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            case .preparing:
                Text("エージェントメールは準備中です。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
        }
    }

    private func copyButton(_ value: String, label: String)
        -> some View {
        Button {
            UIPasteboard.general.string = value
            copied = value
            notice = "コピーしました。"
        } label: {
            Label(copied == value ? "コピーしました" : "コピー",
                  systemImage: "doc.on.doc")
                .frame(minHeight: 44)
        }
        .accessibilityLabel(label)
    }

    private func refresh() async {
        signedIn = client.signedIn
        affiliate = await client.affiliateState()
        mail = await client.mailState()
        loaded = true
    }

    /// Build 100: Google sign-in opens the backend
    /// authorize page (google provider enabled, measured
    /// 2026-12-24); the aurea://auth-callback return is
    /// handled in the home view and the token goes
    /// straight to the Keychain. If the redirect is not
    /// allowlisted yet the browser lands on the web site
    /// and email sign-in remains the working route.
    private func signInGoogle() {
        guard let url = client.googleAuthorizeURL else {
            notice = "Googleサインインを開けませんでした。"
                + "メールでのサインインも使えます。"
            return
        }
        notice = "ブラウザでGoogleサインインを"
            + "進めてください。終わるとこのアプリに"
            + "戻ります。戻らない場合はメールでの"
            + "サインインを使ってください。"
        openURL(url)
    }

    private func signInPassword() async {
        busy = true
        defer { busy = false }
        if let error = await client.signInWithPassword(
            email: email, password: password) {
            notice = error
        } else {
            password = ""
            notice = "サインインしました。"
            await refresh()
        }
    }

    private func requestCode() async {
        busy = true
        defer { busy = false }
        notice = await client.requestEmailCode(email: email)
            ?? "メールを送りました。届いたコードを入力してください。"
    }

    private func verifyCode() async {
        busy = true
        defer { busy = false }
        if let error = await client.verifyEmailCode(
            email: email, code: emailCode) {
            notice = error
        } else {
            emailCode = ""
            notice = "サインインしました。"
            await refresh()
        }
    }

    private func bind() async {
        busy = true
        defer { busy = false }
        notice = await client.bindCode(bindInput).message
        bindInput = ""
        await refresh()
    }
}

#endif
