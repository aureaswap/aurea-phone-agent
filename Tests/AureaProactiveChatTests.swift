import Foundation

// チャットが代わりに動く: work pickup, conversation
// stays chat, plan card approval marks, blocked text
// keeps the goal, resume words, next-step proposal.

expect(AureaProactiveChat.isWorkRequest(
    "明日の予定をカレンダーに入れといて"),
    "delegate put-in is work")
expect(AureaProactiveChat.isWorkRequest(
    "このメールに返信して"), "reply is work")
expect(AureaProactiveChat.isWorkRequest(
    "ホテルを予約して、確認メールも探して"),
    "book and find is work")
expect(AureaProactiveChat.isWorkRequest(
    "買い物リストを作って"), "make a list is work")
expect(AureaChatReply.intent(
    "請求書の支払いをやって") == .operation,
    "pay delegation routes to operation")

expect(!AureaProactiveChat.isWorkRequest(
    "返信の方法を教えて"), "how-to stays chat")
expect(!AureaProactiveChat.isWorkRequest(
    "今日はいい天気だね"), "small talk stays chat")
expect(!AureaProactiveChat.isWorkRequest(
    "昨日メールに返信してきた"), "past report stays chat")
expect(!AureaProactiveChat.isWorkRequest(
    "短い詩を作って"), "chat creation stays chat")
expect(!AureaProactiveChat.isWorkRequest("やって"),
       "bare yatte is resume, not a goal")
expect(AureaChatReply.intent("天気を教えて")
        == .conversation, "question stays conversation")
expect(AureaChatReply.intent(
    AureaProactiveChat.resumeChoice) == .operation,
    "resume choice hidden while emergency-stopped")

let card = AureaProactiveChat.planCard(
    "メールを開いて、それから返信を送信して")
expect(card.contains("代わりにやります"), "plan card head")
expect(card.contains("承認が必要"), "approval step marked")
expect(card.contains("承認なしでは実行しません"),
       "approval gate stated")
expect(card.contains("緊急停止"), "emergency stop stated")

let blocked = AureaProactiveChat.blockedText(
    .screenShareOff, goal: "メールに返信して")
expect(blocked.contains("画面共有を始める"),
       "last one tap named")
expect(blocked.contains("メールに返信して"),
       "goal kept in blocked text")
expect(blocked.contains("始めて"), "resume word named")
expect(AureaProactiveChat.isResumeCommand("始めて"),
       "resume word")
expect(AureaProactiveChat.isResumeCommand("もう一度やって"),
       "retry word")
expect(!AureaProactiveChat.isResumeCommand(
    "メールを開いて"), "goal is not a resume word")

expect(AureaProactiveChat.resultNextStep(success: true)
    .contains("次の一手"), "success proposes next")
expect(AureaProactiveChat.resultNextStep(success: false)
    .contains("もう一度やって"), "failure proposes retry")
