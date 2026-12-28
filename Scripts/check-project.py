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

# Build 111: the message window keeps a visible minimum
# height + top layout priority, and auxiliary bars hide
# while the keyboard is up (real-device report
# 2026-12-26: messages crushed out of the window).
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert '.frame(minHeight: 160, maxHeight: .infinity)' in home_src
assert '.layoutPriority(3)' in home_src
assert home_src.count('!composerFocused') >= 4
assert 'onChange(of: composerFocused)' in home_src
print('Build 111 message window priority: PASS')

# Build 112: chat must not read as offline when the guest
# allowance / one domain / a slow answer is the real cause
# (real-device report 2026-12-26 22:03).
client_src = (root/'Sources/Core/AureaServerClient.swift').read_text()
assert 'X-Aurea-Client' in client_src
assert 'aureaagent.com/api/guest-chat' in client_src
assert client_src.count('timeout: 60') >= 3
print('Build 112 chat offline guard: PASS')

# Build 113: per-agent PCs/browsers (preparing,
# 2026-12-27) — same shape as the Web core, in the
# top-left menu, every machine 準備中・未接続,
# registration never online, state-changing work
# waits for approval, emergency stop wired to the
# app-wide stop, state stored on-device only.
fleet_core = (root/'Sources/Core/AureaAgentFleet.swift').read_text()
for word in ['エージェントごとのPC・ブラウザ', 'ヴェルト',
             'ボルト', 'ナイト教授', '準備中・未接続',
             'markVerifiedOnline', 'awaitingApproval',
             'secret_field_rejected', 'not_owned_by_agent',
             'aurea_agent_fleet_state_v1']:
    assert word in fleet_core, word
assert fleet_core.count('": [') == 16
fleet_view = (root/'Sources/App/AureaAgentFleetView.swift').read_text()
for ident in ['agent-fleet-emergency', 'agent-fleet-switch-',
              'agent-fleet-add-', 'agent-fleet-delegate-',
              'agent-fleet-approve-']:
    assert ident in fleet_view, ident
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert 'showAgentFleet' in home_src
assert 'AureaAgentFleetView(' in home_src
assert 'case "agentFleet":' in home_src
menu_src = (root/'Sources/Core/AureaMenuLabels.swift').read_text()
assert '"agentFleet":' in menu_src
assert 'MenuItem(id: "agentFleet"' in menu_src
assert (root/'Tests/AureaAgentFleetTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
 )['CFBundleVersion'] in ('113', '114', '115', '116', '117', '118', '119', '120', '121', '122', '123', '124')
print('Build 113 agent fleet (menu, preparing, approval, stop): PASS')

# Build 114: 作業ログ履歴 (2026-12-27) — real records
# only (iPhone work log + notices + AgentFleet queue),
# status filters with counts, UTC-only times, device
# per row, Windows 準備中・未接続 until a verified
# connection, secrets masked before storage/display.
hist_core = (root/'Sources/Core/AureaWorkLogHistory.swift').read_text()
for word in ['作業ログ履歴', '全部', '実行中', '完了',
             '失敗', '承認待ち', '準備中・未接続',
             'utcText', 'windowsNotice', 'AureaSecretRedactor']:
    assert word in hist_core, word
assert 'JST' not in hist_core
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
for ident in ['worklog-filter-', 'worklog-windows',
              'worklog-row-', 'AureaWorkHistory.build']:
    assert ident in home_src, ident
