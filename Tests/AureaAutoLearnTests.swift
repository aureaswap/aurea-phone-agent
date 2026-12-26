import Foundation

var s = AureaAutoLearn.State()
s = AureaAutoLearn.capture(s, text: "料金の表を作って")
s = AureaAutoLearn.capture(s, text: "ありがとう、助かった")
expect(s.ok == 1 && s.fail == 0, "praise counts success")
expect(s.rate == 100, "rate 100")
expect(s.procs.count == 1 && s.procs[0].ok == 1,
       "procedure recorded")

var s2 = AureaAutoLearn.State()
s2 = AureaAutoLearn.capture(s2, text: "メール文を書いて")
s2 = AureaAutoLearn.capture(s2, text: "違う、もっと短くして")
expect(s2.fail == 1, "correction counts failure")
expect(s2.procs[0].note == "もっと短くして",
       "correction note kept")
expect(s2.rate == 0, "rate 0")

let s3 = AureaAutoLearn.capture(
    AureaAutoLearn.State(), text: "次から料金はUSDで先に見せて")
expect(s3.procs.map { $0.title } == ["料金はUSDで先に見せて"],
       "taught procedure")
expect(AureaAutoLearn.payload(s3, query: "料金")
    .contains { $0.contains("USD") }, "payload recalls")

let secret = AureaAutoLearn.learnProcedure(
    AureaAutoLearn.State(), title: "パスワードはabc123")
expect(secret.procs.isEmpty, "secret never learned")
expect(AureaAutoLearn.State().rate == nil, "no rate yet")

var s4 = AureaAutoLearn.addLoop(AureaAutoLearn.State(),
                                title: "他社の新機能")
s4 = AureaAutoLearn.advanceLoop(s4, index: 0)
expect(s4.loop[0].stage == 1, "loop advances")
s4 = AureaAutoLearn.capture(s4, text: "料金の表を作って")
s4 = AureaAutoLearn.capture(s4, text: "ありがとう")
let back = AureaAutoLearn.decode(AureaAutoLearn.encode(s4))
expect(back.procs.count == s4.procs.count &&
       back.loop == s4.loop && back.ok == 1,
       "codec round trip")

expect(AureaAutoLearn.labels.count == 16, "16 languages")
expect(AureaAutoLearn.labels.values.allSatisfy {
    $0.count == 6
}, "label rows complete")
expect(AureaMenuLabels.label("autoLearn") != "autoLearn",
       "menu label exists")
expect(AureaMenuLabels.item("autoLearn")?.preparing == false,
       "menu item live")

print("AureaAutoLearnTests PASS")
