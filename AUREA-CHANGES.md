# AUREA Phone Agent — fork changes (2026-12-18)

Based on MuseDive for iPhone (Apache-2.0, Copyright 2026 notef; see LICENSE/NOTICE).
Changes by AUREA:
- API base replaced with https://aureaagent.com; Muse VM hosts removed from allowlists.
- Gadget SDK token is never sent (MuseBridge refresh body).
- Relay bridge origin configured to https://aureaagent.com/api/phone-agent
  (Config/AdvPilot.xcconfig, header X-Aurea-Phone-Key).
- Added Sources/Core/AureaSafety.swift: per-category approval gate ON/OFF
  (default ON), uncensored-mode toggle (default OFF, local only), emergency
  stop, password-screen typing refusal, screenshot hash-and-discard.
- Tap path wired through the gate (PhoneController+Tap.swift);
  dangerous taps return needs_approval unless aurea_approved=true.
Product name: AUREA Phone Agent. No Muse/Meta trademarks used as product name.
- Replaced the avatar renderer: ThirdParty/MusePixel/muse_pixel.c is an
  original AUREA clean-room implementation (Apache-2.0) written from the
  muse_pixel.h API specification only. The upstream SDK avatar is outside
  the Apache-2.0 grant, so Scripts/fetch-muse-pixel.sh no longer fetches
  it; it only verifies the in-repo file exists.
- 2026-12-20 UI/UX: chat-centered home (Sources/App/AureaChatHomeView.swift).
  Top bar = menu / Vert logo + AUREA + work state + 準備中 / voice call +
  affiliate gift (準備中 sheet, no code issued yet). Rounded composer
  (+ menu / mic / send) and five-item bottom nav (チャット/音声/準備・停止/
  履歴/設定). Approval is now a bottom sheet card (内容・詳細・許可/許可しない,
  swipe-dismiss disabled) instead of an alert; gate, billing (0.01 credit
  on start, logged-in only) and emergency stop (always on screen) are
  unchanged. AureaAgentView is now the 承認と安全・ログイン settings screen
  sharing the same engine instance from MainView. CFBundleVersion 11 -> 22
  (build 21 was the last distributed build).
- 2026-12-20 action-safety layer (original implementation, design
  only): Sources/Core/AureaActionGuard.swift +
  Tests/AureaActionGuardTests.swift, wired into
  AureaAgentEngine and PhoneController+Tap.
  1. Approval bound to one concrete action (kind/target/coords/
     argument hash) and the observed screen hash, single-use,
     120s expiry; screen change expires it. The tap executor now
     consumes a single-use registry token — the old
     aurea_approved=true flag is no longer accepted.
  2. Pre-execution observation match: fresh snapshot must still
     contain the target at the observed place (coordinate-only
     targets require the whole screen hash to match), otherwise
     execution is refused and the loop re-observes (capped).
  3. Idempotency ledger per run intent + action: unknown outcomes
     (dangerous action executed/dispatched without a verified
     effect) are never auto-retried; they reconcile against a
     fresh observation and otherwise stop as unknown.
  4. Completion requires recorded evidence (observation hash,
     verified-effect record, execution log hash); evidence-free
     "done" is refused.
  5. Credential stays in the Keychain and is read only by the
     network router (AureaServerClient.post) to attach the header;
     signedIn no longer reads the value. Goal text and screen
     labels are secret-redacted before the judgement prompt, and
     every log line is redacted at the sink
     (AureaSecretRedactor). Text the user asked to type is sent
     as-is; password fields remain refused.
  Scripts/check-project.py Core import allowlist now includes
  Security (Keychain, macOS-available) so test.sh can compile
  Core. Preparing state unchanged, no announcement, no IPA
  distribution in this change.
- 2026-12-20 build 23 (Android v26 parity, preparing, no
  announcement, no IPA distribution in this change):
  Sources/Core/AureaPhonePlus.swift + Tests/AureaPhonePlusTests.swift.
  Voice persona yamato (default) / mio persisted, applied as a
  pitch/rate offset in ReplySpeaker (spoken AUREA stays オーリア);
  settings section in AureaAgentView (persona tap-to-switch with
  spoken confirmation, continuous-conversation toggle default OFF,
  clear history). Chat history persisted on-device only
  (30 entries x 500 chars, secret-redacted before storage),
  restored on the chat home; user goals and terminal run results
  are recorded. Continuous conversation re-listens 900ms after a
  finished run, never after emergency stop / while running or
  awaiting approval, capped at 20 turns. Approval sheet shows the
  Japanese category, single-use wording and a live 120s countdown;
  expiry auto-rejects in the engine (same deadline as the grant
  TTL). Screen-share loss mid-run shows a re-consent notice
  (consent is single-use; never silently restarted).
  CFBundleVersion 22 -> 23. Swift not compiled in the Linux VM
  (no toolchain); verified by Scripts/check-project.py PASS and a
  Python mirror of the pure-logic test cases. Real-device check
  still required before any distribution.