assert 'finishTask' in fleet_core
assert 'createdAt' in fleet_core
assert (root/'Tests/AureaWorkLogHistoryTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('114', '115', '116', '117', '118', '119', '120', '121', '122', '123', '124')
print('Build 114 work log history (filters, UTC, devices, windows preparing): PASS')

# Build 115: offline / confidential mode
# (2026-12-27, preparing) -- NWPathMonitor
# detection, explicit banner, confidential never
# falls back to cloud, held work proposed for
# approval after reconnect (never auto-run),
# model package accepted only after hash/size/RAM/
# telemetry validation + approval. Public copy
# says only AUREA AIモデル.
offline_core = (root/'Sources/Core/AureaOfflineMode.swift').read_text()
for word in ['オフライン中・外部送信なし', '機密モード',
             'モデル未導入・準備中', 'AUREA AIモデル',
             '自動では実行しません', 'holdForApproval',
             'telemetry_unverified', 'hash_mismatch',
             'ram_insufficient', 'mayResendHeld']:
    assert word in offline_core, word
conn = (root/'Sources/App/AureaConnectivity.swift').read_text()
for word in ['NWPathMonitor', 'AureaOfflineModelStore',
             'packageInstalled', 'runtimeReady']:
    assert word in conn, word
engine_src = (root/'Sources/App/AureaAgentEngine.swift').read_text()
for word in ['confidentialMode', 'offlineBanner',
             'AureaOfflineMode.decide',
             'mayResendHeld']:
    assert word in engine_src, word
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert 'offline-mode-bar' in home_src
assert 'confidential-mode-toggle' in home_src
settings_src = (root/'Sources/App/AureaAgentView.swift').read_text()
assert 'settings-confidential-mode' in settings_src
assert 'settings-offline-model' in settings_src
assert (root/'Tests/AureaOfflineModeTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
 )['CFBundleVersion'] in ('115', '116', '117', '118', '119', '120', '121', '122', '123', '124')
print('Build 115 offline/confidential mode (preparing): PASS')

# Build 116: connector prune 1,184 -> 528
# (2026-12-27) -- same prune as the web catalog:
# core 64 (25 available / 27 key / 12 preparing) +
# catalog 464 (452 preparing + 12 public-read
# available) = 528 (37 / 27 / 464), logos shown 189.
import re as _re
_cat = (root/'Sources/Core/AureaConnectCatalog.swift').read_text()
assert len(_re.findall(r'AureaConnectItem\(id:', _cat)) == 64
assert len(_re.findall(r'state: \.available, path:', _cat)) == 25
assert len(_re.findall(r'state: \.key, path:', _cat)) == 27
assert len(_re.findall(r'state: \.preparing, path:', _cat)) == 12
_extra = (root/'Sources/Core/AureaConnectCatalogExtra.swift').read_text()
_rows = [l for l in _extra.splitlines()
         if _re.match(r'x[0-9a-f]{10}\|', l)]
assert len(_rows) == 464
assert sum(1 for l in _rows if l.endswith('|ok')) == 12
assert '連携コネクタ（528件）' in (
    root/'Sources/Core/AureaPreparingHub.swift').read_text()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('116', '117', '118', '119', '120', '121', '122', '123', '124')
print('Build 116 connector prune 528 (37/27/464): PASS')

# Build 117: local AI client (2026-12-27,
# preparing) -- loopback / home-LAN endpoint only,
# credentials-in-URL and external hosts refused,
# secret-looking text never sent, probe
# /v1/models + /api/tags, chat
# /v1/chat/completions, confidential/offline
# conversation answered locally or held, never
# the cloud. Public copy says only AUREA AIモデル.
local_core = (root/'Sources/Core/AureaLocalAiClient.swift').read_text()
for word in ['ローカルAI（自宅内）', '未接続・準備中',
             'AUREA AIモデル', 'クラウドへは',
             'credentials_in_url', 'host_not_local',
             'secretBlocked', '/v1/models', '/api/tags',
             '/v1/chat/completions',
             'willPerformHTTPRedirection']:
    assert word in local_core, word
engine_src = (root/'Sources/App/AureaAgentEngine.swift').read_text()
for word in ['localAiUrl', 'AureaLocalAiClient.chat',
             'aurea.localAiUrl']:
    assert word in engine_src, word
settings_src = (root/'Sources/App/AureaAgentView.swift').read_text()
assert 'settings-local-ai-url' in settings_src
assert 'settings-local-ai-state' in settings_src
assert (root/'Tests/AureaLocalAiClientTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('117', '118', '119', '120', '121', '122', '123', '124')
print('Build 117 local AI client (LAN only, preparing): PASS')

# Build 118: button collapse (2026-12-27) -- the
# auxiliary button rows (suggestions / screen
# share / workbar / AI suggestions) live behind
# one 「できること」toggle, closed by default.
# Composer / emergency row / bottom nav stay
# always visible.
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
for word in ['showExtraButtons', 'extraButtonsToggle',
             'できること', 'extra-buttons-toggle']:
    assert word in home_src, word
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('118', '119', '120', '121', '122', '123', '124')
print('Build 118 button collapse: PASS')

# Build 119: link extraction stops before Japanese
# text (2026-12-27) -- a URL followed directly by
# 、予報発表 must not swallow it into the link.
line_src = (root/'Sources/Core/AureaChatLineUi.swift').read_text()
assert 'A-Za-z0-9' in line_src
assert '[^\\s<>' not in line_src
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('119', '120', '121', '122', '123', '124')
print('Build 119 link extraction: PASS')


# Build 120: smartphone improve-7 phone side
# (2026-12-27, preparing) -- remembered app recipes
# (templates + taught, share opt-in, no personal
# info), frequency-capped proactive suggestions
# (OFF-able, location consent), voice barge-in /
# backchannel with the fixed オーリア reading, and
# the offline minimum (memo / reminder / plain
# conversation, sync only after reconnect +
# approval). Execution rides the existing engine;
# approval gate and emergency stop unchanged.
improve7_core = (root/'Sources/Core/AureaImprove7.swift').read_text()
for word in ['ロピアでいつもの', '業務スーパーでいつもの',
             'shareOptIn', 'containsPersonalInfo',
             'locationNoConsent', 'dailyCap',
             '自然で人間らしい声', 'オーリア',
             'keepSpeakingBackchannel', 'stopNow',
             'pendingSync', 'maySync', 'handleLocal']:
    assert word in improve7_core, word
improve7_view = (root/'Sources/App/AureaImprove7View.swift').read_text()
for word in ['improve7-sheet', 'improve7-save-recipe',
             'improve7-suggest-toggle',
             'improve7-barge-toggle', 'improve7-memo']:
    assert word in improve7_view, word
home_src = (root/'Sources/App/AureaChatHomeView.swift').read_text()
assert 'showImprove7' in home_src
assert 'AureaImprove7.matchRecipe' in home_src
assert 'AureaImprove7.handleLocal' in home_src
assert '"improve7"' in (root/'Sources/Core/AureaMenuLabels.swift').read_text()
assert (root/'Tests/AureaImprove7Tests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('120', '121', '122', '123', '124')
print('Build 120 smartphone improve-7 (preparing): PASS')


# Build 121: phone backend storage wiring
# (2026-12-28, preparing) -- agentInbox /
# agentNotifications / schedule save+list+delete
# against the Portal login-gated storage APIs.
# Consent is explicit, saving never starts
# execution, receipts stay on-device, and the menu
# items stay preparing until signed-in real-device
# E2E passes.
pb_core = (root/'Sources/Core/AureaPhoneBackend.swift').read_text()
for word in ['agent-inbox', 'agent-notifications',
             'agent-schedule', 'waiting_user',
             'consentLabel', '実行は始まりません',
             'decodeReceipts', 'errorLine']:
    assert word in pb_core, word
pb_client = (root/'Sources/Core/AureaServerClient.swift').read_text()
for word in ['phoneBackendList', 'phoneBackendSave',
             'phoneBackendDelete']:
    assert word in pb_client, word
pb_section = (root/'Sources/App/AureaPhoneBackendSection.swift').read_text()
for word in ['phone-backend-title-', 'phone-backend-consent-',
             '保存しました', '削除しました']:
    assert word in pb_section, word
for view, kind in [
        ('Sources/App/AureaAgentInboxView.swift', '.inbox'),
        ('Sources/App/AureaAgentNotificationsView.swift',
         '.notifications'),
        ('Sources/App/AureaAgentNextView.swift', '.schedule')]:
    src = (root/view).read_text()
    assert 'AureaPhoneBackendSection(' in src, view
    assert f'kind: {kind}' in src, view
menu_src = (root/'Sources/Core/AureaMenuLabels.swift').read_text()
for item in ['agentInbox', 'agentNotifications', 'schedule']:
    assert f'MenuItem(id: "{item}"' in menu_src, item
assert (root/'Tests/AureaPhoneBackendTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('121', '122', '123', '124')
print('Build 121 phone backend wiring (preparing): PASS')


# Build 122: on-device offline brain
# (2026-12-28, preparing) -- bundled knowledge
# search, conversation, summary, draft, dictionary
# translation, arithmetic and an approval-waiting
# planner, all pure logic with no network. The
# quantized AUREA AIモデル stays not installed;
# modelReady keeps its meaning.
brain_core = (root/'Sources/Core/AureaOfflineBrain.swift').read_text()
for word in ['AureaOfflineBrain', 'searchThreshold',
             '端末内頭脳で回答可', '確認させてください',
             '承認待ち', '実行しません']:
    assert word in brain_core, word
assert 'URLSession' not in brain_core
engine_src = (root/'Sources/App/AureaAgentEngine.swift').read_text()
assert 'AureaOfflineBrain.answer' in engine_src
assert (root/'Tests/AureaOfflineBrainTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('122', '123', '124')
print('Build 122 offline brain (preparing): PASS')


# Build 123: kit-in-Dive (2026-12-28, preparing) --
# local kit + learning kit inside the app, no download.
# Pure logic, no network; submit/sync/train wait for
# approval and offline work is held.
kit_core = (root/'Sources/Core/AureaKitInDive.swift').read_text()
for word in ['AureaKitInDive', 'handleCommand',
             'ローカルキット・学習キット', '品質ゲート通過',
             '学習協力', '間違い登録', '作業パック',
             'テンプレート', 'AUREA AIモデル']:
    assert word in kit_core, word
assert 'URLSession' not in kit_core
assert 'qwen' not in kit_core.lower()
engine_src = (root/'Sources/App/AureaAgentEngine.swift').read_text()
assert 'runKitCommand' in engine_src
assert 'aurea.kitInDiveState' in engine_src
view_src = (root/'Sources/App/AureaAgentView.swift').read_text()
assert 'settings-kit-state' in view_src
assert (root/'Tests/AureaKitInDiveTests.swift').exists()
assert plistlib.loads(
    (root/'Config/Info.plist').read_bytes()
)['CFBundleVersion'] in ('123', '124')
print('Build 123 kit-in-Dive (preparing): PASS')

# Build 124 Dive notifications (2026-12-28): five kinds,
# per-kind/sound ON/OFF, generic bodies, original sound,
# friend decide + profile_set wiring. Push stays preparing.
notify_core = (root/'Sources/Core/AureaDiveNotify.swift').read_text()
for word in ['friendRequest', 'agentReply', 'approval',
             'aurea_receive.wav', 'アプリで確認してください']:
    assert word in notify_core, word
assert 'URLSession' not in notify_core
fin = (root/'Sources/App/FinishNotifier.swift').read_text()
for word in ['postKind', 'postFriendRequest',
             'postMessageReceived', 'postAgentReply',
             'UNNotificationSoundName']:
    assert word in fin, word
friends_view = (root/'Sources/App/AureaFriendsView.swift').read_text()
for word in ['friends_mine', 'friend_decide',
             'message_send', 'messages_list',
             'postFriendRequest', 'postMessageReceived']:
    assert word in friends_view, word
uid_view = (root/'Sources/App/AureaUserIdSearchView.swift').read_text()
assert 'profile_set' in uid_view
notif_view = (root/'Sources/App/AureaAgentNotificationsView.swift').read_text()
for word in ['通知設定', 'テスト通知を出す', '通知を許可する']:
    assert word in notif_view, word
assert (root/'Tests/AureaDiveNotifyTests.swift').exists()
assert (root/'Sources/App/aurea_receive.wav').exists()
print('Build 124 Dive notifications (push preparing): PASS')
