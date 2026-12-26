import re
import plistlib
from pathlib import Path
from xml.etree import ElementTree as ET
root = Path(__file__).resolve().parents[1]
assert plistlib.loads((root/'Config/Info.plist').read_bytes())['UIBackgroundModes'] == ['audio','bluetooth-central','screen-capture']
assert plistlib.loads((root/'Config/ScreenRecording.entitlements').read_bytes())['com.apple.developer.screen-recording']
kb_plist = plistlib.loads((root/'KeyboardExtension/Info.plist').read_bytes())
assert kb_plist['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.keyboard-service'
assert kb_plist['NSExtension']['NSExtensionAttributes']['RequestsOpenAccess'] is True
assert kb_plist['NSAppTransportSecurity']['NSAllowsLocalNetworking'] is True
project=(root/'AdvPilot.xcodeproj/project.pbxproj').read_text()
for plist in ['Config/Info.plist', 'WidgetExtension/Info.plist']:
    configs = [line for line in project.splitlines() if f'INFOPLIST_FILE = {plist};' in line]
    assert len(configs) == 2 and all('SWIFT_OBJC_BRIDGING_HEADER = Sources/App/MuseBridge.h;' in line for line in configs)
defs=re.findall(r'(?m)^  ([0-9A-F]{24}) =', project)
assert len(defs)==len(set(defs))>15
assert set(re.findall(r'\b[0-9A-F]{24}\b',project)) == set(defs)
# Sources/ is one synchronized folder: every Swift file under it is compiled without a per-file reference.
synced=re.search(r'([0-9A-F]{24}) = \{isa = PBXFileSystemSynchronizedRootGroup;[^}]*path = Sources;', project)
assert synced and f'fileSystemSynchronizedGroups = ({synced.group(1)})' in project
assert list((root/'Sources').rglob('*.swift'))
# Core must stay buildable on macOS for Scripts/test.sh: no UI or device frameworks.
for source in (root/'Sources/Core').glob('*.swift'):
    for line in source.read_text().splitlines():
        m=re.match(r'\s*(?:@preconcurrency\s+)?import\s+(\w+)', line)
        assert not m or m.group(1) in ('Foundation','CoreGraphics','CryptoKit','Combine','Security')  # Combine: AureaSafety ObservableObject; Security: AureaServerClient Keychain; both macOS-available, f'{source.name}: import {m.group(1)}'
scheme=ET.parse(root/'AdvPilot.xcodeproj/xcshareddata/xcschemes/AdvPilot.xcscheme')
for ref in scheme.iter('BuildableReference'):
    assert ref.attrib['BlueprintIdentifier'] in defs
names = {plistlib.loads((root/p).read_bytes())['CFBundleDisplayName'] for p in ('Config/Info.plist', 'WidgetExtension/Info.plist', 'KeyboardExtension/Info.plist')}
display = re.search(r'static let display = "([^"]+)"', (root/'Sources/Core/AppName.swift').read_text()).group(1)
assert names == {display}, f'display names differ: {names} vs {display}'
assert re.fullmatch(r'[A-Z][A-Za-z0-9 ]{2,11}', display), display  # Spotlight: typed over HID as ASCII, read back by OCR
assert project.count('ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;') == 2
# Simulator stand-ins are picked by #if in the sources, so the build settings stay the same for both SDKs.
assert 'EXCLUDED_SOURCE_FILE_NAMES' not in project
assert (root/'Sources/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png').exists()
print('App permissions, synchronized sources, Core imports and scheme: PASS')
# English is the source language and Japanese is kept: every string in every catalog has a Japanese translation with the
# same placeholders. Each extension is its own bundle, so it carries its own catalog.
import json
spec = re.compile(r'%(?:\d+\$)?(@|lld|ld|d|lf|f)')
catalogs = {'Sources/App/Localizable.xcstrings', 'Sources/App/InfoPlist.xcstrings', 'Sources/App/AppShortcuts.xcstrings',
            'WidgetExtension/Localizable.xcstrings', 'KeyboardExtension/Localizable.xcstrings'}
assert {str(p.relative_to(root)) for p in root.glob('**/*.xcstrings') if 'build' not in p.parts} == catalogs
for path in catalogs:
    catalog = json.loads((root/path).read_text())
    assert catalog['sourceLanguage'] == 'en', path
    for key, entry in catalog['strings'].items():
        ja = entry.get('localizations', {}).get('ja', {}).get('stringUnit', {}).get('value', '')
        assert ja.strip(), f'{path}: no Japanese for {key!r}'
        assert sorted(spec.findall(key)) == sorted(spec.findall(ja)), f'{path}: placeholders differ for {key!r}'
        assert '完了' not in ja, f'{path}: {key!r}'  # the owner's rule: 「完了」 never appears in the UI
for plist in ['Config/Info.plist', 'WidgetExtension/Info.plist', 'KeyboardExtension/Info.plist']:
    assert plistlib.loads((root/plist).read_bytes())['CFBundleDevelopmentRegion'] == 'en', plist
def entry(object_id):
    return re.search(r'%s = \{[^}]*\}' % object_id, project).group(0)
for target, folder in [('AgentFlickKeyboard', 'KeyboardExtension'), ('AdvPilotWidgets', 'WidgetExtension')]:
    group = re.search(r'\{isa = PBXGroup; path = %s; children = \(([^)]*)\)' % folder, project).group(1)
    refs = [f for f in re.findall(r'[0-9A-F]{24}', group) if 'path = Localizable.xcstrings;' in entry(f)]
    assert len(refs) == 1, folder
    build = re.search(r'([0-9A-F]{24}) = \{isa = PBXBuildFile; fileRef = %s; \};' % refs[0], project).group(1)
    phases = re.search(r'buildPhases = \(([^)]*)\);[^}]*name = %s;' % target, project).group(1)
    assert any('PBXResourcesBuildPhase' in entry(p) and build in entry(p) for p in re.findall(r'[0-9A-F]{24}', phases)), target
info = plistlib.loads((root/'Config/Info.plist').read_bytes())
usage = {k for k in info if k.endswith('UsageDescription')}
assert usage == set(json.loads((root/'Sources/App/InfoPlist.xcstrings').read_text())['strings']), usage
assert all(info[k].isascii() for k in usage), 'usage descriptions are the English source'
# The library shortcut made from the talk App Shortcut is named after its first phrase; the setup looks for it by name.
intent = (root/'Sources/App/TalkIntent.swift').read_text()
assert re.search(r'phrases: \["Talk to \\\(\.applicationName\)"', intent)
phrases = json.loads((root/'Sources/App/AppShortcuts.xcstrings').read_text())['strings']
assert phrases['Talk to ${applicationName}']['localizations']['ja']['stringUnit']['value'] == '${applicationName}に話しかける'
tasks = (root/'Sources/Core/SetupScript+Tasks.swift').read_text()
assert 'AppName.display + "に話しかける"' in tasks and '"Talk to " + AppName.display' in tasks
# Made by hand from the action, it is named after the intent's title instead.
assert 'static let title: LocalizedStringResource = "Talk to AUREA"' in intent and '"Talk to AUREA"' in tasks
assert json.loads((root/'Sources/App/Localizable.xcstrings').read_text())['strings']['Talk to AUREA']['localizations']['ja']['stringUnit']['value'].replace(' ', '') == 'AUREAに話しかける'
print('String Catalogs: English source, Japanese for every string: PASS')
# すぐAUREAを出す入口 (preparing, 2026-12-25): widget
# (home small/medium/large + lock circular/rectangular/
# inline) and the control all open aurea://talk, the app
# lands that URL on the one mic path, emergency stop
# blocks a fresh start in both the controller and the
# shortcut intent, and the in-app guide explains why a
# browser-open overlay cannot exist on iOS.
widget = (root/'WidgetExtension/QuickTalkWidget.swift').read_text()
for family in ['.systemSmall', '.systemMedium', '.systemLarge',
               '.accessoryCircular', '.accessoryRectangular',
               '.accessoryInline']:
    assert family in widget, family
assert widget.count('aurea://talk') >= 5
assert 'struct QuickTalkControl: ControlWidget' in widget
bundle = (root/'WidgetExtension/TalkActivityWidget.swift').read_text()
assert 'QuickTalkWidget()' in bundle and 'QuickTalkControl()' in bundle
assert 'QuickTalkWidget.swift' in project
home = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert 'AureaQuickTalk.isTalkURL(url)' in home
assert 'quickTalkGuideSheet' in home and 'showQuickTalkGuide' in home
core = (root/'Sources/Core/AureaChatUx.swift').read_text()
for word in ['ロック画面', 'アクションボタン', '背面タップ',
             'iOSの仕様でできません']:
    assert word in core, word
controller = (root/'Sources/App/TalkController.swift').read_text()
assert 'AureaQuickTalk.canStart' in controller
assert 'AureaQuickTalk.canStart' in intent
print('Quick-talk entries (widget/control/shortcut/guide, emergency-stop guard): PASS')
# Visible operation (preparing, 2026-12-25): the in-app
# stage mirrors only real engine steps, speed is a
# persisted display choice, and the honest iOS-limit /
# board-route copy stays in Core. No overlay claim.
visible = (root/'Sources/Core/AureaVisibleOperation.swift').read_text()
for word in ['見える操作', '速い操作', '公開APIがなく',
             'AssistiveTouch', 'Bluetoothマウス・キーボード',
             '基板だけでは画面は見えません', '操作ミラー']:
    assert word in visible, word
stage = (root/'Sources/App/AureaVisibleOperationView.swift').read_text()
assert 'cursorarrow' in stage and 'visible-operation-stage' in stage
assert 'AureaBrandMark.faceImageName' in stage
assert 'AureaVisibleOperationView(' in home
assert 'AureaVisibleOperation.shouldShow(' in home
engine = (root/'Sources/App/AureaAgentEngine.swift').read_text()
assert 'visibleAction' in engine
assert 'AureaVisibleAction.kind(forEngineKind: kind)' in engine
settings = (root/'Sources/App/AureaAgentView.swift').read_text()
assert 'operation-speed-' in settings
assert 'setOperationSpeed' in settings
prefs = (root/'Sources/Core/AureaPhonePlus.swift').read_text()
assert 'operationSpeed' in prefs and 'setOperationSpeed' in prefs
assert (root/'Tests/AureaVisibleOperationTests.swift').exists()
print('Visible operation (in-app stage, speed setting, iOS-limit copy): PASS')
# Chat stamps (2026-12-26): composer button + panel
# (history tab / stamp-set tab / store in preparation,
# 4-column grid), 16 official-character stamps with
# words + labels in 16 languages, sent through the
# existing sendGoal path; the history entry carries the
# stamp index so the bubble renders big with the
# existing time / reaction layers.
stamps = (root/'Sources/Core/AureaChatStamps.swift').read_text()
for word in ['おはよう', 'またね', 'スタンプ', '履歴',
             'ストア', '準備中', 'まだ履歴がありません']:
    assert word in stamps, word
assert stamps.count('": [') == 16
for char in ['dragon', 'owl', 'chick', 'goma', 'cat',
             'fox', 'robot', 'eagle', 'golem']:
    name = 'Stamp' + char.capitalize()
    assert (root/'Sources/App/Assets.xcassets'
            / f'{name}.imageset' / f'{name}.jpg').exists(), name
assert 'composer-stamps' in home and 'stampPanel' in home
assert 'stamp-tab-history' in home
assert 'stamp-tab-set' in home
assert 'stamp-store' in home
assert 'sendGoal(word, stampIndex: index)' in home
assert 'stampIndex: entry.stampIndex' in home
assert 'stampIndex' in prefs
assert (root/'Tests/AureaChatStampsTests.swift').exists()
# Stamp binaries travel as Scripts/stamp*.b64 and are
# regenerated (with Contents.json) by the first build
# phase; build108 missed them, so pin the wiring here.
gen = (root/'Scripts/generate-aurea-assets.py').read_text()
assert 'STAMPS' in gen and 'Contents.json' in gen
for char in ['dragon', 'owl', 'chick', 'goma', 'cat',
             'fox', 'robot', 'eagle', 'golem']:
    assert (root/'Scripts'/f'stamp{char}.b64').exists(), char
print('Chat stamps (panel, 16x16 words, store preparing, send path): PASS')
# Autonomous learning +5 (2026-12-26, source only):
# gap refill queue, operation-failure patterns,
# explicit preferences, habit suggestion cards and
# SNS reaction learning live in Core + the existing
# auto-learn sheet, keep their 準備中 marks until
# real-device E2E, learn only from explicit reports
# (secrets refused), and never auto-execute or order
# boosts. Preferences and op-fail warnings ride the
# existing memory payload in AureaServerClient.chat.
autolearn = (root/'Sources/Core/AureaAutoLearn.swift').read_text()
for word in ['答えられなかった質問の補充', '操作失敗パターン',
             '好み・口調・よく使う言い方',
             '時間帯・よく使うアプリの提案', 'SNS投稿の反応',
             'queued', 'learned', 'sourceURL',
             '承認なしに実行しない', '自動実行なし',
             'ブースト注文はしません', '新しい方が勝ちます']:
    assert word in autolearn, word
assert autolearn.count('": [') == 16
learn_view = (root/'Sources/App/AureaAutoLearnView.swift').read_text()
for ident in ['auto-learn-gap-add', 'auto-learn-gap-reset',
              'auto-learn-opfail-add', 'auto-learn-opfail-reset',
              'auto-learn-pref-reset', 'auto-learn-habit-card-',
              'auto-learn-habit-reset', 'auto-learn-sns-add',
              'auto-learn-sns-reset']:
    assert ident in learn_view, ident
assert 'AureaAutoLearn.preparing' in learn_view
prefs_src = (root/'Sources/Core/AureaPhonePlus.swift').read_text()
for fn in ['addAutoLearnGap', 'markAutoLearnGapLearned',
           'addAutoLearnOpFail', 'clearAutoLearnPrefs',
           'clearAutoLearnHabits', 'addAutoLearnSnsPost']:
    assert fn in prefs_src, fn
server = (root/'Sources/Core/AureaServerClient.swift').read_text()
assert 'AureaAutoLearn.payload' in server
assert (root/'Tests/AureaAutoLearnTests.swift').exists()
print('Autonomous learning +5 (gap/opfail/pref/habit/SNS, preparing, payload): PASS')
# Build 110: media card / stamp panel are capped and scroll
# inside, composer + bottom nav keep height first, and the
# earn-routes menu entry opens the real list sheet.
media_card = (root/'Sources/App/AureaMediaCreateCard.swift').read_text()
assert '.frame(maxHeight: 380)' in media_card
assert '.frame(maxHeight: 240)' in media_card
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert '.frame(maxHeight: 200)' in home_src
assert home_src.count('.layoutPriority(2)') == 2
assert 'showEarnRoutes' in home_src
assert 'AureaEarnRoutesView(' in home_src
earn_view = (root/'Sources/App/AureaEarnRoutesView.swift').read_text()
assert 'AureaEarnRoutes.routes' in earn_view
assert 'route.status.rawValue' in earn_view
print('Build 110 card caps + earn routes sheet: PASS')