- 2026-12-20 build 24 (preparing, no announcement, no IPA
  distribution in this change): the build 23 parity layer was not
  in the distributed build 23 IPA (verified: no yamato/mio strings
  in the IPA binary), so CFBundleVersion 23 -> 24 (extensions
  aligned 11 -> 24) and six gaps fixed in source:
  1. approved_bindings wiring: the server approval_binding is
     captured on user approval and sent back exactly once on the
     next request (120s freshness); approved_labels are likewise
     single-transmission instead of persisting for the whole run.
  2. Approval sheet decisions are ID-checked (a stale tap after
     the 120s timeout cannot decide the next approval) and a
     second approval request never overwrites a live one.
  3. voice_persona (yamato default / mio) is sent with each
     server judgement request, matching the persona comment.
  4. Continuous conversation: hitting the 20-turn cap no longer
     resets the counter (which restarted listening forever); a
     manual instruction starts a fresh count.
  5. Chat history renders live from preferences (redacted, 30
     cap): clearing history clears the screen, and a raw secret
     in a goal is never shown back.
  6. Screen-share re-consent: user-stopped is judged from the
     preparation phase (not engine.running), and the notice
     carries a re-grant button.
  Verified by Scripts/check-project.py PASS and a Python mirror
  of the binding logic; Swift NOT compiled in the Linux VM (no
  toolchain, no GitHub auth here) — IPA build via GitHub Actions
  (xcode-27 workflow in .github/workflows/build-unsigned-ipa.yml)
  and real-device check still required. Preparing state kept.

## Build 31 (2026-12-22, preparing)
- Fix duplicated reply bubbles seen on device in build 30: chat
  replies were appended to both persisted history and the
  operation log, and the transcript renders both. Replies now go
  to history only; the terminal reason goes to history XOR log.
- AureaChatHistory.append drops a consecutive identical assistant
  reply (repeat after a user message and repeated user messages
  are kept), with cases in AureaPhonePlusTests.
- Emergency stop / release buttons get a 44pt minimum tap height
  and a full capsule hit shape (the ~30pt target missed taps).
- Version 31 (app, keyboard, widget). Runs 59 and 60 failed before
  starting (hosted xcode-27 runner not acquired in 15m each);
  this entry retriggers the build again. Real-device check still required.
- Builds 51-61: offline resend queue, attachment preview,
  typing state machine, settings copy, voice picker, history
  confirm, human error lines, on-device perf log, regression
  tests, and a ReplayKit broadcast upload extension with an
  in-app share sheet (preparing). Run 66 queued over 15m
  without a runner; this entry retriggers the build.
- Build 61 run 69 queued over 15m without a runner;
  this entry retriggers the build again.

<!-- build62 retrigger -->

<!-- build62 retrigger 2 -->

## Build 64 (2026-12-23, preparing)
- Voice display names only: 自然で人間らしい声（既定） /
  明るい声 / 落ち着いた声 / 自分の声（準備中、disabled).
  Internal ids never on screen; legacy saved values migrate
  (yamato -> natural, mio -> bright) and are rewritten.
  Profiles per 2026-12-23 spec; device TTS fallback uses
  near-normal rate, pitch never pushed up, peak cap 0.92.
  Selecting a voice speaks the short preview (オーリア).
- Pin/quote are icon+label chips (44pt, pinned gold
  fill/frame, ピン留め中); read receipt stays plain text;
  long-press menu stays emoji-only.
- Server clarify choices render as chips under the latest
  assistant bubble (tap sends via the normal path, dashed
  自分で書く focuses the composer, disabled while sending,
  operation choices hidden during emergency stop).
