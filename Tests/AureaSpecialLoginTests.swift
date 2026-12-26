// Tests for AureaSpecialLogin (2026-12-25):
// wallet-signature login flow, danger stop,
// secret refusal, emergency stop.
import Foundation

expectEqual(AureaSpecialLogin.detect(
    "Connect your wallet to manage your DEX"),
    .walletLogin)
expectEqual(AureaSpecialLogin.detect(
    "ウォレットでログイン"), .walletLogin)
expectEqual(AureaSpecialLogin.detect(
    "Signature request: sign message"),
    .walletSignMessage)
expectEqual(AureaSpecialLogin.detect(
    "今日の天気は晴れです"), .none)
expectEqual(AureaSpecialLogin.detect(""), .none)

// Danger wins over login vocabulary.
expectEqual(AureaSpecialLogin.detect(
    "Connect wallet then approve token allowance"),
    .dangerAssetOrPermission)
expectEqual(AureaSpecialLogin.detect(
    "ウォレット署名：送金を確認"),
    .dangerAssetOrPermission)
expectEqual(AureaSpecialLogin.detect(
    "パスワードを入力"), .passwordEntry)
expectEqual(AureaSpecialLogin.detect(
    "パスキーでログイン"), .passkeyOrOtp)

// Full flow: ask -> open -> wait -> resume.
let ask = AureaSpecialLogin.next(
    step: .idle, kind: .walletLogin)
expectEqual(ask.step, .askUser)
expect(ask.message.contains("ウォレットでログインしますか？"))
expect(ask.openWalletUrl == nil)

let open = AureaSpecialLogin.next(
    step: .askUser, kind: .walletLogin,
    userApproved: true)
expectEqual(open.step, .openWallet)
expectEqual(open.openWalletUrl, "metamask://")
expect(open.message.contains("署名だけあなたが"))

let wait = AureaSpecialLogin.next(
    step: .openWallet, kind: .walletSignMessage)
expectEqual(wait.step, .waitingUserSign)
expect(!wait.resumeOriginalTask)

let resume = AureaSpecialLogin.next(
    step: .waitingUserSign, kind: .none,
    signCompleted: true)
expectEqual(resume.step, .returnedResume)
expect(resume.resumeOriginalTask)
expect(resume.message.contains("元の画面に戻って"))

// Denied / emergency stop / danger never open wallet.
let denied = AureaSpecialLogin.next(
    step: .askUser, kind: .walletLogin,
    userApproved: false)
expectEqual(denied.step, .denied)
expect(denied.openWalletUrl == nil)

let estop = AureaSpecialLogin.next(
    step: .askUser, kind: .walletLogin,
    userApproved: true, emergencyStopped: true)
expectEqual(estop.step, .blockedEmergencyStop)
expect(estop.openWalletUrl == nil)

let danger = AureaSpecialLogin.next(
    step: .askUser, kind: .dangerAssetOrPermission,
    userApproved: true)
expectEqual(danger.step, .blockedDanger)
expect(danger.message.contains("署名しないで"))
expect(danger.openWalletUrl == nil)

// Secrets refused.
expect(AureaSpecialLogin.looksLikeSecret(
    "0x" + String(repeating: "a", count: 64)))
expect(AureaSpecialLogin.looksLikeSecret(
    "legal winner thank year wave sausage worth "
    + "useful legal winner thank yellow"))
expect(!AureaSpecialLogin.looksLikeSecret(
    "ウォレットでログインしたい"))
expectEqual(AureaSpecialLogin.guardInput(
    "0x" + String(repeating: "b", count: 64))?.step,
    .blockedSecret)
expect(AureaSpecialLogin.guardInput("ログインして") == nil)

expectEqual(AureaSpecialLogin.walletLink("Trust Wallet"),
            "trust://")
expectEqual(AureaSpecialLogin.walletLink("unknown"),
            "metamask://")
