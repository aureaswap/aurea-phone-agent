import Foundation

// Browser search goals (build 21): 「Safariで天気を検索して」 must open
// Safari with the query as type text, not fall through unparsed.
let safari = AureaGoalParser.parse("Safariで天気を検索して")
expectEqual(safari.appName, "Safari", "Safari search opens Safari")
expectEqual(safari.typeText, "天気", "Safari search query")

let katakana = AureaGoalParser.parse("サファリで明日の天気を調べて")
expectEqual(katakana.appName, "Safari", "サファリ normalizes to Safari")
expectEqual(katakana.typeText, "明日の天気", "調べ query")

let chrome = AureaGoalParser.parse("ChromeでAUREAを検索して")
expectEqual(chrome.appName, "Chrome", "Chrome search opens Chrome")
expectEqual(chrome.typeText, "AUREA", "Chrome search query")

let chromeKana = AureaGoalParser.parse("クロームでニュースをググって")
expectEqual(chromeKana.appName, "Chrome", "クローム normalizes to Chrome")

let browser = AureaGoalParser.parse("ブラウザで天気を検索して")
expectEqual(browser.appName, "Safari", "bare ブラウザ means Safari")
expectEqual(browser.typeText, "天気", "ブラウザ search query")

// Existing forms keep working.
let memo = AureaGoalParser.parse("メモを開いてテストと入力して")
expectEqual(memo.appName, "メモ", "compound open+type app")
expectEqual(memo.typeText, "テスト", "compound open+type text")

finish("AureaGoalParserTests")