- Connect cards: measured 作業時間 N秒 above the bubble,
  card under it (mark/name/state pill/desc/steps/place),
  preparing button disabled with alt link, available opens
  action_url (same-site/https AUREA domains only). Partner
  card: prefilled site URL + ID + secure password +
  consent (default OFF, no plain text, password never in
  chat, no entry during emergency stop, save preparing).
  Guide row 返事待ち・実行中・完了 and place switcher
  サーバー / PC連携（準備中）.
- Version 64 (app, keyboard, widget, broadcast).
  Preparing state kept, no announcement, no uninstall.

## Build 91 (2026-12-24, preparing)
- Readable profile / place UI from the approved 390x844
  sample (aurea-smartphone-ui-readable-2026-12-24):
  Sources/App/AureaProfileReadableView.swift (rounded
  24pt cards, 18pt padding, 47pt rows, one-line pills,
  gold selected tab). Profile card (real agent name /
  image, dedicated mail shown after sign-in), plan card
  (weekly free percent + bar only from the real
  credit_weekly_free_state reply, otherwise guidance
  text, no invented percent), credit row (real balance
  only), menu rows (連携102件 / agent mail 利用可能 /
  phone / skills / PC link / screen share / translation,
  unfinished items 準備中).
- Bottom nav is now the sample four tabs
  チャット/場所/プロフィール/その他. Voice, prepare/stop,
  history, search and settings stay reachable from
  その他 and the top bar; emergency stop unchanged.
- Top bar: search button moved to その他 so AUREA and
  the 準備中 pill stay on one line; name and work state
  are lineLimit(1) with a scale floor.
- Version 91 (app, keyboard, widget, broadcast, share).
  Preparing state kept, no announcement, no public
  distribution, no uninstall.

<!-- build91 retrigger -->

## Build 92 (2026-12-24, preparing)
- Emergency stop button smaller: visual capsule 44pt ->
  36pt high, horizontal padding 16 -> 12, slightly
  stronger red fill for visibility. Tap target stays
  44pt (outer frame + content shape). No confirm /
  long-press existed and none was added; stopped-state
  full-width clear bar (56pt) and work-state display
  unchanged. Version 92 (all targets).

## Build 93 (2026-12-24, preparing)
- Chat centre is conversation-first (Android parity,
  user order 2026-12-24 13:15 JST): top-bar dragon
  40pt -> 32pt, welcome guide compact and shown only
  before the first message, so user/AUREA messages and
  the AUREAが入力中… row (small dragon + one-line
  capsule) own the centre area. History, send and voice
  paths unchanged.
- Chips never break vertically: suggestion / welcome /
  pin / quote chips are one-line nowrap; clarify/connect
  choices moved from an adaptive grid to a one-row
  horizontal scroll. Welcome example labels shortened
  (full text still fills the composer).
- Bottom labels cannot truncate: emergency-stop and
  clear-bar labels one line (capsule 36pt / tap 44pt /
  clear bar 56pt unchanged), tab labels shrink to 0.75
  instead of clipping, composer field takes the
  flexible width. Work-state (待機中 / 緊急停止中)
  display unchanged.
- Version 93 (app, keyboard, widget, broadcast, share).
  Preparing state kept, no announcement, no public
  distribution, no uninstall (overwrite only).

## Build 94 (2026-12-24, preparing)
- Special plan AUREA All-in (user order 2026-12-24
  13:33 JST) as the fourth plan beside Light $9/10cr,
  Standard $29/34cr (おすすめ) and Pro $79/100cr:
  setup $99 + $249/month, 300 credits a month, dedicated
  PC server (Windows standard), agent phone number
  (Japan 050, calls up to 300 min/month included),
  realtime translation in 16 languages, screen share,
  phone-PC link, connectors, auto listing / sales desk,
  agent team, priority support. Unfinished items are
  marked 準備中, payment has not started, and no cost
  multiple is shown.
- Core: AureaCreditsPlan.Plan gains setupFeeUSD;
  AureaPlanUpgrade gains the All-in row, bundle features,
  setup-fee confirm text and specialLine (first sync of
  AureaPlanUpgrade.swift + its tests). The credits sheet
  now renders AureaPlanUpgrade rows as cards; choosing a
  plan requires sign-in, then records only an on-device
  application wish (UserDefaults aurea.planWish.v1) —
  no contract, no charge, nothing sent. Profile plan
  card shows the All-in one-line summary (準備中).
- Version 94 (app, keyboard, widget, broadcast, share).
  Preparing state kept, no announcement, no public
  distribution, no uninstall (overwrite only).

