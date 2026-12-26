import Foundation

// iOS honest screen-share capability (2026-12-26):
// see + guide + open app after approval; no auto-tap.
expectEqual(AureaIOSAppLaunch.parse("テレグラム動かして")?.id,
            "telegram")
expectEqual(AureaIOSAppLaunch.parse("Telegramを開いて")?.urlString,
            "tg://")
expectEqual(AureaIOSAppLaunch.parse("LINE開いて")?.id, "line")
expect(AureaIOSAppLaunch.parse("Telegramって何？") == nil)
expect(AureaIOSAppLaunch.parse("今日の天気は？") == nil)
expect(AureaIOSAppLaunch.capabilityNote.contains("自動でタップ"))
expect(AureaIOSAppLaunch.capabilityNote.contains("Android"))
expect(AureaIOSAppLaunch.capabilityNote.contains("Windows"))
expectEqual(AureaIOSAppLaunch.watchingStatus, "画面を見ています")
expect(AureaIOSAppLaunch.confirmCardText(
    AureaIOSAppLaunch.parse("テレグラム動かして")!)
    .contains("次どこ押す"))
