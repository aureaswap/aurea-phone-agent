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
    @State private var mailNameInput = ""
    @State private var copied = ""
    // Build 100: show 確認中 until the first refresh
    // lands, instead of flashing a false 準備中.
    @State private var loaded = false
    @State private var planCard:
        AureaPlanCard.State? = nil
    @Environment(\.openURL) private var openURL

    var body: some View {

        sheetBody.aureaSheetChrome()

    }

    private var sheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "gift.fill")
                        .font(.title2).foregroundStyle(Aurea.gold)
                    Text("あなたのアフィリエイトコードと"
                        + "エージェントメール")
                        .font(.headline).foregroundStyle(Theme.ink)
                }

                // Moving plush 3D cast above the affiliate
                // code (user order 2026-12-27).
                Plush3DView(compact: true)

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
            if let planCard {
                Text(planCard.inviteLine)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "affiliate-invite-progress")
                Text(planCard.inviteNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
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
            case .walletLinkRequired:
                Text("コード発行にはウォレット連携が"
                    + "必要です。Webで連携すると、"
                    + "ここにあなたのコードが表示されます。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Link(destination: URL(
                    string: "https://aureaswap.com/ai")!) {
                    Label("Webでウォレットを連携する",
                          systemImage: "arrow.up.right.square")
                        .frame(minHeight: 44)
                }
                Button("コードを再確認する") {
                    Task { await refresh() }
                }
                .disabled(busy)
                .frame(minHeight: 44)
            case .preparing:
                Text("コードの発行は準備中です。"
                    + "サインイン済みなら、この画面で"
                    + "再確認できます。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                Button("コードを再確認する") {
                    Task { await refresh() }
                }
                .disabled(busy)
                .frame(minHeight: 44)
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
                Text("エージェント専用のアドレスです"
                    + "（表示名「AUREA Agent」）。")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            case .notIssued:
                Text("まだ未発行です。この画面で名前を"
                    + "入力して予約すると、あなたの"
                    + "アドレスが発行されます。")
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                HStack(spacing: 6) {
                    TextField("名前（例: your-name）",
                              text: $mailNameInput)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("mail-name")
                    Text("@aureamail.com")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Text("3〜30文字の英小文字・数字・"
                    + "「.」「_」「-」（先頭と末尾は英数字）。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button(busy ? "発行中…"
                       : "この名前で予約して発行する") {
                    Task { await reserveMail() }
                }
                .disabled(busy)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(InstrumentKey(fill: Theme.hero))
                .font(.subheadline.bold())
                .accessibilityIdentifier("mail-reserve")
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
        planCard = await client.planCardState()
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

    private func reserveMail() async {
        busy = true
        defer { busy = false }
        let result = await client.reserveMail(mailNameInput)
        notice = result.message
        if case .issued = result { mailNameInput = "" }
        await refresh()
    }

    private func bind() async {
        busy = true
        defer { busy = false }
        notice = await client.bindCode(bindInput).message
        bindInput = ""
        await refresh()
    }
}

/// Prominent agent-mail card (2026-12-25): shown at the
/// top of その他 and on the profile, so the agent's own
/// address (名前@aureamail.com / AUREA Agent) is visible
/// at a glance. Issued: address + copy + share.
/// Not issued: in-app name reserve. Not signed in:
/// opens the account sheet. Real state only.
struct AureaAgentMailCard: View {
    var openAccount: () -> Void

    private let client = AureaAccountClient()
    @State private var mail: AureaAccountLogic.MailState? = nil
    @State private var nameInput = ""
    @State private var busy = false
    @State private var notice = ""
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "envelope.fill")
                    .font(.title3).foregroundStyle(Aurea.gold)
                VStack(alignment: .leading, spacing: 2) {
                    Text("エージェント専用メール")
                        .font(.headline).foregroundStyle(Theme.ink)
                    Text("表示名「AUREA Agent」")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                }
                Spacer(minLength: 0)
            }
            switch mail {
            case .issued(let address):
                Text(address)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityIdentifier("agent-mail-card")
                HStack(spacing: 10) {
                    Button {
                        UIPasteboard.general.string = address
                        copied = true
                        notice = "コピーしました。"
                    } label: {
                        Label(copied ? "コピーしました" : "コピー",
                              systemImage: "doc.on.doc")
                            .frame(minHeight: 44)
                    }
                    ShareLink(item: address) {
                        Label("共有",
                              systemImage: "square.and.arrow.up")
                            .frame(minHeight: 44)
                    }
                }
            case .notIssued:
                Text("まだ未発行です。名前を入力すると、"
                    + "この画面でアドレスを発行できます。")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
                HStack(spacing: 6) {
                    TextField("名前（例: your-name）",
                              text: $nameInput)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("agent-mail-name")
                    Text("@aureamail.com")
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Button(busy ? "発行中…"
                       : "この名前で予約して発行する") {
                    Task { await reserve() }
                }
                .disabled(busy)
                .frame(maxWidth: .infinity, minHeight: 44)
                .buttonStyle(InstrumentKey(fill: Theme.hero))
                .font(.subheadline.bold())
                .accessibilityIdentifier("agent-mail-reserve")
            case .signInRequired:
                Text("サインインすると、エージェント専用の"
                    + "アドレス（名前@aureamail.com）を"
                    + "ここに表示します。")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
                Button("サインインして表示する") { openAccount() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .buttonStyle(InstrumentKey(fill: Theme.hero))
                    .font(.subheadline.bold())
                    .accessibilityIdentifier("agent-mail-signin")
            case .preparing:
                Text("エージェントメールは準備中です。")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            case nil:
                Text("確認中…")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            if !notice.isEmpty {
                Text(notice)
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
        .padding(16)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 20,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20,
                                  style: .continuous)
            .strokeBorder(Aurea.gold.opacity(0.55), lineWidth: 1))
        .task { mail = await client.mailState() }
    }

    private func reserve() async {
        busy = true
        defer { busy = false }
        let result = await client.reserveMail(nameInput)
        notice = result.message
        if case .issued = result { nameInput = "" }
        mail = await client.mailState()
    }
}

#endif