## Build 95 (2026-12-24, preparing)
- Voice entry de-duplicated (user order 2026-12-24):
  the top-bar phone button and the menu item
  音声で話す called the same talk() as the composer
  mic, so both are removed and voice is the composer
  mic only (accessibility label マイクで話す). The
  /voice slash command and continuous-conversation
  relisten keep using talk() unchanged.
- No large waiting-state frame: the welcome guide
  card is deleted. Before the first message only a
  small footnote line, the compact
  準備して待機する（画面共有） capsule (44pt tap,
  only when not prepared) and the credit notice in
  caption size remain; work state (待機中 /
  緊急停止中) stays as the small top-bar line and
  the message area takes the full centre height.
- Version 95 (app, keyboard, widget, broadcast,
  share). Build 94 was already claimed by the
  All-in plan work in the same tree, so this change
  is 95 and its push also carries the build 94 files.
  Preparing state kept, no announcement, no public
  distribution, no uninstall (overwrite only).

## Build 96 (2026-12-24, preparing)
- Realtime translation is signed-in only: the guest route
  was measured on Android to return guidance text instead
  of a translation, so the iPhone guest fallback is
  removed. Signed-out use sends nothing and shows
  翻訳にはログインが必要です (Android parity).
- Voice memo auto-stop fix: the 120-second auto-stop (and
  recognition final/error) used to finish recording
  without handing the transcript back, so nothing was
  saved. It now goes through the same save path as a
  manual stop.
- Version 96 (app, keyboard, widget, broadcast, share).
  Carries build 94 All-in and build 95 voice-entry /
  waiting-frame changes. Preparing state kept, no
  announcement, no public distribution, no uninstall
  (overwrite only).

## Build 97 (2026-12-24, preparing)
- Connect catalog synced to the production
  /connectors page as measured 2026-12-24:
  102 items = 24 available / 24 key-connectable /
  54 preparing (was 21 / 81). Key items show
  キーで接続 and open /connectors, where the user's
  own key is used in the connection test and is not
  stored by AUREA. Profile row shows the real counts
  and 利用可能 instead of a blanket 準備中.
- Shared space (共同共有) wired to the live
  agent-network backend (POST /api/agent-network,
  enabled:true measured 2026-12-24): invite create /
  redeem, connection list and revoke, proposal send
  with explicit consent (sender_approved), received
  proposal approve/reject, sent proposal cancel.
  Signed-out sends nothing; secrets are refused on
  device and by the server; emergency stop blocks
  sending. The screen-share part inside the same
  sheet stays 準備中.
- Phone-PC link execution wired to the paired PC on
  the same LAN: submit instruction (POST /tasks with
  idempotency key), status (GET /status), approval
  decide with fingerprint (POST /decide), and PC
  emergency stop (POST /emergency-stop). The paired
  address is remembered on device; unpairing clears
  it. 準備中 stays until the real-device round trip
  is verified; outside-the-LAN connection is still
  preparing.
- Version 97 (app, keyboard, widget, broadcast,
  share). Preparing state kept for the app as a
  whole, no announcement, no public distribution,
  no uninstall (overwrite only).

## Build 98 (2026-12-24, preparing)
- Emergency stop is OFF by default (user order
  2026-12-24 14:42 JST): a fresh install / first
  launch starts in 待機中. The idle phase label in
  Japanese was 停止中, which read as stopped by
  default; it now says 待機中.
- A stop the user engaged is persisted on device and
  survives relaunch; it is never cleared
  automatically. The existing full-width
  緊急停止を解除する bar stays the clear path, and
  clearing never auto-resumes work. After testing,
  clear it back to 待機中.
- Version 98 (app, keyboard, widget, broadcast,
  share). Preparing state kept, no announcement, no
  public distribution, no uninstall (overwrite only).

## Build 99 (2026-12-24, preparing)
- Screen share: ask from another app via the new
  Shortcut "Ask AUREA about this screen" (background
  AppIntent, same consent-default-OFF / emergency-stop /
  approval / on-device OCR secret / throttle / dedupe /
  signed-in gates; secret frames are deleted, never
  sent). The share sheet gains "今の画面を固定する"
  (freeze, ask within 5 minutes) so returning from
  Safari does not overwrite the frame first.
