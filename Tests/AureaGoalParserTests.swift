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

// Voice transcript variants (build 22).
let spaced = AureaGoalParser.parse("Safari で 天気 を 検索して")
expectEqual(spaced.appName, "Safari", "spaced voice search opens Safari")
expectEqual(spaced.typeText, "天気", "spaced voice search query")

let kanaVoice = AureaGoalParser.parse("さふぁりで天気を検索して")
expectEqual(kanaVoice.appName, "Safari", "さふぁり normalizes to Safari")
expectEqual(kanaVoice.typeText, "天気", "さふぁり search query")

let safariBack = AureaGoalParser.parse("Safariで戻って")
expectEqual(safariBack.action, "back", "Safariで戻って is back")
expectEqual(safariBack.appName, nil, "Safariで戻って opens nothing")

// Folder goals must not pre-open a nonexistent app (build 22);
// the server folder flow opens ファイル itself.
let folder = AureaGoalParser.parse("ダウンロードフォルダを開いて")
expectEqual(folder.appName, nil, "folder goal opens no app")
let folder2 = AureaGoalParser.parse("仕事フォルダを開いて")
expectEqual(folder2.appName, nil, "named folder goal opens no app")
let fileSearch = AureaGoalParser.parse("ファイルで領収書を検索して")
expectEqual(fileSearch.appName, nil, "file search opens no app")
expectEqual(fileSearch.typeText, nil, "file search types nothing locally")

finish("AureaGoalParserTests")
