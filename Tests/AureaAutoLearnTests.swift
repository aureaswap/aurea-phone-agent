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
    $0.count == 11
}, "label rows complete")
expect(AureaMenuLabels.label("autoLearn") != "autoLearn",
       "menu label exists")
expect(AureaMenuLabels.item("autoLearn")?.preparing == false,
       "menu item live")

// (1) Gap queue: weak -> queued, repeat counted,
// researched -> learned with the source URL kept.
var g = AureaAutoLearn.State()
g = AureaAutoLearn.capture(
    g, text: "量子コンピュータの仕組みは？")
g = AureaAutoLearn.capture(
    g, text: "さっき答えられなかった、調べておいて")
expect(g.gaps.count == 1 &&
       g.gaps[0].status == "queued" &&
       g.gaps[0].weak == 1, "gap queued")
g = AureaAutoLearn.capture(
    g, text: "量子コンピュータの仕組みは？")
expect(g.gaps[0].repeats == 1, "gap repeat counted")
g = AureaAutoLearn.capture(
    g, text: "調べた https://example.com/quantum")
expect(g.gaps[0].status == "learned" &&
       g.gaps[0].researched == 1 &&
       g.gaps[0].sourceURL ==
           "https://example.com/quantum",
       "gap learned with source")
expect(AureaAutoLearn.removeGap(g, index: 0)
    .gaps.isEmpty, "gap delete")
expect(AureaAutoLearn.clearGaps(g).gaps.isEmpty,
       "gap reset")

// (2) Operation-failure pattern + advance warning in
// the payload; display only, nothing executes.
var o = AureaAutoLearn.State()
o = AureaAutoLearn.capture(
    o, text: "LINEで送信に失敗した。" +
        "理由はボタンが見つからない。" +
        "直った手順は検索欄から開く")
expect(o.opFails.count == 1 &&
       o.opFails[0].app == "LINE" &&
       o.opFails[0].reason == "ボタンが見つからない" &&
       o.opFails[0].fix == "検索欄から開く" &&
       o.opFails[0].count == 1, "opfail recorded")
o = AureaAutoLearn.recordOpFailure(
    o, app: "LINE", reason: "ボタンが見つからない")
expect(o.opFails[0].count == 2 &&
       o.opFails[0].fix == "検索欄から開く",
       "opfail count merges, fix kept")
expect(AureaAutoLearn.payload(o, query: "LINEを開いて")
    .contains {
        $0.contains("操作失敗の先回り") &&
        $0.contains("承認なしに実行しない")
    }, "opfail warning in payload")
expect(AureaAutoLearn.clearOpFails(o).opFails.isEmpty,
       "opfail reset")

// (3) Explicit preferences only; newest wins the
// length conflict; work types counted from requests.
var p = AureaAutoLearn.State()
p = AureaAutoLearn.capture(p, text: "返事は短くして")
p = AureaAutoLearn.capture(p, text: "返事は詳しくして")
expect(p.prefs.count == 1 &&
       p.prefs[0].key == "replyLength" &&
       p.prefs[0].value == "詳しく" &&
       p.prefs[0].count == 2, "newest preference wins")
p = AureaAutoLearn.capture(p, text: "太郎と呼んで")
p = AureaAutoLearn.capture(
    p, text: "丁寧に話して")
p = AureaAutoLearn.capture(
    p, text: "「お疲れ様です」って言って")
expect(p.prefs.contains {
    $0.key == "callName" && $0.value == "太郎と呼ぶ"
}, "call name learned")
expect(p.prefs.contains {
    $0.key == "tone" && $0.value == "丁寧に"
}, "tone learned")
expect(p.prefs.contains {
    $0.key == "phrase" && $0.value == "お疲れ様です"
}, "phrasing learned")
expect(AureaAutoLearn.payload(p, query: "こんにちは")
    .contains { $0.contains("返事の長さは詳しく") },
       "preference in payload")