- The AI reply now shows the server's own charged /
  balance credits exactly; an unreported amount reads
  課金額は確認中 and is never shown as 0. Server errors
  are labelled by kind instead of a blanket
  "not sent" claim. Payload now carries only the
  server-known fields. Secret-screen OCR is accurate
  level with more secret words (card / My Number /
  CVV / API key / authenticator).
- Version 99 (app, keyboard, widget, broadcast,
  share). Screen share stays 準備中 until the
  real-device frame -> AI reply round trip is
  verified. No announcement, no public distribution,
  no uninstall (overwrite only).

## Build 102 (2026-12-24, preparing)
- AI service settings inside the smartphone AI
  (user order 2026-12-24): one in-app entrance
  (AIサービス設定) for connectors, the password
  vault and the LINE remote. No web page is opened
  to configure anything; explanation pages stay,
  settings are phone-only. The LINE status probe
  (GET /api/line/status, receiver API) is the only
  network call; LINE stays 準備中 (503 preparing
  measured) and execution is never claimed live.
- Connector catalog resynced to production
  2026-12-24: 102 items = 25 available / 27 key /
  50 preparing (vault available; Amazon, Uber Eats
  and Indeed key-connectable). Detail sheet now
  enables in-app after consent; key items use a
  secure key field that is never stored.
- Vault card: 準備中, default all OFF, auto-save /
  auto-fill toggles stored on device, sync toggle
  disabled while preparing, emergency-stop and
  recovery notices shown.
- Version 102 (app, keyboard, widget, broadcast,
  share). Build 101 was the unified hub, already
  pushed. Preparing state kept, no announcement,
  no public distribution, no uninstall
  (overwrite only).

## Build 103 (2026-12-24, preparing)
- Draft inbox hand-off: an approved draft can be handed
  to the user's own app (Messages composer for SMS
  drafts, share sheet otherwise) with the body
  prefilled. The user picks the recipient and taps send
  themselves; AUREA never sends. Emergency stop blocks
  the hand-off, secret-looking bodies never hand off.
- Password vault: manual on-device entry in AI service
  settings (site / ID / secret -> Keychain only, field
  cleared, max 100), masked list, reveal (blocked while
  emergency-stopped) and delete. Agent settings delete
  now really deletes from the Keychain. Auto-fill and
  sync stay 準備中, default OFF.
- Version 103 (app, keyboard, widget, broadcast,
  share). Preparing state kept where unverified, no
  announcement, no public distribution, overwrite only.

## Build 104 (2026-12-24, preparing)
- Screen share hardening (priority): freeze only a fresh
  frame while sharing with consent ON and emergency stop
  OFF (a stale / finished-session frame can no longer be
  frozen to reset its age); the approved frame must be
  the sent frame (approval hash binding, re-confirm if
  the screen moved on); consent OFF and emergency stop
  purge the stored / frozen frame, and the emergency
  stop is mirrored to the App Group so the Broadcast
  extension stops writing frames too (the broadcast
  itself still ends only by the user's system tap, and
  the sheet now says so with an in-sheet emergency-stop
  button and stop guidance). Stale frames are deleted
  from the App Group instead of lingering.
- Server cues honoured: stop_suggested deletes the
  frame, turns consent OFF and shows the stop guide;
  rate_limited is labelled; billing_state is parsed.
  The per-send billing note (amount + balance shown
  after, unknown never 0) is shown before sending and
  in the approval dialog. The shortcut gains Japanese
  phrases. Screen share stays 準備中 until the
  real-device frame -> AI reply round trip is verified.
- Version 104 (app, keyboard, widget, broadcast,
  share). Includes the build 103 changes above, which
  had not been pushed yet. No announcement, no public
  distribution, no uninstall (overwrite only).

- Build 104 retrigger: Actions run 127 was cancelled
  in the runner queue (no steps ran); retriggering the
  same build 104 tree.

## Build 105 (2026-12-24, preparing)
- Screen-share secret check folds full-width wording
  and digits. Version 105 (app, keyboard, widget,
  broadcast, share).

## Build 106 (2026-12-25, preparing)
- Quick-talk entry points: home-screen widgets
  (small/medium/large), lock-screen accessory widgets
  and a Control Center / Lock Screen control, all
  opening aurea://talk into the existing talk entry.
  Japanese App Shortcut phrases added. Side-button
  long-press replacement and always-on floating button
  are not possible with official iOS means (Action
  Button shortcut + Live Activity are the routes).
