import Foundation

// AI電話 (準備中): parse -> confirm card -> approval
// report. No dial / charge anywhere here.

expect(AureaAiPhoneCall.isCallInstruction(
    "○○に電話して予約して"))
expect(!AureaAiPhoneCall.isCallInstruction(
    "電話番号を教えて"))
expect(!AureaAiPhoneCall.isCallInstruction(
    "電話とは何ですか"))

let draft = AureaAiPhoneCall.parse(
    "さくら医院に電話して、明日の予約をして")
expectEqual(draft?.recipient, "さくら医院")
expectEqual(draft?.number, nil)
expect(draft?.purpose.contains("予約") == true)
expect(draft?.isComplete == false)
expect(draft?.missingLine.contains("電話番号") == true)

let filled = draft.flatMap {
    AureaAiPhoneCall.fillNumber($0, from: "03-1234-5678")
}
expectEqual(filled?.number, "03-1234-5678")
expect(filled?.isComplete == true)

let withNumber = AureaAiPhoneCall.parse(
    "さくら医院 03-1234-5678 に電話して予約して")
expectEqual(withNumber?.number, "03-1234-5678")

let card = AureaAiPhoneCall.confirmCardText(filled!)
expect(card.contains("相手: さくら医院"))
expect(card.contains("番号: 03-1234-5678"))
expect(card.contains("1.0クレジット/通話"))
expect(card.contains("$15.80"))
expect(card.contains("準備中"))

let report = AureaAiPhoneCall.approvedReport(filled!)
expect(report.contains("まだ電話はかけていません"))
expect(report.contains("課金もされていません"))
expect(AureaAiPhoneCall.cancelledText
    .contains("発信も課金もしていません"))