p = AureaAutoLearn.capture(p, text: "料金の表を作って")
p = AureaAutoLearn.capture(p, text: "別の表を作って")
expect(p.workTypes.first {
    $0.name == "表作成"
}?.count == 2, "work type counted")
expect(AureaAutoLearn.clearPrefs(p).prefs.isEmpty &&
       AureaAutoLearn.clearPrefs(p).workTypes.isEmpty,
       "pref reset")

// (4) Hour x app habits: real counts, suggestion
// cards only for that hour, no auto execution.
var h = AureaAutoLearn.State()
h = AureaAutoLearn.capture(
    h, text: "LINEを開いて", hour: 9)
h = AureaAutoLearn.capture(
    h, text: "LINEで送って", hour: 9)
h = AureaAutoLearn.capture(
    h, text: "LINEを開いて", hour: 21)
expect(h.habits.count == 2 &&
       h.habits.first {
           $0.hour == 9 && $0.app == "LINE"
       }?.count == 2, "habit counted per hour")
let cards = AureaAutoLearn.habitSuggestions(h, hour: 9)
expect(cards.count == 1 &&
       cards[0].contains("LINEを2回") &&
       cards[0].contains("自動実行なし"),
       "suggestion card is proposal only")
expect(AureaAutoLearn.habitSuggestions(h, hour: 3)
    .isEmpty, "no card without real counts")
expect(AureaAutoLearn.clearHabits(h).habits.isEmpty,
       "habit reset")

// (5) SNS reactions: reported real numbers only,
// aggregated by post type, best type first.
var n = AureaAutoLearn.State()
n = AureaAutoLearn.capture(
    n, text: "投稿「新機能を公開しました」" +
        "いいね30 閲覧1000 ブックマーク5")
n = AureaAutoLearn.capture(
    n, text: "投稿「どう思いますか？」" +
        "いいね80 閲覧2000 ブックマーク20")
expect(n.snsPosts.count == 2 &&
       n.snsPosts[1].likes == 30 &&
       n.snsPosts[1].views == 1000 &&
       n.snsPosts[1].bookmarks == 5,
       "sns real numbers recorded")
expect(n.ok == 0, "sns report is not praise")
let stats = AureaAutoLearn.snsTypeStats(n)
expect(stats.count == 2 &&
       stats[0].type == "質問型" &&
       stats[0].likes == 80 &&
       stats[1].type == "告知型",
       "sns type aggregation")
expect(AureaAutoLearn.removeSnsPost(n, index: 0)
    .snsPosts.count == 1, "sns delete")
expect(AureaAutoLearn.clearSnsPosts(n)
    .snsPosts.isEmpty, "sns reset")

// Secrets are refused by every new section, and
// state saved before these sections still decodes.
let secretGap = AureaAutoLearn.enqueueGap(
    AureaAutoLearn.State(), question: "パスワードはabc")
expect(secretGap.gaps.isEmpty, "secret gap refused")
let secretSns = AureaAutoLearn.recordSnsPost(
    AureaAutoLearn.State(), title: "apiキーはxyz",
    likes: 1, views: 1, bookmarks: 1)
expect(secretSns.snsPosts.isEmpty, "secret sns refused")
let legacy = AureaAutoLearn.decode(
    "{\"procs\":[],\"loop\":[],\"ok\":2,\"fail\":1," +
    "\"turns\":3,\"lastTopic\":\"料金\",\"lastTs\":1}")
expect(legacy.ok == 2 && legacy.gaps.isEmpty &&
       legacy.opFails.isEmpty && legacy.prefs.isEmpty &&
       legacy.habits.isEmpty && legacy.snsPosts.isEmpty,
       "legacy state decodes")
let roundTrip = AureaAutoLearn.decode(
    AureaAutoLearn.encode(n))
expect(roundTrip.snsPosts == n.snsPosts,
       "sns codec round trip")

print("AureaAutoLearnTests PASS")