- Free-plan card: plan name + percent used, weekly
  reset date, extra credits remaining (no expiry),
  upgrade link (preparing), and the settings list
  rows (connectors / devices / wallet / secure
  credential storage / permissions / message channels
  / notifications and more). Widget shows only the
  App Group cache written after a real fetch (24h
  freshness); no conversation text in the widget.
- Version 106 (app, keyboard, widget, broadcast,
  share). Preparing state kept, no announcement, no
  public distribution, no uninstall (overwrite only).
  Real-device widget placement / tap-to-talk and the
  screen-share round trip stay unverified until the
  device test is done.

- Build 106 retrigger: Actions run 130 was cancelled
  in the runner queue (no steps ran, 0 artifacts);
  retriggering the same build 106 tree.
- Build 106 retrigger 2: run 131 also cancelled in
  the runner queue (no steps, 0 artifacts);
  retriggering the same build 106 tree again.

## Build 107 (2026-12-25, preparing)
- Connector catalog expansion embedded in-app:
  core 102 + 1,082 expansion entries
  (AureaConnectCatalogExtra.swift, generated from
  the web connectors-catalog.json) = 1,184 total
  (25 available / 27 key-connectable / 1,132
  preparing), matching the web counts offline.
  Every expansion entry is preparing and can never
  be recorded as connected until its official
  route, screening/contract and device verification
  complete. Counts line updated to preparing 1,132.
- Phone desk in-app screens (preparing): login /
  country picker (9 countries, Korea preparing) /
  verify-intro / my-page, opened from the profile
  phone row and the menu. Official AUREA logo (Vert)
  and AUREA Dive / DIVE branding in the header, at
  the center of the login screen, on the profile
  screen and as a DIVE badge in the chat top bar.
  USD prices only; unknown numbers render as a dash.
  No dial, charge, line contract or document
  retention; real call E2E is still pending.
- Version 107 (app, keyboard, widget, broadcast,
  share). Preparing state kept, no announcement, no
  public distribution, no uninstall (overwrite
  only). Real-device verification is still pending;
  installed stays build 65-66 until the overwrite
  install is done.
- 2026-12-25 LINE-style message UI (source only, not
  built/installed, preparing kept): seven emoji
  (👍❤️😂😮😢🙏🔥) in a ControlGroup row atop the
  long-press menu, more behind ＋, then 返信 (quote) /
  コピー (UIPasteboard) / 選択 (selectable-text sheet) /
  シェア (ShareLink); copy/share/select text is
  secret-redacted. History entries written from now on
  carry a real append timestamp (old lines decode with
  none and show no time); 既読 + time sit at the bubble's
  lower side. Long prose replies display conclusion-first
  with ・ bullets (structured/short/link text untouched;
  stored text unchanged). Linux: no Xcode/swiftc, so no
  build or test run; pure logic mirrored in Python only.
- 2026-12-25 visible operation (source only, not
  built/installed, preparing kept): user proposal to
  operate the screen with a visible mouse/typing.
  iOS gives an app no public API to tap, type, or
  draw over another app, so the honest in-app form
  is a mirror stage inside AUREA Dive
  (Sources/Core/AureaVisibleOperation.swift +
  Sources/App/AureaVisibleOperationView.swift):
  cursor glide to the real target, tap ripple, typed
  text revealed per character, short caption of the
  step now executing. The engine publishes only real
  steps (look/open/tap/type/swipe/home/back/approval/
  stopped); conversation publishes none. Speed choice
  見える操作 (default) / 速い操作 in settings, persisted
  on device, display only -- approval, emergency
  stop, password refusal and board speed unchanged.
  Settings footer states the iOS limit and the board
  route (Bluetooth HID mouse/keyboard + AssistiveTouch
  ON + consented screen sharing; the board alone
  cannot see the screen). Other-app operation stays
  conditional on the board; firmware untouched in
  this change. Linux: no Xcode/swiftc, so no build or
  test run; check-project.py PASS and pure logic
  mirrored in Python. Real-device check still pending;
  installed stays build 65-66.
- 2026-12-26 build109: stamp images fixed (the 9 official
  -character stamps are regenerated from Scripts/stamp*.b64
  with their Contents.json by Scripts/generate-aurea-assets.py
  in the first build phase; build108 shipped without them).
  Partner-card 「記憶する」 is wired to the on-device Keychain
  vault (per-save consent, registrable-domain binding, secret
  cleared after save, never sent to a server; autofill/sync
  stay 準備中). Includes the post-build108 source fixes
  (LINE link code, app launch, 画面を見ています, wallet logos,
  bulk-account wizard, number save, KYC provision,
  self-diagnosis). Real-device install still pending.
- 2026-12-26 autonomous learning +5 (source only,
  not built/installed, each new section keeps 準備中
  until real-device E2E, no announcement, no new
  pricing): (1) unanswered-question refill queue
  (weak/researched/repeat counts, source URL,
  queued -> learned), (2) operation-failure patterns
  (app/reason/fix/count, advance warning in the
  memory payload; approval gate and emergency stop
  unchanged, never auto-executed), (3) explicit
  preference/tone/phrasing learning (reply length,
  call name, tone, favourite phrasing; newest wins)
  plus requested-work-type counts, (4) hour x app
  habit counts with proposal-only suggestion cards,
  (5) SNS post reaction learning from reported real
  likes/views/bookmarks aggregated by post type (no
  invented numbers, no boost ordering). Wired into
  the existing send-time capture (explicit statements
  only, secrets refused) and the existing memory
  payload; the auto-learn sheet shows real counts
  with per-item delete and per-section reset; labels
  in 16 languages. Legacy saved state decodes with
  the new sections empty.
- 2026-12-27 build114: 作業ログ履歴 (user proposal
  「AI dive Windowsで作業してるログ履歴を表示させる
  のはどう？」). The 作業履歴 sheet now merges only
  real on-device records — this iPhone's work log
  (memory/pin, 完了), the notice inbox (承認待ち/完了)
  and the AgentFleet task queue — with status filter
  chips 全部/実行中/完了/失敗/承認待ち and real counts,
  per-row device (iPhone/Android/Windows PC/browser/
  cloud), agent name, and UTC-only times (時刻不明 for
  rows saved before timestamps). Windows has no real
  connection yet, so its log reads 準備中・未接続 and
  queued Windows work is 待機中（準備中・未接続）,
  never 実行中; no sample rows. Fleet tasks gained
  createdAt/updatedAt (optional, legacy state still
  decodes), completed/failed statuses via finishTask
  (nothing calls it yet — real finish only, 準備中),
  and secret-shaped titles are masked before storage.
  Undo/clear of the local work log unchanged.
  Linux: no swiftc, check-project.py PASS (incl. new
  build114 section) + Python mirror of the logic;
  Tests/AureaWorkLogHistoryTests.swift added but not
  run. Real-device install pending (build113 was the
  last built); no distribution, no announcement.
- 2026-12-27 build117: local AI client (preparing).
  Confidential/offline conversation can be answered
  by an AUREA AIモデル endpoint on this device or
  the home LAN (AureaLocalAiClient): loopback and
  private IPv4 only (127/8, 10/8, 172.16/12,
  192.168/16, localhost, ::1); external hosts,
  credential-carrying and query URLs refused;
  redirects never followed; secret-looking text is
  not sent even to the LAN and is held redacted;
  only the current message is sent (no history,
  attachments or operations). Probe /v1/models then
  /api/tags, chat /v1/chat/completions; the model
  id is request-internal and never shown (public
  copy: AUREA AIモデル only). Settings field in the
  offline section, default empty = 未接続・準備中.
  Local failure holds the text with an honest note;
  never a cloud fallback. Linux: no swiftc,
  check-project.py PASS (incl. new build117
  section) + Python mirror of the pure logic;
  Tests/AureaLocalAiClientTests.swift added but not
  run. Real-device install pending; no
  distribution, no announcement, 準備中 maintained.
- 2026-12-28 build124: Dive notifications (push
  preparing). Five kinds (friend request / message /
  agent reply / approval / done) with per-kind ON/OFF
  + sound ON/OFF in 通知一覧 (AureaDiveNotify),
  fixed generic bodies only (no names, message text
  or secrets; approval/finish labels no longer enter
  the body), original in-house aurea_receive.wav as
  the notification sound. Friends screen wired to
  dive-social (friends_mine, friend_decide,
  message_send, messages_list poll -> generic notice
  on growth, cap 20 friends); own user ID now
  registers via profile_set (server checks duplicates
  / change interval). Emergency stop blocks decide /
  send / ID set. Linux: no swiftc, check-project.py
  PASS (incl. new build124 section);
  Tests/AureaDiveNotifyTests.swift added but not run.
  Real-device install pending; APNs push still
  準備中, no announcement.
