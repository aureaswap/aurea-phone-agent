// AUREA Dive chat-centered home (added 2026-12-20, Apache-2.0 fork
// modification). Layout: top bar (menu / official Vert logo + AUREA +
// current work state + affiliate gift), chat transcript,
// rounded composer (+ / mic / send) and, from build 91,
// the sample four-tab bottom nav (チャット/場所/
// プロフィール/その他) with readable profile/place sheets.
// Build 93 (Android parity, 2026-12-24): the dragon stays
// small in the top bar and the centre area is the
// conversation itself; the welcome guide is compact and
// only shown before the first message.
// Build 95 (2026-12-24): voice entry is the composer mic
// only (top-bar phone button and menu 音声で話す removed,
// same talk() path), and the waiting-state guide card is
// gone; work state stays as the small top-bar line and
// the message area takes the full centre height.
// Approval requests rise as a bottom sheet card; the safety gate,
// billing and emergency stop are unchanged (AureaSafety / engine).
#if !LAB_PAD
import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers
import AVFoundation

struct AureaChatHomeView: View {
    @ObservedObject var session: PilotSession
    @ObservedObject var engine: AureaAgentEngine
    @ObservedObject private var safety = AureaSafety.shared
    @ObservedObject private var prefs = AureaPhonePreferences.shared
    // Build 80: agent profile name/image (on-device only).
    @ObservedObject private var profile =
        AureaAgentProfileStore.shared

    /// Current work state shown under the AUREA wordmark.
    let phaseText: String
    let heard: String
    let reply: String
    var talk: () -> Void
    var primary: () -> Void          // prepare-and-wait / stop
    var openSetup: () -> Void
    var openDetails: () -> Void
    var openSettings: () -> Void     // approval, login, log (AureaAgentView)

    @AppStorage("aureaChatWorkbarDraft")
    private var draft = ""
    // Build 78: gentle top-bar dragon motion while typing.
    @State private var dragonLift = false
    @State private var expandedBubbles: Set<Int> = []
    private var dragonMoving: Bool {
        AureaChatUx.dragonMoves(
            typing: engine.typing, running: engine.running,
            emergencyStopped: safety.emergencyStopped)
    }
    // Build 24: the transcript renders prefs.history live (already
    // secret-redacted, capped at 30), so clearing history in
    // settings clears the screen too and a raw secret in a goal is
    // never shown back on screen.
    @State private var conversationTurns = 0
    @State private var wasSharing = false
    @State private var shareNotice = ""
    @State private var shareNeedsReconsent = false

    @State private var showMenu = false
    // Menu reorg (2026-12-26): search + frequent
    // (on-device tap counts) for the top-left menu.
    @State private var menuQuery = ""
    @State private var menuCounts: [String: Int] =
        AureaMenuLabels.loadFrequentCounts()
    @State private var preparingMenuItem:
        AureaMenuLabels.MenuItem? = nil
    @State private var showAutoAffiliate = false
    @State private var showOfficialAppStore = false
    // Build 91: readable profile / place sheets.
    @State private var showProfile = false
    @State private var showPlace = false
    // Build 107: phone desk (preparing) sheet.
    @State private var showPhoneDesk = false
    @State private var showLineMessage = false
    // AI電話 (2026-12-25, 準備中): pending confirm card.
    @State private var pendingAiPhoneCall:
        AureaAiPhoneCall.Draft?
    // iOS app launch (2026-12-26): confirm card before
    // opening another app; iOS cannot auto-tap it.
    @State private var pendingAppLaunch:
        AureaIOSAppLaunch.Target?
    // Menu chat delegate (2026-12-27): a chat
    // instruction naming a top-left menu item is
    // executed by the AI instead of explained.
    // Approval items wait on this confirm card.
    @State private var pendingMenuDelegate:
        AureaMenuLabels.MenuItem?
    // In-chat image/video creation card (2026-12-26):
    // natural-language request -> confirm card above
    // the composer -> finished media inside the chat.
    @StateObject private var mediaStore =
        AureaMediaCardStore()
    @State private var showFriends = false
    @State private var showOpenRooms = false
    @State private var showUserIdSearch = false
    @State private var showCloudWindows = false
    @State private var showAgentFleet = false
    @State private var showAgentInbox = false
    @State private var showAgentNotifications = false
    @State private var showTalkCashback = false
    @State private var showEarnRoutes = false
    @State private var showFreeBenefits = false
    @State private var showCopyRevenue = false
    @State private var showCommunityTech = false
    @State private var showGallery = false
    @State private var showReviewsRevenue = false
    @State private var showUsefulTools = false
    @State private var showImprove7 = false
    @State private var showBulkAccountWizard = false
    @State private var showCommandTower = false
    @State private var showPhoneCleanup = false
    @State private var showLocationShare = false
    @State private var showGift = false
    @State private var accountNotice = ""
    @State private var showPhotoPicker = false
    @State private var showFilePicker = false
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var attachedImage: Image?
    @FocusState private var composerFocused: Bool
    // Build 30 chat UX (AureaChatUx): quote reply, reactions
    // (this session only), voice memo / shared space / phone-PC
    // link sheets. Voice memo records/transcribes on-device
    // (build 76) and shared space is wired to the live
    // agent-network backend (build 97); only the phone-PC
    // link and screen share inside stay 準備中 until the
    // real-device round trip is verified.
    @State private var quoteText: String?
    // Build 83: slash-command usage / running hint
    // shown above the composer.
    @State private var slashHint = ""
    @State private var reactions: [String: String] = [:]
    // Chat stamps (2026-12-26, AureaChatStamps): panel
    // under the composer, history tab + stamp-set tab,
    // store entry in preparation. Recent stamps persist
    // on-device only.
    @State private var showStampPanel = false
    // Button collapse (2026-12-27): auxiliary button
    // rows live behind one 「できること」toggle,
    // closed by default. Composer / emergency row /
    // bottom nav stay always visible.
    @State private var showExtraButtons = false
    @State private var stampTabHistory = false
    @State private var stampRecent: [Int] =
        AureaChatStamps.loadRecent()
    // LINE-style long-press 選択: selectable-text sheet
    // (secret-redacted, like quote / pin).
    @State private var selectSheetText = ""
    @State private var showSelectSheet = false
    @State private var selectSheetCopied = false
    @State private var showVoiceMemo = false
    @State private var showSharedSpace = false
    @State private var showPhonePcLink = false
    // Complex ops (2026-12-27): plan sheet fed by the
    // menu or by a chat instruction; submission goes
    // through the existing engine queue + approval
    // gate + emergency stop.
    @State private var showComplexOps = false
    @State private var complexOpsDraft = ""
    @State private var complexOpsPlan:
        AureaComplexOps.Plan? = nil
    @State private var confirmComplexOpsRun = false
    @State private var complexOpsNotice = ""
    @State private var voiceMemoStartedAt: Date?
    @State private var voiceMemoNotice = ""
    // Build 76: real on-device voice memo (record +
    // on-device transcription, audio deleted after).
    @StateObject private var voiceMemoRecorder =
        AureaVoiceMemoRecorder()
    @State private var voiceMemoTranscripts:
        [(text: String, seconds: Double)] = []
    @State private var sharedProposals:
        [AureaSharedSpaceFinish.Proposal] = []
    @State private var pcPaired =
        !AureaKeychain.pcLinkToken.isEmpty
    @State private var sharedScope = AureaSharedSpace.defaultScope
    @State private var sharedDraft = ""
    @State private var sharedApproved = false
    @State private var sharedNotice = ""
    @State private var sharedMine:
        AureaAgentNetwork.Mine?
    @State private var sharedInviteCode = ""
    @State private var sharedRedeemCode = ""
    @State private var sharedBusy = false
    @State private var pcApproved: Set<String> = []
    @State private var pcNotice = ""
    @State private var pcAddress = ""
    @State private var pcPairCode = ""
    @State private var pcPairing = false
    @State private var pcInstruction = ""
    @State private var pcBusy = false
    @State private var pcWaiting:
        [AureaPhonePcLink.Waiting] = []
    // Build 41: in-conversation history search (on-device).
    @State private var showSearch = false
    // 2026-12-25 (AureaChatLineUi): announcement band
    // open/close and the long-press grid notice.
    @State private var pinnedOpen = false
    @State private var chatLineNotice = ""
    @State private var searchQuery = ""
    @State private var showSummary = false
    // Build 68: visible memory notes (on-device only).
    @State private var showMemory = false
    @State private var showAutoLearn = false
    @State private var memoryDraft = ""
    @State private var confirmClearMemory = false
    // Build 68: browser share guide sheet.
    @State private var showBrowserGuide = false
    // すぐAUREAを出す入口の案内 (preparing, 2026-12-25).
    @State private var showQuickTalkGuide = false
    // Build 69: work log + undo sheet.
    @State private var showWorkLog = false
    @State private var confirmClearWorkLog = false
    // 作業ログ履歴 (2026-12-27): status filter.
    @State private var workHistoryFilter:
        AureaWorkHistory.Filter = .all
    // Build 70: notice inbox sheet.
    @State private var showNotices = false
    @State private var confirmClearNotices = false
    // Build 74: credits + paid plans sheet (preparing).
    @State private var showCredits = false
    // Build 94: plan application wish (on-device only).
    @State private var planNotice = ""
    @State private var pendingPlanName: String? = nil
    // Build 77: today / approvals / help / services.
    @State private var allInOneSection:
        AureaAllInOneSection? = nil
    @State private var creditBalance:
        AureaCreditsPlan.BalanceState? = nil
    // Build 79: weekly free allowance percent + bar.
    @State private var weeklyFree:
        AureaCreditsPlan.WeeklyFreeState? = nil
    // Build 52: picked attachments wait here for the
    // pre-send preview; cancel is silent.
    struct PendingAttachment {
        let name: String
        let isImage: Bool
        let size: Int
        let textPreview: String?
        let image: Image?
        var isVideo: Bool = false
        // Build 100: picked media kept in memory only so
        // image/video reading can downscale / extract
        // frames on device at send time. Never persisted.
        var mediaData: Data? = nil
    }
    @State private var pendingAttachments: [PendingAttachment] = []
    @State private var showAttachmentPreview = false
    // Build 71: what to ask about the attachment.
    @State private var attachmentAsk = ""
    @State private var pendingExtraCount = 0
    @State private var showBroadcast = false
    // 2026-12-25: chat share bar state (phase only;
    // frames are never loaded for the bar).
    @StateObject private var broadcastState =
        AureaBroadcastState()
    // Build 66: connect-card entrance sheet.
    @State private var showConnectGuide = false
    // Build 81: AIを動かす・販売デスク sheet (in-app).
    @State private var showSellDesk = false
    // Build 85: timeline / concierge / meeting /
    // dedicated 15 / language sheet (in-app).
    @State private var showAgentNext = false
    // Build 101: unified hub (mail / phone / friend /
    // AI reply drafts / research on one screen).
    @State private var showUnifiedHub = false
    // Build 64 partner-card form: local state only. The
    // password never enters chat/history and is cleared
    // when the card changes or emergency stop engages.
    @State private var partnerSiteURL = ""
    @State private var partnerId = ""
    @State private var partnerPassword = ""
    @State private var partnerConsent = false
    @State private var partnerCardKey = ""
    @State private var partnerNote = ""
    @State private var placeIsPc = false
    @Environment(\.openURL) private var openURL

    private var active: Bool { session.phase != .idle && session.phase != .ready }
    private var workState: String {
        if safety.emergencyStopped { return "緊急停止中" }
        if engine.running { return engine.status }
        return phaseText
    }
    // Build 29: typed text always sends (busy reply while
    // running); the stop button only shows with an empty draft.
    private var composerAction: AureaChatReply.ComposerAction {
        AureaChatReply.composerAction(running: engine.running,
                                      draft: draft)
    }
    private var canSend: Bool { composerAction == .send }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider().overlay(Theme.hairline)
            if let banner = engine.offlineBanner {
                offlineModeBar(banner)
            }
            if showSearch { searchBar }
            // Visible operation (2026-12-25, preparing):
            // in-app mirror of the real board step.
            if let action = engine.visibleAction,
               AureaVisibleOperation.shouldShow(
                   action: action, running: engine.running,
                   emergencyStopped:
                       safety.emergencyStopped) {
                AureaVisibleOperationView(
                    action: action,
                    speed: prefs.operationSpeed,
                    emergencyStopped:
                        safety.emergencyStopped)
            }
            // Build 111: the message window is the main
            // area. It keeps a visible minimum height and
            // the highest layout priority, so chip rows,
            // cards and the keyboard can never crush it
            // to zero (2026-12-26 real-device report:
            // messages not visible in the window).
            transcript
                .frame(minHeight: 160, maxHeight: .infinity)
                .layoutPriority(3)
            emergencyRow
            // Build 64: server clarify/connect choices
            // replace the local suggestion chips.
            // Build 111: auxiliary chip rows / cards hide
            // while the keyboard is up, so the latest
            // messages stay visible above the composer.
            if showExtraButtons && !composerFocused
                && !engine.running
                && engine.latestChoices.isEmpty {
                suggestionChips
            }
            if !engine.queuedGoals.isEmpty { queueBar }
            if !engine.offlineQueued.isEmpty { offlineBar }
            if quoteText != nil { quoteBar }
            slashSuggestions
            if !slashHint.isEmpty { slashHintBar }
            if showExtraButtons && !composerFocused {
                chatShareBar
            }
            if let call = pendingAiPhoneCall {
                aiPhoneCallCard(call)
            }
            AureaMediaCreateCardView(
                store: mediaStore,
                emergencyStopped:
                    safety.emergencyStopped,
                onHistory: { text in
                    prefs.appendHistory(
                        fromUser: false, text: text)
                })
            if let target = pendingAppLaunch {
                appLaunchCard(target)
            }
            if let item = pendingMenuDelegate {
                menuDelegateCard(item)
            }
            // 2026-12-28 declutter: no toggle row; the
            // auxiliary rows open from the composer +.
            if showExtraButtons && !composerFocused {
                chatWorkbar
            }
            // Build 110: composer + bottom nav keep
            // their height first; cards/bars above
            // them are capped/scrollable instead of
            // pushing the input off-screen.
            composer
                .layoutPriority(2)
            if showStampPanel { stampPanel }
            if showExtraButtons && !composerFocused {
                aiSuggestionBar
            }
            // Build 111: bottom nav also yields while
            // typing, returning when the keyboard closes.
            if !composerFocused {
                bottomNav
                    .layoutPriority(2)
            }
        }
        .alert("お知らせ", isPresented: Binding(
            get: { !chatLineNotice.isEmpty },
            set: { if !$0 { chatLineNotice = "" } })) {
            Button("OK") { chatLineNotice = "" }
        } message: {
            Text(chatLineNotice)
        }
        .background(Theme.paper.ignoresSafeArea())
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showMenu) { menuSheet }
        .sheet(isPresented: $showAutoAffiliate) {
            AureaAutoAffiliateView(
                emergencyStopped: safety.emergencyStopped,
                close: { showAutoAffiliate = false })
        }
        .sheet(isPresented: $showOfficialAppStore) {
            AureaOfficialAppStoreView(
                emergencyStopped: safety.emergencyStopped,
                preparing: AureaMenuLabels
                    .item("appStore")?.preparing ?? true,
                close: { showOfficialAppStore = false })
        }
        .sheet(isPresented: $showProfile) { profileSheet }
        .sheet(isPresented: $showPlace) { placeSheet }
        .sheet(isPresented: $showPhoneDesk) {
            AureaPhoneDeskView(
                close: { showPhoneDesk = false },
                openAccount: {
                    showPhoneDesk = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showGift = true
                    }
                },
                openConnect: {
                    showPhoneDesk = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showConnectGuide = true
                    }
                },
                openProfile: {
                    showPhoneDesk = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showProfile = true
                    }
                })
        }
        .sheet(isPresented: $showLineMessage) {
            AureaLineMessageView {
                showLineMessage = false
            }
        }
        .sheet(isPresented: $showFriends) {
            AureaFriendsView(
                emergencyStopped: safety.emergencyStopped,
                close: { showFriends = false })
        }
        .sheet(isPresented: $showOpenRooms) {
            AureaOpenRoomsView(
                emergencyStopped: safety.emergencyStopped,
                close: { showOpenRooms = false })
        }
        .sheet(isPresented: $showUserIdSearch) {
            AureaUserIdSearchView(
                emergencyStopped: safety.emergencyStopped,
                close: { showUserIdSearch = false })
        }
        .sheet(isPresented: $showAgentInbox) {
            AureaAgentInboxView(
                emergencyStopped: safety.emergencyStopped,
                close: { showAgentInbox = false })
        }
        .sheet(isPresented: $showCloudWindows) {
            AureaCloudWindowsView(
                emergencyStopped: safety.emergencyStopped,
                close: { showCloudWindows = false },
                openInbox: {
                    showCloudWindows = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showAgentInbox = true
                    }
                })
        }
        .sheet(isPresented: $showAgentFleet) {
            AureaAgentFleetView(
                emergencyStopped: safety.emergencyStopped,
                close: { showAgentFleet = false },
                onEmergencyStop: { engine.emergencyStop() },
                onClearEmergencyStop: {
                    safety.clearEmergencyStop()
                })
        }
        .sheet(isPresented: $showAgentNotifications) {
            AureaAgentNotificationsView(
                emergencyStopped: safety.emergencyStopped,
                close: { showAgentNotifications = false },
                openInbox: {
                    showAgentNotifications = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showAgentInbox = true
                    }
                })
        }
        .sheet(isPresented: $showTalkCashback) {
            AureaTalkCashbackView(
                emergencyStopped: safety.emergencyStopped,
                close: { showTalkCashback = false })
        }
        .sheet(isPresented: $showEarnRoutes) {
            AureaEarnRoutesView(
                close: { showEarnRoutes = false },
                openRoute: { id in
                    showEarnRoutes = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        if let item = AureaMenuLabels
                            .item(id) {
                            openMenuItem(item)
                        }
                    }
                })
        }
        .sheet(isPresented: $showFreeBenefits) {
            AureaFreeBenefitsView(
                close: { showFreeBenefits = false })
        }
        .sheet(isPresented: $showCopyRevenue) {
            AureaCopyRevenueView(
                emergencyStopped: safety.emergencyStopped,
                close: { showCopyRevenue = false })
        }
        .sheet(isPresented: $showCommunityTech) {
            AureaCommunityTechView(
                emergencyStopped: safety.emergencyStopped,
                close: { showCommunityTech = false })
        }
        .sheet(isPresented: $showGallery) {
            AureaGalleryView(
                emergencyStopped: safety.emergencyStopped,
                close: { showGallery = false })
        }
        .sheet(isPresented: $showReviewsRevenue) {
            AureaReviewsRevenueView(
                emergencyStopped: safety.emergencyStopped,
                close: { showReviewsRevenue = false })
        }
        .sheet(isPresented: $showUsefulTools) {
            AureaUsefulToolsView(
                close: { showUsefulTools = false })
        }
        .sheet(isPresented: $showImprove7) {
            AureaImprove7View(
                close: { showImprove7 = false },
                runGoal: { goal in
                    showImprove7 = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        sendGoal(goal)
                    }
                })
        }
        .sheet(isPresented: $showBulkAccountWizard) {
            AureaBulkAccountWizardView(
                emergencyStopped: safety.emergencyStopped,
                close: { showBulkAccountWizard = false })
        }
        .sheet(isPresented: $showCommandTower) {
            AureaCommandTowerView(
                emergencyStopped: safety.emergencyStopped,
                close: { showCommandTower = false })
        }
        .sheet(isPresented: $showPhoneCleanup) {
            AureaPhoneCleanupView(
                emergencyStopped: safety.emergencyStopped,
                close: { showPhoneCleanup = false })
        }
        .sheet(isPresented: $showLocationShare) {
            AureaLocationShareView(
                emergencyStopped: safety.emergencyStopped,
                close: { showLocationShare = false },
                openFriends: {
                    switchSheet { showFriends = true }
                },
                openSharedSpace: {
                    switchSheet {
                        showSharedSpace = true
                    }
                })
        }
        .sheet(isPresented: $showGift) { giftSheet }
        .sheet(isPresented: $showConnectGuide) { connectGuideSheet }
        .sheet(isPresented: $showVoiceMemo) { voiceMemoSheet }
        .sheet(isPresented: $showSharedSpace) { sharedSpaceSheet }
        .sheet(isPresented: $showPhonePcLink) { phonePcLinkSheet }
        .sheet(isPresented: $showComplexOps) {
            complexOpsSheet
        }
        .sheet(isPresented: $showSummary) { summarySheet }
        .sheet(isPresented: $showSelectSheet) {
            selectTextSheet
        }
        .sheet(isPresented: $showMemory) { memorySheet }
        .sheet(isPresented: $showAutoLearn) {
            AureaAutoLearnView(
                close: { showAutoLearn = false })
        }
        .sheet(isPresented: $showBrowserGuide) {
            browserGuideSheet
        }
        .sheet(isPresented: $showQuickTalkGuide) {
            quickTalkGuideSheet
        }
        .sheet(isPresented: $showWorkLog) {
            workLogSheet
        }
        .sheet(isPresented: $showNotices) {
            noticeSheet
        }
        .sheet(isPresented: $showCredits) {
            creditsSheet
        }
        .sheet(isPresented: $showSellDesk) {
            AureaSellDeskView { showSellDesk = false }
        }
        .sheet(isPresented: $showAgentNext) {
            AureaAgentNextView { showAgentNext = false }
        }
        .sheet(isPresented: $showUnifiedHub) {
            AureaUnifiedHubView(
                close: { showUnifiedHub = false },
                openAccount: {
                    hubSwitch { showGift = true }
                },
                openCredits: {
                    hubSwitch { showCredits = true }
                },
                openSharedSpace: {
                    hubSwitch { showSharedSpace = true }
                },
                openDraftInbox: {
                    hubSwitch { showAgentNext = true }
                },
                research: { text in
                    showUnifiedHub = false
                    draft = text
                    composerFocused = true
                })
        }
        .sheet(item: $allInOneSection) { section in
            AureaAllInOneView(engine: engine,
                              initial: section) {
                allInOneSection = nil
            }
        }
        .onAppear { consumeSharedInbox() }
        .onOpenURL { url in
            if AureaQuickTalk.isTalkURL(url) {
                // すぐ話す (preparing): widget / control /
                // lock-screen entry lands on the one mic path.
                talk()
            } else if AureaSharedInbox.isAskURL(url) {
                consumeSharedInbox()
            } else if url.scheme == "aurea",
                      url.host == "auth-callback" {
                // Build 100: Google sign-in callback. The
                // token goes straight to the Keychain and
                // is never shown or logged.
                let error = AureaAccountClient()
                    .completeGoogleSignIn(callback: url)
                accountNotice = error
                    ?? "Googleでサインインしました。"
                showGift = error == nil
            }
        }
        .alert("サインイン", isPresented: Binding(
            get: { !accountNotice.isEmpty },
            set: { if !$0 { accountNotice = "" } })) {
            Button("OK") { accountNotice = "" }
        } message: {
            Text(accountNotice)
        }
        .sheet(isPresented: $showBroadcast) {
            AureaBroadcastShareView { showBroadcast = false }
        }
        .sheet(isPresented: $showAttachmentPreview,
               onDismiss: { pendingAttachments = [] }) {
            attachmentPreviewSheet
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickedPhoto,
                      matching: .any(of: [.images, .videos]))
        .fileImporter(isPresented: $showFilePicker,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: true) { result in
            handlePickedFile(result)
        }
        .onChange(of: pickedPhoto) { _, item in
            guard let item else { return }
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                let isVideo = item.supportedContentTypes
                    .contains { $0.conforms(to: .movie) }
                if isVideo, let data {
                    // Build 100: video frames are extracted
                    // on device after per-send consent in
                    // the preview sheet (preparing label
                    // stays until device-verified).
                    pendingAttachments = [PendingAttachment(
                        name: "動画", isImage: false,
                        size: data.count, textPreview: nil,
                        image: nil, isVideo: true,
                        mediaData: data)]
                    pendingExtraCount = 0
                    showAttachmentPreview = true
                } else if let data, let ui = UIImage(data: data) {
                    // Build 52: preview first; nothing is
                    // sent or recorded until 送る is tapped.
                    pendingAttachments = [PendingAttachment(
                        name: "画像", isImage: true,
                        size: data.count, textPreview: nil,
                        image: Image(uiImage: ui),
                        mediaData: data)]
                    pendingExtraCount = 0
                    showAttachmentPreview = true
                } else {
                    engine.attachmentNotice(
                        "画像を受け取れませんでした。もう一度選んでください。")
                }
                pickedPhoto = nil
            }
        }
        .onChange(of: engine.running) { _, running in
            // Continuous conversation (build 23, default OFF): after a
            // finished run, listen again unless stopped / capped.
            guard !running else { return }
            let relisten = AureaConversationLoop.shouldRelisten(
                enabled: prefs.conversationMode,
                finishedReason: engine.status,
                emergencyStop: safety.emergencyStopped,
                runActive: engine.running || engine.pendingApproval != nil,
                turnsSoFar: conversationTurns)
            if relisten {
                conversationTurns += 1
                Task {
                    try? await Task.sleep(for: .milliseconds(
                        AureaConversationLoop.relistenDelayMs))
                    if prefs.conversationMode && !safety.emergencyStopped
                        && !engine.running {
                        talk()
                    }
                }
            } else if prefs.conversationMode
                && conversationTurns >= AureaConversationLoop.maxTurns {
                // Stay capped until a manual instruction (build 24:
                // resetting here restarted listening forever).
                shareNotice = AureaConversationLoop.turnCapMessage()
            }
        }
        .onReceive(session.screen.$isSharing) { sharing in
            // Share lost mid-run without the user stopping it:
            // consent is single-use, so ask to grant again.
            // userStopped = preparation itself was stopped by the
            // user (phase back to idle/ready). Build 24: this used
            // !engine.running, which hid the notice whenever a run
            // was not active and showed it for a manual stop mid-run.
            if AureaScreenShareRecovery.needsReconsentNotice(
                wasActive: wasSharing, isActive: sharing,
                userStopped: !active && !engine.running,
                emergencyStop: safety.emergencyStopped) {
                shareNotice = AureaScreenShareRecovery.noticeMessage()
                shareNeedsReconsent = true
            }
            if sharing { shareNeedsReconsent = false }
            wasSharing = sharing
        }
        .sheet(item: $engine.pendingApproval) { pending in
            approvalSheet(pending)
                .presentationDetents([.height(380)])
                .presentationDragIndicator(.visible)
                // A swipe must never decide: only 許可 / 許可しない resolves
                // the gate, exactly like the previous alert.
                .interactiveDismissDisabled(true)
        }
    }

    // MARK: - Top bar

    /// One line, never wrapped: shrinks, then truncates.
    private var agentNameText: some View {
        Text(profile.name)
            .font(.system(.headline, design: .rounded,
                          weight: .heavy))
            .lineLimit(1)
            .truncationMode(.tail)
            .allowsTightening(true)
            .minimumScaleFactor(0.6)
            .accessibilityIdentifier("agent-name-heading")
            .foregroundStyle(LinearGradient(
                colors: [Aurea.gold, Aurea.violetSoft],
                startPoint: .leading, endPoint: .trailing))
    }

    private var preparingPill: some View {
        Text("準備中")
            .font(.caption2.weight(.bold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Aurea.warn.opacity(0.18),
                        in: Capsule())
            .foregroundStyle(Aurea.warn)
    }

    /// Build 107: AUREA Dive branding beside the
    /// official Vert logo. First to drop when the
    /// title row runs out of width.
    private var divePill: some View {
        Text(AureaPhoneDesk.brandBadge)
            .font(.caption2.weight(.heavy))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Aurea.gold, in: Capsule())
            .foregroundStyle(Color.black)
            .accessibilityIdentifier("dive-badge")
    }

    private var topBar: some View {
        HStack(spacing: 6) {
            Button { showMenu = true } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 0.5))
            }
            .accessibilityIdentifier("chat-menu")
            .accessibilityLabel("メニュー")

            HStack(spacing: 8) {
                Group {
                    if let data = profile.imageData,
                       let ui = UIImage(data: data) {
                        Image(uiImage: ui)
                            .resizable().scaledToFill()
                    } else {
                        Image(AureaBrandMark.faceImageName)
                            .resizable().scaledToFill()
                    }
                }
                    .frame(width: 32, height: 32)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(
                        LinearGradient(colors: [Aurea.gold, Aurea.violet],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 2))
                    .shadow(color: Aurea.violet.opacity(0.45), radius: 8)
                    .offset(y: dragonMoving && dragonLift ? -3 : 0)
                    .scaleEffect(dragonMoving && dragonLift ? 1.06 : 1)
                    .animation(
                        dragonMoving
                            ? .easeInOut(duration: 0.8)
                                .repeatForever(autoreverses: true)
                            : .easeInOut(duration: 0.2),
                        value: dragonLift)
                    .onChange(of: dragonMoving) { _, moving in
                        dragonLift = moving
                    }
                    .accessibilityIdentifier("crown-logo")
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    // 2026-12-25 (build 65/66 screenshot):
                    // "AUREA" wrapped as AU/REA. The name
                    // is one line, always: when width is
                    // short (narrow phone, large text) the
                    // DIVE badge drops first, and only then
                    // does the name itself shrink. The
                    // 準備中 pill never drops.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            agentNameText
                            preparingPill
                            divePill
                        }
                        HStack(spacing: 6) {
                            agentNameText
                            preparingPill
                        }
                    }
                    HStack(spacing: 5) {
                        Circle()
                            .fill(safety.emergencyStopped ? Theme.stop
                                  : engine.running || active ? Theme.listen : Theme.socket)
                            .frame(width: 7, height: 7)
                        Text(workState)
                            .font(.caption).foregroundStyle(Theme.ink2)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .minimumScaleFactor(0.8)
                    }
                    .accessibilityIdentifier("work-state")
                }
            }
            // Definite width for the centre group, so the
            // title row below can drop its badge instead
            // of squeezing the name onto two lines.
            .frame(maxWidth: .infinity)

            // Build 95: no top-bar phone button; voice is
            // the composer mic only (same talk() path).
            // 2026-12-25 header search icon: opens the
            // existing on-device history search bar.
            // 2026-12-28 declutter: emergency stop stays
            // always visible but small, in the top bar.
            Button {
                engine.emergencyStop()
                if active { primary() }
            } label: {
                Image(systemName: "octagon.fill")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Theme.stop)
                    .frame(width: 44, height: 44)
                    .background(Theme.stop.opacity(0.15),
                                in: Circle())
                    .overlay(Circle().strokeBorder(
                        Theme.stop, lineWidth: 1))
            }
            .accessibilityIdentifier("emergency-stop")
            .accessibilityLabel("緊急停止")
            Button { showSearch.toggle() } label: {
                Image(systemName: "magnifyingglass")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(
                        Theme.hairline, lineWidth: 0.5))
            }
            .accessibilityIdentifier("chat-search-toggle")
            .accessibilityLabel("会話を検索")
            Button { showGift = true } label: {
                Image(systemName: "gift.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Aurea.gold)
                    .frame(width: 44, height: 44)
                    .background(Theme.surface, in: Circle())
                    .overlay(Circle().strokeBorder(Aurea.gold.opacity(0.55), lineWidth: 1))
            }
            .accessibilityIdentifier("affiliate-gift")
            .accessibilityLabel("招待コード")
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10).padding(.vertical, 6)
    }

    // MARK: - Build 42 summary (on-device only)

    private var summarySheet: some View {

        summarySheetBody.aureaSheetChrome()

    }

    private var summarySheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaChatSummary.label).font(.headline)
                        .foregroundStyle(Theme.ink)
                }
                ForEach(AureaChatSummary.lines(
                    entries: prefs.history), id: \.self) { line in
                    Text(line).font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                }
                Text(AureaChatSummary.onDeviceNotice)
                    .font(.footnote).foregroundStyle(Theme.ink2)
                Button("閉じる") { showSummary = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.height(420)])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("summary-sheet")
    }

    // MARK: - Build 68 visible memory (on-device only)

    private var memorySheet: some View {

        memorySheetBody.aureaSheetChrome()

    }

    private var memorySheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "brain.head.profile")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaMemoryNotes.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Spacer()
                    Text(AureaMemoryNotes.countLabel(
                        count: prefs.memoryNotes.count))
                        .font(.caption)
                        .foregroundStyle(Theme.ink2)
                }
                Text(AureaMemoryNotes.notice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                HStack(spacing: 8) {
                    TextField("覚えてほしいこと",
                              text: $memoryDraft)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityIdentifier(
                            "memory-input")
                    Button("追加") {
                        prefs.addMemoryNote(memoryDraft)
                        memoryDraft = ""
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                    .disabled(!AureaMemoryNotes.canAdd(
                        memoryDraft))
                    .accessibilityIdentifier("memory-add")
                }
                if prefs.memoryNotes.isEmpty {
                    Text(AureaMemoryNotes.emptyMessage)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                ForEach(Array(prefs.memoryNotes.enumerated()),
                        id: \.offset) { index, note in
                    HStack(alignment: .top, spacing: 8) {
                        Text(note)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity,
                                   alignment: .leading)
                        Button {
                            prefs.removeMemoryNote(at: index)
                        } label: {
                            Image(systemName: "trash")
                                .frame(width: 44, height: 44)
                        }
                        .foregroundStyle(Theme.ink2)
                        .accessibilityIdentifier(
                            "memory-delete-\(index)")
                        .accessibilityLabel("この記憶を消す")
                    }
                }
                if !prefs.memoryNotes.isEmpty {
                    Button("全部消す") {
                        confirmClearMemory = true
                    }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
                    .foregroundStyle(Theme.stop)
                    .accessibilityIdentifier("memory-clear")
                }
                Button("閉じる") { showMemory = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.height(520)])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("memory-sheet")
        .confirmationDialog(
            "覚えていることを全部消しますか",
            isPresented: $confirmClearMemory,
            titleVisibility: .visible) {
            Button("全部消す", role: .destructive) {
                prefs.clearMemoryNotes()
            }
            Button("やめる", role: .cancel) {}
        }
    }

    // MARK: - Build 68 browser share (preparing)

    /// Safari share saves URL/text in the app group; on
    /// open it becomes a draft question for review. It is
    /// never sent automatically.
    private func consumeSharedInbox() {
        let defaults = UserDefaults(
            suiteName: AureaSharedInbox.appGroup)
        let raw = defaults?.string(
            forKey: AureaSharedInbox.inboxKey)
        guard let question =
            AureaSharedInbox.decodeQuestion(raw)
        else { return }
        defaults?.removeObject(
            forKey: AureaSharedInbox.inboxKey)
        if draft.trimmingCharacters(
            in: .whitespacesAndNewlines).isEmpty {
            draft = question
            composerFocused = true
        }
    }

    private var browserGuideSheet: some View {

        browserGuideSheetBody.aureaSheetChrome()

    }

    private var browserGuideSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "safari")
                        .foregroundStyle(Aurea.gold)
                    Text("ブラウザでAIを使う")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("準備中")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Aurea.gold.opacity(0.25),
                                    in: Capsule())
                        .foregroundStyle(Theme.ink)
                }
                Text(AureaSharedInbox.howTo)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                Text(AureaSharedInbox.overlayNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaSharedInbox.appRecognitionNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                if let url = URL(
                    string: AureaAgentLiveTray
                        .browserAiURL) {
                    Link(AureaAgentLiveTray
                            .browserAiOpenLabel,
                         destination: url)
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .foregroundStyle(Aurea.gold)
                    .accessibilityIdentifier(
                        "browser-guide-open-ai")
                }
                Button(AureaQuickTalk.menuLabel) {
                    showBrowserGuide = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        showQuickTalkGuide = true
                    }
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Aurea.gold)
                .accessibilityIdentifier(
                    "browser-guide-quicktalk")
                Button("閉じる") { showBrowserGuide = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.height(420)])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("browser-guide-sheet")
    }


    // MARK: - すぐAUREAを出す入口 (preparing, 2026-12-25)

    /// Why there is no browser-open / always-on overlay on
    /// iOS, and the shortest allowed entries instead. Text
    /// lives in AureaQuickTalk (Core) so it is testable.
    private var quickTalkGuideSheet: some View {
        quickTalkGuideSheetBody.aureaSheetChrome()
    }
    private var quickTalkGuideSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "mic.fill")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaQuickTalk.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("準備中")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Aurea.gold.opacity(0.25),
                                    in: Capsule())
                        .foregroundStyle(Theme.ink)
                }
                Text(AureaQuickTalk.cannotNote)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                ForEach(Array(AureaQuickTalk.routes
                    .enumerated()), id: \.offset) { _, route in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(route.0)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.ink)
                        Text(route.1)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                Text(AureaQuickTalk.emergencyNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaAgentLiveTray
                    .quickTalkStartLine(
                        emergencyStopped:
                            safety.emergencyStopped))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button(AureaAgentLiveTray
                    .quickTalkStartLabel) {
                    showQuickTalkGuide = false
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + 0.35) {
                        talk()
                    }
                }
                .disabled(safety.emergencyStopped)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Aurea.gold)
                .accessibilityIdentifier(
                    "quicktalk-start")
                Button("閉じる") {
                    showQuickTalkGuide = false
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("quicktalk-guide-sheet")
    }

    // MARK: - 作業ログ履歴 + undo (2026-12-27)
    // Real records only: this iPhone's work log and
    // notices plus the AgentFleet task queue (each
    // row shows its real device). Windows has no real
    // connection yet, so its log reads 準備中・未接続.
    // Times are UTC only.

    private var workLogSheet: some View {

        workLogSheetBody.aureaSheetChrome()

    }

    private var workLogSheetBody: some View {
        let fleet = AureaAgentFleet.load()
        let entries = AureaWorkHistory.build(
            workLog: prefs.workLog,
            notices: prefs.notices, fleet: fleet)
        let shown = AureaWorkHistory.filtered(
            entries, workHistoryFilter)
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaWorkHistory.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text(AureaWorkHistory.preparing)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Aurea.gold.opacity(0.25),
                                    in: Capsule())
                        .foregroundStyle(Theme.ink)
                }
                Text(AureaWorkHistory.note)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                if let windows = AureaWorkHistory
                    .windowsNotice(fleet) {
                    Text(windows)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Aurea.gold)
                        .accessibilityIdentifier(
                            "worklog-windows")
                }
                // Status filter chips with real counts:
                // 全部 / 実行中 / 完了 / 失敗 / 承認待ち.
                ScrollView(.horizontal,
                           showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AureaWorkHistory
                            .counts(entries),
                            id: \.filter) { item in
                            Button {
                                workHistoryFilter =
                                    item.filter
                            } label: {
                                Text(item.filter.label
                                     + " \(item.count)")
                                    .font(.caption
                                        .weight(.bold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        workHistoryFilter
                                            == item.filter
                                            ? Aurea.gold
                                            : Aurea.gold
                                                .opacity(0.18),
                                        in: Capsule())
                                    .foregroundStyle(
                                        Theme.ink)
                            }
                            .frame(minHeight: 44)
                            .accessibilityIdentifier(
                                "worklog-filter-"
                                + item.filter.rawValue)
                        }
                    }
                }
                if AureaWorkLog.canUndo(prefs.workLog.last) {
                    Button(AureaWorkLog.undoLabel) {
                        prefs.undoLastWork()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .accessibilityIdentifier("worklog-undo")
                }
                if shown.isEmpty {
                    Text(AureaWorkHistory.emptyMessage)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                ForEach(shown) { entry in
                    VStack(alignment: .leading,
                           spacing: 2) {
                        HStack(alignment: .top,
                               spacing: 8) {
                            Text(entry.status.label)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Aurea.gold.opacity(0.25),
                                    in: Capsule())
                                .foregroundStyle(Theme.ink)
                            Text(entry.title)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink)
                                .frame(maxWidth: .infinity,
                                       alignment: .leading)
                        }
                        Text("端末：" + entry.device
                             + (entry.agent.isEmpty
                                ? "" : " / " + entry.agent)
                             + "・"
                             + AureaWorkHistory
                                .utcText(entry.at))
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                    }
                    .accessibilityIdentifier(
                        "worklog-row-" + entry.id)
                }
                if !prefs.workLog.isEmpty {
                    Button("このiPhoneの作業履歴を消す") {
                        confirmClearWorkLog = true
                    }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
                    .foregroundStyle(Theme.stop)
                    .accessibilityIdentifier(
                        "worklog-clear")
                }
                Button("閉じる") { showWorkLog = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("worklog-sheet")
        .confirmationDialog(
            "作業履歴を消しますか",
            isPresented: $confirmClearWorkLog,
            titleVisibility: .visible) {
            Button("消す", role: .destructive) {
                prefs.clearWorkLog()
            }
            Button("やめる", role: .cancel) {}
        }
    }

    // MARK: - Build 70 notice inbox

    private var noticeSheet: some View {

        noticeSheetBody.aureaSheetChrome()

    }

    private var noticeSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "bell")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaNoticeInbox.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    if AureaMenuLabels
                        .item("notices")?.preparing
                        == true {
                        Text("準備中")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                Aurea.gold.opacity(0.25),
                                in: Capsule())
                            .foregroundStyle(Theme.ink)
                    }
                }
                // Real account notifications (same
                // production RPC as the web bell) +
                // device-link state; mark-read writes
                // are refused during emergency stop.
                AureaRealFeedSection(
                    emergencyStopped:
                        safety.emergencyStopped)
                Text("このiPhone内のお知らせ")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Text(AureaNoticeInbox.notice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                if prefs.notices.isEmpty {
                    Text(AureaNoticeInbox.emptyMessage)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                ForEach(Array(prefs.notices.reversed()
                    .enumerated()), id: \.offset) {
                    _, entry in
                    HStack(alignment: .top, spacing: 8) {
                        if !entry.read {
                            Circle()
                                .fill(Aurea.gold)
                                .frame(width: 8, height: 8)
                                .padding(.top, 6)
                        }
                        Text(AureaNoticeInbox.label(entry))
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity,
                                   alignment: .leading)
                        Text(Date(timeIntervalSince1970:
                                      entry.at),
                             style: .time)
                            .font(.caption)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if AureaNoticeInbox.unreadCount(
                    prefs.notices) > 0 {
                    Button("すべて既読にする") {
                        prefs.markNoticesRead()
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .accessibilityIdentifier(
                        "notices-mark-read")
                }
                if !prefs.notices.isEmpty {
                    Button("お知らせを消す") {
                        confirmClearNotices = true
                    }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
                    .foregroundStyle(Theme.stop)
                    .accessibilityIdentifier(
                        "notices-clear")
                }
                Button("閉じる") { showNotices = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.height(520)])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("notice-sheet")
        .confirmationDialog(
            "お知らせを消しますか",
            isPresented: $confirmClearNotices,
            titleVisibility: .visible) {
            Button("消す", role: .destructive) {
                prefs.clearNotices()
            }
            Button("やめる", role: .cancel) {}
        }
    }

    // MARK: - Build 74 credits + paid plans (preparing)

    private var creditsSheet: some View {

        creditsSheetBody.aureaSheetChrome()

    }

    private var creditsSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "creditcard")
                        .foregroundStyle(Aurea.gold)
                    Text(AureaCreditsPlan.title)
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    AureaReadablePill(text: "準備中")
                }
                Text(AureaCreditsPlan.notice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaCreditsPlan.weeklyFreeTitle)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Text(weeklyFree?.message
                     ?? "今週の無料枠を確認しています…")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "credits-weekly-free")
                if let fraction =
                    weeklyFree?.usedFraction {
                    ProgressView(value: fraction)
                        .tint(Aurea.gold)
                        .accessibilityIdentifier(
                            "credits-weekly-bar")
                        .accessibilityLabel(
                            weeklyFree?.message ?? "")
                }
                if let resetLine =
                    weeklyFree?.resetLine {
                    Text(resetLine)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                Text(AureaCreditsPlan.weeklyFreeNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Divider()
                Text(creditBalance?.message
                     ?? "残高を確認しています…")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "credits-balance")
                Divider()
                Text("有料プラン（月額）")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Text(AureaPlanUpgrade.commonNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                ForEach(AureaPlanUpgrade.rows,
                        id: \.plan.name) { row in
                    planCard(row)
                }
                if !planNotice.isEmpty {
                    Text(planNotice)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier(
                            "credits-plan-notice")
                }
                Divider()
                Text("クレジットを単発で買う")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
                Button("クレジットを買う（準備中）") {}
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
                    .disabled(true)
                    .accessibilityIdentifier(
                        "credits-buy-once")
                Text(AureaCreditsPlan
                    .purchaseDisabledReason)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button("閉じる") { showCredits = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("credits-sheet")
        .task {
            if planNotice.isEmpty,
               let wish = AureaPlanUpgrade.decodeWish(
                   UserDefaults.standard.string(
                       forKey: AureaPlanUpgrade
                           .wishDefaultsKey)) {
                planNotice = wish.statusText
            }
            let client = AureaAccountClient()
            weeklyFree = await client.weeklyFreeState()
            creditBalance = await client
                .creditBalanceState()
        }
    }

    // Launch-pack plan card: big price, tier name,
    // one-line description, checklist, neon frame.
    // おすすめ stands out in violet, All-in in gold.
    // Choosing only records an application wish on this
    // device (AureaPlanUpgrade); no contract, no charge.
    private func planCard(
        _ row: AureaPlanUpgrade.Row) -> some View {
        let accent = row.plan.isSpecial
            ? Aurea.gold
            : (row.recommended
                ? Aurea.violetSoft : Theme.hairline)
        let checklist: [String] = row.plan.isSpecial
            ? row.features
            : [row.creditsText,
               "有料クレジットはプレミアムティアにも使えます",
               "未使用分は残高に残ります",
               "解約はいつでも可能"]
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(row.plan.name)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Theme.ink)
                if let badge = row.badge {
                    Text(badge)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            row.plan.isSpecial
                                ? Aurea.gold
                                : Aurea.violetSoft,
                            in: Capsule())
                }
                AureaReadablePill(text: "準備中")
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline,
                   spacing: 8) {
                Text("$\(row.plan.priceUSD)")
                    .font(.system(size: 44,
                                  weight: .heavy,
                                  design: .rounded))
                    .foregroundStyle(
                        row.plan.isSpecial
                            || row.recommended
                            ? Aurea.gold : Theme.ink)
                Text("/月")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.ink2)
                Spacer(minLength: 0)
                Text(row.creditsText)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.ink)
            }
            if let setupText = row.setupText {
                Text(setupText)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Aurea.gold)
            }
            Text(row.description)
                .font(.subheadline)
                .foregroundStyle(Theme.ink2)
            Text(row.effectivePriceText)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
            Divider().overlay(accent.opacity(0.5))
            ForEach(checklist, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Aurea.gold)
                        .accessibilityHidden(true)
                    Text(item)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }
            }
            if row.plan.isSpecial {
                Text(AureaPlanUpgrade.specialNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            Button(AureaPlanUpgrade.chooseLabel) {
                let step = AureaPlanUpgrade.select(
                    row,
                    signedIn: AureaAccountClient()
                        .signedIn)
                switch step {
                case .confirm:
                    pendingPlanName = row.plan.name
                    planNotice = ""
                default:
                    pendingPlanName = nil
                    planNotice = step.message
                }
            }
            .font(.headline.weight(.bold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                LinearGradient(
                    colors: [Aurea.gold,
                             Color(red: 1, green: 0.72,
                                   blue: 0.1)],
                    startPoint: .top,
                    endPoint: .bottom),
                in: RoundedRectangle(
                    cornerRadius: 14,
                    style: .continuous))
            .shadow(color: Aurea.gold.opacity(0.35),
                    radius: 8, y: 2)
            .accessibilityIdentifier(
                "credits-plan-\(row.plan.name)")
            if pendingPlanName == row.plan.name {
                Text(AureaPlanUpgrade.confirmText(row))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button(AureaPlanUpgrade.confirmLabel) {
                    let now = Int64(
                        Date().timeIntervalSince1970
                            * 1000)
                    let step = AureaPlanUpgrade.confirm(
                        row, nowEpochMs: now)
                    if case .recorded(let wish) = step {
                        UserDefaults.standard.set(
                            wish.encoded,
                            forKey: AureaPlanUpgrade
                                .wishDefaultsKey)
                        planNotice = step.message
                            + "\n" + wish.statusText
                    }
                    pendingPlanName = nil
                }
                .font(.headline.weight(.bold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity,
                       minHeight: 52)
                .background(Aurea.gold,
                            in: RoundedRectangle(
                                cornerRadius: 14,
                                style: .continuous))
                .accessibilityIdentifier(
                    "credits-plan-confirm-"
                    + row.plan.name)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Theme.surface,
                         accent.opacity(0.14)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing),
            in: RoundedRectangle(
                cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(
            cornerRadius: 20, style: .continuous)
            .strokeBorder(
                accent,
                lineWidth: row.plan.isSpecial
                    ? 2.5
                    : (row.recommended ? 2 : 1)))
        .shadow(color: accent.opacity(
                    row.plan.isSpecial
                        || row.recommended ? 0.35 : 0.08),
                radius: 14, y: 4)
    }

    // MARK: - Build 41 search

    private var searchHits: [AureaChatSearch.Hit] {
        AureaChatSearch.hits(entries: prefs.history,
                             query: searchQuery)
    }
    private var searching: Bool {
        !AureaChatSearch.normalized(searchQuery).isEmpty
    }
    private var visibleHistory:
        [(offset: Int, element: AureaChatHistory.Entry)] {
        let all = Array(prefs.history.enumerated())
        guard searching else { return all }
        let hitIndices = Set(searchHits.map(\.index))
        return all.filter { hitIndices.contains($0.offset) }
    }
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.ink2)
            TextField(AureaChatSearch.placeholder,
                      text: $searchQuery)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .accessibilityIdentifier("chat-search-input")
            if searching {
                Text(AureaChatSearch.countLabel(
                    query: searchQuery, count: searchHits.count))
                    .font(.caption).foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier("chat-search-count")
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.ink2)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("検索を消す")
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 4)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14,
                                  style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .padding(.horizontal, 12).padding(.top, 8)
        .accessibilityIdentifier("chat-search-bar")
    }

    // MARK: - Transcript

    /// Build 46: one O(n) pass per render, not per bubble.
    private var readStates: [AureaChatUx.ReadState?] {
        AureaChatRenderPlan.readStates(
            fromUserFlags: prefs.history.map(\.fromUser))
    }
    /// Build 93/95: any real message (history,
    /// heard/reply, work log, typing/running, share
    /// notice, pin) makes the centre area
    /// conversation-first; before that only the small
    /// empty-state line shows, never a large frame.
    private var hasConversation: Bool {
        !prefs.history.isEmpty || !heard.isEmpty
            || !reply.isEmpty || engine.typing
            || engine.running || !shareNotice.isEmpty
            || prefs.pinnedText != nil
            || engine.log.contains {
                AureaHumanLine.display($0) != nil
            }
    }
    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: CGFloat(AureaChatStyle.transcriptSpacing)) {
                    if !searching && !hasConversation { emptyStateLine }
                    if let pinned = prefs.pinnedText {
                        // 2026-12-25 announcement band:
                        // megaphone + pinned message,
                        // one line closed / full open.
                        HStack(spacing: 8) {
                            Text("📣")
                                .font(.caption)
                                .accessibilityLabel(
                                    AureaChatLineUi
                                        .announceLabel)
                            Text(pinned)
                                .font(.footnote)
                                .foregroundStyle(Theme.ink)
                                .lineLimit(AureaChatLineUi
                                    .announceLineLimit(
                                        open: pinnedOpen))
                            Spacer(minLength: 0)
                            Button(pinnedOpen
                                   ? AureaChatLineUi
                                       .announceClose
                                   : AureaChatLineUi
                                       .announceOpen) {
                                pinnedOpen.toggle()
                            }
                            .font(.caption.bold())
                            .foregroundStyle(Aurea.goldDeep)
                            .frame(minWidth: 44,
                                   minHeight: 44)
                            Button {
                                prefs.setPinnedText(nil)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Theme.ink2)
                            }
                            .accessibilityLabel("ピン留めを外す")
                        }
                        .padding(12)
                        .background(Theme.surface,
                                    in: RoundedRectangle(
                                        cornerRadius: 14,
                                        style: .continuous))
                        .overlay(RoundedRectangle(
                            cornerRadius: 14, style: .continuous)
                            .strokeBorder(Aurea.gold.opacity(0.6),
                                          lineWidth: 1))
                        .accessibilityIdentifier("pinned-bar")
                    }
                    ForEach(visibleHistory, id: \.offset) {
                        index, entry in
                        // Build 64: measured worked time
                        // above the latest assistant bubble.
                        if !searching, !entry.fromUser,
                           index == prefs.history.count - 1,
                           let workedMs = engine.latestWorkedMs,
                           let worked = AureaWorkedTime.label(
                               durationMs: workedMs) {
                            Text(worked)
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                                .padding(.leading, 36)
                                .accessibilityIdentifier(
                                    "worked-time")
                        }
                        bubble(entry.text, mine: entry.fromUser,
                               readState: readStates.indices
                                   .contains(index)
                                   ? readStates[index] : nil,
                               sentAt: entry.sentAt,
                               stampIndex: entry.stampIndex)
                    }
                    // Build 64: connect card + clarify
                    // choices under the latest assistant
                    // bubble. The composer stays usable.
                    if !searching,
                       prefs.history.last?.fromUser == false {
                        if let card = engine.latestConnectCard {
                            connectCardView(card)
                        }
                        if !engine.latestChoices.isEmpty {
                            choiceChips
                        }
                    }
                    if !shareNotice.isEmpty {
                        bubble(shareNotice, mine: false)
                        if shareNeedsReconsent && !session.prepared && !active {
                            Button("画面共有を始める（許可し直す）",
                                   action: primary)
                                .buttonStyle(InstrumentKey(fill: Theme.hero))
                                .font(.subheadline.bold())
                                .accessibilityIdentifier("share-reconsent")
                        }
                    }
                    if let attachedImage {
                        HStack {
                            Spacer(minLength: 48)
                            attachedImage.resizable().scaledToFit()
                                .frame(maxWidth: 220, maxHeight: 220)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    if !heard.isEmpty { bubble(heard, mine: true) }
                    if !reply.isEmpty { bubble(reply, mine: false) }
                    ForEach(Array(engine.log.compactMap(
                        AureaHumanLine.display).enumerated()),
                        id: \.offset) { _, line in
                        bubble(line, mine: false)
                    }
                    if engine.typing {
                        statusBubble(
                            AureaAgentProfile.typingLabel(
                                name: profile.name))
                            .accessibilityIdentifier(
                                "typing-indicator")
                    } else if engine.running {
                        statusBubble(engine.status)
                            .accessibilityIdentifier(
                                "running-indicator")
                    }
                    Color.clear.frame(height: 1).id("chat-bottom")
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: engine.log.count) {
                withAnimation { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
            .onChange(of: prefs.history.count) {
                withAnimation { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
            .onChange(of: engine.typing) {
                withAnimation { proxy.scrollTo("chat-bottom", anchor: .bottom) }
            }
            // Build 111: opening the keyboard (or first
            // showing the chat) lands on the latest
            // message instead of a stale scroll position.
            .onChange(of: composerFocused) { _, focused in
                if focused {
                    withAnimation {
                        proxy.scrollTo("chat-bottom",
                                       anchor: .bottom)
                    }
                }
            }
            .onAppear {
                proxy.scrollTo("chat-bottom", anchor: .bottom)
            }
        }
    }

    /// Build 93: 入力中 / running state as a message row
    /// in the centre area (small dragon + one-line capsule,
    /// never wraps vertically).
    private func statusBubble(_ text: String) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Image("VertFace").resizable().scaledToFill()
                .frame(width: 28, height: 28)
                .clipShape(Circle())
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(text)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Theme.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(
                Aurea.gold.opacity(0.35), lineWidth: 0.75))
            Spacer(minLength: 48)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Build 95: no large waiting-state guide / dragon
    /// frame. Before the first message only one small
    /// line (plus the prepare button when screen share
    /// is not ready) sits at the top, so the message
    /// area keeps the full centre height. Work state
    /// (待機中 / 緊急停止中) stays in the top bar.
    private var emptyStateLine: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("下の入力欄に書くか、マイクで話してください。送信・購入・削除・署名の前には承認カードが出ます。")
                .font(.footnote).foregroundStyle(Theme.ink2)
            if !session.prepared && !active {
                Button(action: primary) {
                    Text("画面共有を始める")
                        .font(.footnote.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 14)
                        .frame(minHeight: CGFloat(
                            AureaA11y.minTapTarget))
                        .background(Theme.key, in: Capsule())
                        .overlay(Capsule().strokeBorder(
                            Aurea.gold.opacity(0.55),
                            lineWidth: 1))
                        .foregroundStyle(Theme.ink)
                }
                .accessibilityIdentifier("primary-action")
            }
            Text("開始時に0.01クレジット（ログイン時のみ）。画面の文字だけをサーバーへ送り、スクリーンショットは送りません。")
                .font(.caption2).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("empty-state-line")
    }

    /// LINE-style bubble: own right / other left with the
    /// Vert face, 既読 + real time at the bubble's lower
    /// side (no time when the entry has none -- older
    /// history and live log lines show none). No
    /// always-visible action buttons: long-press the
    /// bubble for the emoji row on top, ＋ for more, then
    /// 返信 / コピー / シェア / 選択 / ピン留め (LINE-style,
    /// same shape as Android). Quote / copy / share /
    /// select text is secret-redacted; emoji stay in
    /// this session only.
    private func bubble(_ text: String, mine: Bool,
                        readState: AureaChatUx.ReadState? = nil,
                        sentAt: Double? = nil,
                        stampIndex: Int? = nil)
        -> some View {
        HStack(alignment: .top, spacing: 8) {
            if mine { Spacer(minLength: 48) }
            if !mine {
                Image("VertFace").resizable().scaledToFill()
                    .frame(width: 28, height: 28).clipShape(Circle())
                    .accessibilityHidden(true)
            }
            VStack(alignment: mine ? .trailing : .leading,
                   spacing: 3) {
              HStack(alignment: .bottom, spacing: 4) {
                if mine {
                    bubbleMeta(readState: readState,
                               sentAt: sentAt, mine: true)
                }
                if mine, let stampIndex,
                   AureaChatStamps.isValid(stampIndex) {
                    // Chat stamp: big official-character
                    // image + the sent word on top. Time /
                    // read state sit at its lower side and
                    // the long-press emoji menu below is
                    // unchanged.
                    stampFigure(index: stampIndex,
                                word: text, side: 200,
                                wordSize: 24)
                        .accessibilityLabel(
                            AureaA11y.bubbleLabel(
                                mine: mine, text: text))
                } else {
                Text(mine ? text
                     : AureaChatUx.formattedReply(
                        expandedBubbles.contains(text.hashValue)
                            ? text
                            : AureaChatUx
                                .collapsedBubbleText(text)))
                    .font(.subheadline)
                    .lineSpacing(CGFloat(
                        AureaChatStyle.bubbleLineSpacing))
                    .foregroundStyle(mine ? Color.black : Theme.ink)
                    .padding(.horizontal, CGFloat(
                        AureaChatStyle.bubblePaddingH))
                    .padding(.vertical, CGFloat(
                        AureaChatStyle.bubblePaddingV))
                    .background(mine ? AnyShapeStyle(LinearGradient(
                                    colors: [Aurea.gold, Aurea.violetSoft],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                                     : AnyShapeStyle(Theme.surface),
                                in: RoundedRectangle(cornerRadius: CGFloat(AureaChatStyle.bubbleRadius), style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: CGFloat(AureaChatStyle.bubbleRadius), style: .continuous)
                        .strokeBorder(mine ? Color.clear
                                      : Aurea.gold.opacity(0.35),
                                      lineWidth: 0.75))
                    .shadow(color: Aurea.violet.opacity(
                                mine ? 0.18 : 0.10),
                            radius: 6, y: 2)
                    .accessibilityLabel(AureaA11y.bubbleLabel(
                        mine: mine, text: text))
                }
                if !mine {
                    bubbleMeta(readState: nil,
                               sentAt: sentAt, mine: false)
                }
              }
                if !mine, AureaChatUx.isLongBubble(text) {
                    Button {
                        if expandedBubbles
                            .contains(text.hashValue) {
                            expandedBubbles
                                .remove(text.hashValue)
                        } else {
                            expandedBubbles
                                .insert(text.hashValue)
                        }
                    } label: {
                        Text(expandedBubbles
                                .contains(text.hashValue)
                             ? AureaChatUx.readLessLabel
                             : AureaChatUx.readMoreLabel)
                            .font(.caption.bold())
                            .foregroundStyle(Aurea.goldDeep)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityIdentifier("bubble-read-more")
                }
                // 2026-12-25: no always-visible pin /
                // quote chips -- 44pt buttons under every
                // bubble squeezed the conversation. Both
                // live in the long-press menu now (返信 /
                // ピン留め); only a tiny mark remains
                // when actually pinned or reacted to.
                let pinned = AureaChatPin.matches(
                    entryText: text,
                    pinned: prefs.pinnedText)
                if pinned || reactions[text] != nil {
                    HStack(spacing: 4) {
                        if pinned {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(
                                    Aurea.goldDeep)
                                .accessibilityLabel(
                                    AureaChatPin.chipLabel(
                                        isPinned: true))
                        }
                        if let reaction = reactions[text] {
                            Text(reaction).font(.caption)
                        }
                    }
                }
                // 2026-12-25 link preview card
                // (AureaChatLineUi): host only, the page
                // is never fetched; tapping opens it.
                if let preview = AureaChatLineUi
                    .linkPreview(text),
                   let url = URL(string: preview.url) {
                    Link(destination: url) {
                        VStack(alignment: .leading,
                               spacing: 2) {
                            Text("🔗 " + preview.host)
                                .font(.subheadline.bold())
                                .foregroundStyle(
                                    Aurea.goldDeep)
                            Text(preview.url)
                                .font(.caption)
                                .foregroundStyle(Theme.ink2)
                                .lineLimit(1)
                            Text(AureaChatLineUi
                                .linkPreviewNote)
                                .font(.caption2)
                                .foregroundStyle(Theme.ink2)
                        }
                        .frame(maxWidth: .infinity,
                               alignment: .leading)
                        .padding(12)
                        .background(Theme.surface,
                            in: RoundedRectangle(
                                cornerRadius: 14,
                                style: .continuous))
                        .overlay(RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous)
                            .strokeBorder(Aurea.violet
                                .opacity(0.6), lineWidth: 1))
                    }
                    .accessibilityLabel(
                        "リンク " + preview.host)
                }
            }
            .contextMenu {
                // Emoji row first (ControlGroup renders the
                // compact horizontal row inside the menu);
                // ＋ opens the rest. No text label for emoji.
                ControlGroup {
                    ForEach(AureaChatUx.longPressMenuItems,
                            id: \.self) { reaction in
                        Button {
                            reactions[text] =
                                AureaChatUx.toggledReaction(
                                    current: reactions[text],
                                    tapped: reaction)
                        } label: {
                            Text(reaction)
                        }
                        .accessibilityLabel(
                            AureaA11y.reactionLabel(reaction))
                    }
                }
                Divider()
                if AureaChatUx.canQuote(text) {
                    Button {
                        quoteText =
                            AureaChatUx.quotePreview(text)
                        composerFocused = true
                    } label: {
                        Label(AureaChatUx.replyMenuLabel,
                              systemImage:
                                "arrowshape.turn.up.left")
                    }
                }
                Button {
                    UIPasteboard.general.string =
                        AureaChatUx.menuText(text)
                } label: {
                    Label(AureaChatUx.copyMenuLabel,
                          systemImage: "doc.on.doc")
                }
                ShareLink(item: AureaChatUx.menuText(text)) {
                    Label(AureaChatUx.shareMenuLabel,
                          systemImage: "square.and.arrow.up")
                }
                Button {
                    selectSheetText =
                        AureaChatUx.menuText(text)
                    selectSheetCopied = false
                    showSelectSheet = true
                } label: {
                    Label(AureaChatUx.selectMenuLabel,
                          systemImage: "text.cursor")
                }
                if AureaChatUx.canQuote(text) {
                    let pinned = AureaChatPin.matches(
                        entryText: text,
                        pinned: prefs.pinnedText)
                    Button {
                        prefs.setPinnedText(
                            AureaChatPin.toggled(
                                current: prefs.pinnedText,
                                tapped: text))
                    } label: {
                        Label(AureaA11y.pinLabel(
                                isPinned: pinned),
                              systemImage: pinned
                                ? "pin.slash" : "pin")
                    }
                }
                // 2026-12-25 menu grid extras
                // (AureaChatLineUi): only the items this
                // menu did not have. メモ保存 is a real
                // on-device save; the rest are 準備中 and
                // only explain themselves. (contextMenu
                // has no grid, so these are rows here;
                // the Friends screen shows the grid.)
                Divider()
                ForEach(AureaChatLineUi.aiChatExtras) {
                    item in
                    Button {
                        if item.id == "remind" {
                            prefs.addMemoryNote(
                                "リマインド: "
                                + AureaChatUx.menuText(text))
                            chatLineNotice =
                                "リマインドを保存しました（端末内のみ）。"
                        } else if item.id == "recall" {
                            chatLineNotice =
                                AureaChatUx.canRecall(
                                    mine: mine, sentAt: sentAt,
                                    now: Date()
                                        .timeIntervalSince1970)
                                ? AureaChatUx.recalledLabel
                                  + "（端末内のみ）"
                                : "取り消せるのは自分の送信分だけです（24時間以内）。"
                        } else if item.id == "team" {
                            draft = "この会話からエージェントチームを結成して："
                                + AureaChatUx.menuText(text)
                            composerFocused = true
                        } else if item.id == "memo" {
                            prefs.addMemoryNote(
                                AureaChatUx.menuText(text))
                            chatLineNotice =
                                "メモに保存しました（端末内のみ）。"
                        } else {
                            chatLineNotice = item.noteJa
                        }
                    } label: {
                        Label(
                            item.label(lang: "ja")
                                + (item.preparing
                                   ? "（準備中）" : ""),
                            systemImage: item.id == "memo"
                                ? "note.text"
                                : "hourglass")
                    }
                }
            }
            if !mine { Spacer(minLength: 48) }
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }

    /// 既読 over time at the bubble's lower side, LINE
    /// style. Either part is omitted when it has no real
    /// value, so old history shows no invented time.
    @ViewBuilder
    private func bubbleMeta(
        readState: AureaChatUx.ReadState?,
        sentAt: Double?, mine: Bool
    ) -> some View {
        let time = AureaChatUx.timeLabel(sentAt: sentAt)
        if readState != nil || time != nil {
            VStack(alignment: mine ? .trailing : .leading,
                   spacing: 1) {
                if mine, let readState {
                    Text(AureaChatUx.readLabel(readState))
                }
                if let time { Text(time) }
            }
            .font(.caption2)
            .foregroundStyle(Theme.ink2)
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityIdentifier(
                mine ? "bubble-meta-mine"
                     : "bubble-meta-other")
        }
    }

    /// 選択 sheet: the message as selectable text, so a
    /// part can be picked and copied / shared (iOS text selection
    /// inside a bubble itself is not available).
    private var selectTextSheet: some View {
        selectTextSheetBody.aureaSheetChrome()
    }
    private var selectTextSheetBody: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(AureaChatUx.selectMenuLabel)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("閉じる") {
                    showSelectSheet = false
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
            }
            ScrollView {
                Text(selectSheetText)
                    .font(.body)
                    .foregroundStyle(Theme.ink)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity,
                           alignment: .leading)
            }
            HStack(spacing: 12) {
                Text("長押しで部分を選んでコピー・シェアできます。")
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
                Spacer()
                Button {
                    UIPasteboard.general.string =
                        selectSheetText
                    selectSheetCopied = true
                } label: {
                    Label(selectSheetCopied
                            ? "コピーしました" : "全文コピー",
                          systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
                .accessibilityIdentifier(
                    "select-sheet-copy-all")
                ShareLink(item: selectSheetText) {
                    Label("全文シェア",
                          systemImage:
                            "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
                .accessibilityIdentifier(
                    "select-sheet-share-all")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity,
               maxHeight: .infinity,
               alignment: .topLeading)
        .background(Theme.paper)
        .presentationDetents([.medium, .large])
        .accessibilityIdentifier("select-text-sheet")
    }

    private var quoteBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrowshape.turn.up.left")
                .font(.caption.weight(.bold))
                .foregroundStyle(Aurea.goldDeep)
            Text(AureaChatUx.quoteLabel)
                .font(.caption.weight(.bold))
                .foregroundStyle(Aurea.goldDeep)
            Text(quoteText ?? "")
                .font(.footnote).foregroundStyle(Theme.ink2)
                .lineLimit(1)
            Spacer(minLength: 0)
            Button {
                quoteText = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.ink2)
            }
            .accessibilityLabel("引用を取り消す")
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14,
                                  style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .padding(.horizontal, 12).padding(.top, 6)
        .accessibilityIdentifier("quote-bar")
    }

    /// Button collapse toggle (2026-12-27): one row
    /// that stores the auxiliary button rows
    /// (suggestions / screen share / workbar / AI
    /// suggestions) so the chat screen stays readable.
    private var extraButtonsToggle: some View {
        Button {
            showExtraButtons.toggle()
        } label: {
            Text(showExtraButtons
                 ? "できること ▴" : "できること ▾")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity,
                       minHeight: CGFloat(
                           AureaA11y.minTapTarget))
                .background(Theme.key, in: Capsule())
                .overlay(Capsule().strokeBorder(
                    Theme.hairline, lineWidth: 0.5))
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .accessibilityIdentifier("extra-buttons-toggle")
    }

    /// Build 39: tap a chip to send it at once; typing
    /// freely in the composer works exactly as before.
    private var suggestionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AureaChatSuggestions.suggestions(
                    lastReply: prefs.history.last(where: {
                        !$0.fromUser })?.text), id: \.self) { chip in
                    Button { sendGoal(chip) } label: {
                        Text(chip).lineLimit(1)
                            .fixedSize(horizontal: true,
                                       vertical: false)
                    }
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12)
                        .frame(minHeight: CGFloat(
                            AureaA11y.minTapTarget))
                        .background(Theme.key, in: Capsule())
                        .overlay(Capsule().strokeBorder(
                            Theme.hairline, lineWidth: 0.5))
                        .foregroundStyle(Theme.ink)
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 6)
        .accessibilityIdentifier("suggestion-chips")
    }

    /// 2026-12-25 AI suggestion bar under the composer
    /// (AureaChatLineUi): お願い / 日程調整 / 返信提案 /
    /// 話題提案. Tapping only fills a draft; sending
    /// stays the user's own tap.
    private var aiSuggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AureaChatLineUi.aiSuggestions) {
                    suggestion in
                    Button {
                        draft = suggestion.draftJa
                        composerFocused = true
                    } label: {
                        Text("✦ "
                             + suggestion.label(lang: "ja"))
                            .lineLimit(1)
                            .fixedSize(horizontal: true,
                                       vertical: false)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 12)
                    .frame(minHeight: CGFloat(
                        AureaA11y.minTapTarget))
                    .background(Theme.key, in: Capsule())
                    .overlay(Capsule().strokeBorder(
                        Aurea.violet.opacity(0.6),
                        lineWidth: 1))
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 2).padding(.bottom, 4)
        .accessibilityIdentifier("ai-suggestion-bar")
    }

    /// Chat work bar (2026-12-26): task chips above the
    /// composer. Tapping only fills a prompt starter;
    /// sending stays the user's tap. Status shows the
    /// real draft length / quote state.
    private var chatWorkbar: some View {
        let lang = AureaChatWorkbar.currentLang()
        return VStack(alignment: .leading, spacing: 2) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(0..<AureaChatWorkbar.taskCount,
                            id: \.self) { index in
                        Button {
                            draft = AureaChatWorkbar
                                .filledDraft(
                                    current: draft,
                                    task: index, lang: lang)
                            composerFocused = true
                        } label: {
                            Text(AureaChatWorkbar.label(
                                index, lang: lang))
                                .lineLimit(1)
                                .fixedSize(horizontal: true,
                                           vertical: false)
                        }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 14)
                        .frame(minHeight: CGFloat(
                            AureaA11y.minTapTarget))
                        .background(Theme.key, in: Capsule())
                        .overlay(Capsule().strokeBorder(
                            Aurea.gold.opacity(0.55),
                            lineWidth: 1))
                        .accessibilityIdentifier(
                            "workbar-chip-\(index)")
                    }
                    if !draft.isEmpty {
                        Button(AureaChatWorkbar
                            .words(lang: lang)[9]) {
                            draft = ""
                            composerFocused = true
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.ink2)
                        .padding(.horizontal, 12)
                        .frame(minHeight: CGFloat(
                            AureaA11y.minTapTarget))
                        .accessibilityIdentifier(
                            "workbar-clear")
                    }
                }
                .padding(.horizontal, 12)
            }
            Text(AureaChatWorkbar.statusText(
                draft: draft, attached: 0,
                quoting: quoteText != nil, lang: lang))
                .font(.caption2)
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 16)
                .lineLimit(1)
        }
        .padding(.top, 4)
        .accessibilityIdentifier("chat-workbar")
    }

    /// Build 64 clarify/connect choices: capsule chips
    /// under the latest assistant bubble, 44pt targets,
    /// gold/violet frame. Tapping sends the exact text
    /// through the normal send path; chips disable while
    /// sending. Emergency stop hides operation-starting
    /// choices and keeps conversation ones. The dashed
    /// 自分で書く chip only focuses the composer.
    private var choiceChips: some View {
        let visible = AureaChatChoices.visible(
            engine.latestChoices,
            emergencyStopped: safety.emergencyStopped)
        // Build 93: one-row horizontal scroll, nowrap, so
        // long choices never break one character per line.
        return ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 8) {
            ForEach(visible, id: \.self) { choice in
                Button { sendGoal(choice) } label: {
                    Text(choice).lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                }
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: CGFloat(
                        AureaA11y.minTapTarget))
                    .background(Theme.key, in: Capsule())
                    .overlay(Capsule().strokeBorder(
                        LinearGradient(
                            colors: [Aurea.gold.opacity(0.8),
                                     Aurea.violet.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing),
                        lineWidth: 1))
                    .foregroundStyle(Theme.ink)
                    .disabled(!AureaChatChoices.isEnabled(
                        sending: engine.running,
                        emergencyStopped:
                            safety.emergencyStopped,
                        choice: choice))
                    .accessibilityIdentifier("choice-chip")
            }
            Button {
                composerFocused = true
            } label: {
                Text(AureaChatChoices.selfWriteLabel)
                    .lineLimit(1)
                    .fixedSize(horizontal: true,
                               vertical: false)
            }
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 12)
            .frame(minHeight: CGFloat(
                AureaA11y.minTapTarget))
            .background(Theme.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(
                Theme.ink2,
                style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
            .foregroundStyle(Theme.ink2)
            .accessibilityIdentifier("choice-self-write")
          }
          .padding(.leading, 36).padding(.trailing, 4)
        }
        .accessibilityIdentifier("choice-chips")
    }

    /// Build 64 connect card: mark + name + state pill +
    /// desc + numbered steps + place. Preparing keeps the
    /// button disabled (alt link when present); available
    /// opens action_url. Partner cards add the prefilled
    /// site URL / ID / secure password / consent form;
    /// saving is preparing, the password never goes
    /// through chat and is never stored in plain text.
    private func connectCardView(_ card: AureaConnectCard)
        -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(card.mark)
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .background(Theme.key,
                                in: RoundedRectangle(
                                    cornerRadius: 12,
                                    style: .continuous))
                    .overlay(RoundedRectangle(
                        cornerRadius: 12, style: .continuous)
                        .strokeBorder(Aurea.gold.opacity(0.6),
                                      lineWidth: 1))
                    .accessibilityHidden(true)
                Text(card.name)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
                Text(card.stateLabel)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(
                        card.isAvailable ? Aurea.gold
                            : Theme.hairline,
                        lineWidth: 1))
                    .foregroundStyle(card.isAvailable
                        ? Aurea.goldDeep : Theme.ink2)
            }
            if !card.desc.isEmpty {
                Text(card.desc)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
            }
            ForEach(Array(card.steps.enumerated()),
                    id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 8) {
                    Text("\(index + 1)")
                        .font(.caption.weight(.bold))
                        .frame(width: 20, height: 20)
                        .background(Aurea.gold.opacity(0.25),
                                    in: Circle())
                        .foregroundStyle(Aurea.goldDeep)
                    Text(step)
                        .font(.footnote)
                        .foregroundStyle(Theme.ink)
                }
            }
            if !card.place.isEmpty {
                Text(card.place)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            if card.partner {
                partnerForm(card)
            }
            Button(card.actionLabel) {
                if let url = card.resolvedActionURL {
                    openURL(url)
                }
            }
            .font(.subheadline.bold())
            .frame(maxWidth: .infinity,
                   minHeight: CGFloat(AureaA11y.minTapTarget))
            .background(card.canOpenAction
                            ? AnyShapeStyle(LinearGradient(
                                colors: [Aurea.gold,
                                         Aurea.violetSoft],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing))
                            : AnyShapeStyle(Theme.key),
                        in: Capsule())
            .foregroundStyle(card.canOpenAction
                                ? Color.black : Theme.ink2)
            .disabled(!card.canOpenAction)
            .accessibilityIdentifier("connect-action")
            if let altURL = card.resolvedAltURL {
                Button(card.altLabel) { openURL(altURL) }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: CGFloat(
                        AureaA11y.minTapTarget))
                    .foregroundStyle(Aurea.goldDeep)
                    .accessibilityIdentifier("connect-alt")
            }
            connectGuideRow
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface,
                    in: RoundedRectangle(
                        cornerRadius: Aurea.radius,
                        style: .continuous))
        .overlay(RoundedRectangle(
            cornerRadius: Aurea.radius, style: .continuous)
            .strokeBorder(LinearGradient(
                colors: [Aurea.gold.opacity(0.7),
                         Aurea.violet.opacity(0.7)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing),
                lineWidth: 1))
        .padding(.leading, 36)
        .accessibilityIdentifier("connect-card")
        .onAppear { syncPartnerForm(card) }
        .onChange(of: card.service + card.siteURL) { _, _ in
            syncPartnerForm(card)
        }
        .onChange(of: safety.emergencyStopped) { _, stopped in
            if stopped { partnerPassword = "" }
        }
    }

    /// Prefill the partner site URL once per card and
    /// clear any typed secret when the card changes.
    private func syncPartnerForm(_ card: AureaConnectCard) {
        let key = card.service + "|" + card.siteURL
        guard partnerCardKey != key else { return }
        partnerCardKey = key
        partnerSiteURL = card.siteURL
        partnerId = ""
        partnerPassword = ""
        partnerConsent = false
        partnerNote = ""
    }

    /// Save to the on-device Keychain vault only
    /// (build109). The secret is cleared either way and
    /// never enters chat, history or a server request.
    private func savePartnerToVault() {
        guard AureaPartnerCardForm.canSave(
            siteURL: partnerSiteURL, id: partnerId,
            password: partnerPassword,
            consent: partnerConsent,
            emergencyStopped: safety.emergencyStopped),
              let site = AureaPartnerCardForm.vaultSite(
                siteURL: partnerSiteURL)
        else { return }
        let ok = AureaKeychainVault().put(
            site: site,
            username: partnerId.trimmingCharacters(
                in: .whitespacesAndNewlines),
            secret: partnerPassword)
        partnerPassword = ""
        partnerConsent = false
        partnerNote = ok
            ? AureaPartnerCardForm.savedNote
            : AureaPartnerCardForm.saveFailedNote
    }

    private func partnerForm(_ card: AureaConnectCard)
        -> some View {
        let canEnter = AureaPartnerCardForm.canEnter(
            emergencyStopped: safety.emergencyStopped)
        return VStack(alignment: .leading, spacing: 8) {
            TextField(AureaPartnerCardForm.siteLabel,
                      text: $partnerSiteURL)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .disabled(!canEnter)
                .accessibilityIdentifier("partner-site")
            TextField(AureaPartnerCardForm.idLabel,
                      text: $partnerId)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .disabled(!canEnter)
                .accessibilityIdentifier("partner-id")
            SecureField(AureaPartnerCardForm.passwordLabel,
                        text: $partnerPassword)
                .textFieldStyle(.roundedBorder)
                .disabled(!canEnter)
                .accessibilityIdentifier("partner-password")
            Toggle(AureaPartnerCardForm.consentLabel,
                   isOn: $partnerConsent)
                .font(.footnote)
                .disabled(!canEnter)
                .accessibilityIdentifier("partner-consent")
            Text(safety.emergencyStopped
                    ? AureaPartnerCardForm.emergencyNote
                    : AureaPartnerCardForm.saveNote)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
            Button("記憶する") {
                savePartnerToVault()
            }
                .font(.footnote.weight(.semibold))
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
                .disabled(!AureaPartnerCardForm.canSave(
                    siteURL: partnerSiteURL, id: partnerId,
                    password: partnerPassword,
                    consent: partnerConsent,
                    emergencyStopped:
                        safety.emergencyStopped))
                .accessibilityIdentifier("partner-save")
            if !partnerNote.isEmpty {
                Text(partnerNote)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier(
                        "partner-save-note")
            }
        }
    }

    /// Guide row + place switcher, same wording as Web.
    private var connectGuideRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(AureaConnectGuide.guideLabel) {
                if let url = URL(
                    string: AureaConnectGuide.workspaceURL) {
                    openURL(url)
                }
            }
            .font(.footnote.weight(.semibold))
            .frame(minHeight: CGFloat(AureaA11y.minTapTarget))
            .foregroundStyle(Aurea.goldDeep)
            .accessibilityIdentifier("connect-guide")
            HStack(spacing: 8) {
                Button(AureaConnectGuide.serverLabel) {
                    placeIsPc = false
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
                .background(!placeIsPc
                                ? Aurea.gold.opacity(0.25)
                                : Theme.surface,
                            in: Capsule())
                .overlay(Capsule().strokeBorder(
                    !placeIsPc ? Aurea.gold : Theme.hairline,
                    lineWidth: 1))
                .foregroundStyle(Theme.ink)
                Button(AureaConnectGuide.pcLabel) {
                    placeIsPc = true
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .frame(minHeight: CGFloat(
                    AureaA11y.minTapTarget))
                .background(placeIsPc
                                ? Aurea.gold.opacity(0.25)
                                : Theme.surface,
                            in: Capsule())
                .overlay(Capsule().strokeBorder(
                    placeIsPc ? Aurea.gold : Theme.hairline,
                    lineWidth: 1))
                .foregroundStyle(Theme.ink)
            }
            if placeIsPc {
                Text(AureaConnectGuide.pcNote)
                    .font(.caption)
                    .foregroundStyle(Theme.ink2)
            }
            Text(AureaConnectGuide.noticeNote)
                .font(.caption)
                .foregroundStyle(Theme.ink2)
        }
    }

    /// Build 37: queued sends, in order, each cancellable.
    private var queueBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(engine.queuedGoals.enumerated()),
                    id: \.offset) { index, goal in
                HStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.caption).foregroundStyle(Aurea.goldDeep)
                    Text(AureaChatQueue.label(index: index,
                                              item: goal))
                        .font(.footnote).foregroundStyle(Theme.ink2)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Button {
                        engine.cancelQueued(at: index)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.ink2)
                    }
                    .accessibilityLabel("待ちを取り消す")
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14,
                                  style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .padding(.horizontal, 12).padding(.top, 6)
        .accessibilityIdentifier("queue-bar")
    }

    /// Offline / confidential banner (2026-12-27,
    /// preparing): explicit state, no external send,
    /// honest model-missing line, confidential
    /// toggle. Held work is approved by hand only.
    private func offlineModeBar(
        _ banner: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .font(.caption)
                    .foregroundStyle(Aurea.warn)
                Text(banner)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            Toggle(isOn: $engine.confidentialMode) {
                Text("機密モード（外部送信なし）")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
            }
            .accessibilityIdentifier(
                "confidential-mode-toggle")
            Text(AureaOfflineMode.canDoText)
                .font(.caption2)
                .foregroundStyle(Theme.ink2)
            Text(AureaOfflineMode.cannotDoText)
                .font(.caption2)
                .foregroundStyle(Theme.ink2)
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14,
                                  style: .continuous)
            .strokeBorder(Aurea.warn.opacity(0.6),
                          lineWidth: 0.75))
        .padding(.horizontal, 12).padding(.top, 6)
        .accessibilityIdentifier("offline-mode-bar")
    }

    /// Build 51: offline display + manual resend queue.
    /// Build 72: shows what is waiting (redacted preview)
    /// and that it survives closing the app; resend is
    /// still manual only.
    private var offlineBar: some View {
        VStack(alignment: .leading, spacing: 4) {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
                .font(.caption).foregroundStyle(Aurea.warn)
            Text(AureaOfflineQueue.label(
                count: engine.offlineQueued.count))
                .font(.footnote).foregroundStyle(Theme.ink2)
                .lineLimit(2)
            Spacer(minLength: 0)
            Button(AureaOfflineQueue.resendLabel) {
                engine.resendOffline()
            }
            .font(.footnote.weight(.bold))
            .frame(minHeight: CGFloat(AureaA11y.minTapTarget))
            .disabled(engine.running)
            .accessibilityIdentifier("offline-resend")
            Button(AureaOfflineQueue.discardLabel) {
                engine.discardOffline()
            }
            .font(.footnote)
            .frame(minHeight: CGFloat(AureaA11y.minTapTarget))
            .foregroundStyle(Theme.ink2)
            .accessibilityIdentifier("offline-discard")
        }
        ForEach(engine.offlineQueued, id: \.self) { item in
            Text(AureaOfflineQueue.previewLine(item))
                .font(.caption).foregroundStyle(Theme.ink2)
                .lineLimit(1)
        }
        Text(AureaOfflineQueue.notice)
            .font(.caption2).foregroundStyle(Theme.ink2)
            .lineLimit(2)
            .accessibilityIdentifier("offline-notice")
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Theme.surface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14,
                                  style: .continuous)
            .strokeBorder(Aurea.warn.opacity(0.6),
                          lineWidth: 0.75))
        .padding(.horizontal, 12).padding(.top, 6)
        .accessibilityIdentifier("offline-bar")
    }

    // MARK: - Emergency stop (always on screen, unchanged safety spec)

    private var emergencyRow: some View {
        // Build 68: while stopped the clear bar is alone
        // and full width, always visible on the main
        // screen; no spacer or warning squeezes it.
        VStack(spacing: 6) {
            if safety.anyApprovalOff {
                Label("承認OFFのカテゴリがあります", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.weight(.semibold)).foregroundStyle(Aurea.warn)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if safety.emergencyStopped {
                // Build 44: full-width leading bar (56pt) so
                // AssistiveTouch over the right edge cannot
                // cover the whole target.
                Button {
                    safety.clearEmergencyStop()
                } label: {
                    Label(AureaEmergencyClearLayout.label,
                          systemImage: "play.circle.fill")
                        .font(.footnote.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 18)
                        .frame(maxWidth: .infinity,
                               minHeight: CGFloat(
                                   AureaEmergencyClearLayout
                                       .minHeight),
                               alignment: .leading)
                        .background(Theme.signal,
                                    in: RoundedRectangle(
                                        cornerRadius: 16,
                                        style: .continuous))
                        .foregroundStyle(.white)
                        .contentShape(RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous))
                }
                .accessibilityIdentifier("emergency-stop-clear")
                .accessibilityHint(
                    AureaEmergencyClearLayout.hint)
            }
        }
        .padding(.horizontal, 16).padding(.top, 6)
    }

    // MARK: - Chat share bar (2026-12-25)

    /// Screen share / app operation, one tap from the
    /// chat screen: the bar sits directly above the
    /// composer. Start goes straight to the OS picker
    /// (primary); while sharing or operating it shows
    /// the state and a stop button. Broadcast stop is
    /// the system picker's own tap, so that button
    /// opens the share sheet with the picker first.
    private var chatShareBar: some View {
        let bar = AureaBroadcastCopy.chatBar(
            emergencyStopped: safety.emergencyStopped,
            operationActive: active,
            phase: broadcastState.phase)
        return HStack(spacing: 10) {
            Image(systemName: bar.sharing
                  ? "rectangle.on.rectangle.fill"
                  : "rectangle.on.rectangle")
                .font(.body.weight(.semibold))
                .foregroundStyle(bar.sharing
                                 ? Theme.stop : Aurea.gold)
            Text(bar.status)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
            if bar.sharing {
                Circle().fill(Theme.stop)
                    .frame(width: 9, height: 9)
            }
            Spacer(minLength: 0)
            Button {
                switch bar.action {
                case .start, .stopOperation:
                    primary()
                case .stopBroadcast:
                    showBroadcast = true
                case .disabled:
                    break
                }
            } label: {
                Text(bar.button)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(1)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(
                        bar.action == .disabled
                            ? Theme.key
                            : bar.sharing
                                ? Theme.stop : Aurea.gold,
                        in: Capsule())
                    .foregroundStyle(
                        bar.action == .disabled
                            ? Theme.ink2
                            : bar.sharing
                                ? .white : .black)
            }
            .disabled(bar.action == .disabled)
            .accessibilityIdentifier("chat-share-button")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .background(Theme.surface,
                    in: RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous))
        .overlay(RoundedRectangle(
            cornerRadius: 18, style: .continuous)
            .strokeBorder(
                bar.sharing ? Theme.stop
                    : Theme.hairline,
                lineWidth: bar.sharing ? 1 : 0.5))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .accessibilityIdentifier("chat-share-bar")
        .task {
            while !Task.isCancelled {
                broadcastState.refreshPhaseOnly()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    // MARK: - Composer

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 6) {
            // Chat "+" (2026-12-26 reorg): only what
            // the conversation needs. Everything else
            // lives in the top-left menu.
            Menu {
                Button(AureaMenuLabels.label("photoVideo"),
                       systemImage: "photo") {
                    showPhotoPicker = true
                }
                Button(AureaMenuLabels.label("fileSend"),
                       systemImage: "doc") {
                    showFilePicker = true
                }
                Button(AureaMenuLabels.label("voiceMemo"),
                       systemImage: "waveform") {
                    showVoiceMemo = true
                }
                Button("できること（調べる・作る・直す・お願い）",
                       systemImage: "sparkles") {
                    showExtraButtons.toggle()
                }
            } label: {
                Image(systemName: "plus")
                    .font(.body.weight(.bold))
                    .frame(width: CGFloat(AureaA11y.minTapTarget), height: CGFloat(AureaA11y.minTapTarget))
                    .background(Theme.key, in: Circle())
                    .foregroundStyle(Theme.ink)
            }
            .accessibilityIdentifier("composer-plus")
            .accessibilityLabel("その他")

            // Chat stamps (2026-12-26): smiley button
            // beside the input opens the stamp panel
            // under the composer.
            Button {
                showStampPanel.toggle()
                if showStampPanel { composerFocused = false }
            } label: {
                Image(systemName: "face.smiling")
                    .font(.body.weight(.semibold))
                    .frame(width: CGFloat(AureaA11y.minTapTarget), height: CGFloat(AureaA11y.minTapTarget))
                    .background(showStampPanel
                                ? Aurea.gold.opacity(0.35)
                                : Theme.key, in: Circle())
                    .foregroundStyle(Theme.ink)
            }
            .buttonStyle(AureaMicroPressStyle())
            .accessibilityIdentifier("composer-stamps")
            .accessibilityLabel(AureaChatStamps
                .stampsLabel(lang: AureaChatStamps
                    .currentLang()))

            TextField("AUREAに指示する", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .focused($composerFocused)
                .padding(.vertical, 9)
                .layoutPriority(1)
                .accessibilityIdentifier("chat-input")

            Button(action: talk) {
                Image(systemName: "mic.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: CGFloat(AureaA11y.minTapTarget), height: CGFloat(AureaA11y.minTapTarget))
                    .foregroundStyle(Theme.ink2)
            }
            .buttonStyle(AureaMicroPressStyle())
            .accessibilityIdentifier("composer-mic")
            .accessibilityLabel("マイクで話す")

            Button(action: send) {
                Image(systemName: composerAction == .stop
                      ? "stop.fill" : "arrow.up")
                    .font(.body.weight(.heavy))
                    .frame(width: CGFloat(AureaA11y.minTapTarget), height: CGFloat(AureaA11y.minTapTarget))
                    .background(composerAction == .stop ? Theme.stop
                                : canSend ? Aurea.gold : Theme.key, in: Circle())
                    .foregroundStyle(composerAction == .stop ? .white
                                     : canSend ? .black : Theme.ink2)
            }
            .disabled(composerAction == .disabled)
            .buttonStyle(AureaMicroPressStyle())
            .accessibilityIdentifier("chat-send")
            .accessibilityLabel(composerAction == .stop ? "停止" : "送信")
        }
        .padding(.horizontal, 8).padding(.vertical, 6)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 0.5))
        .shadow(color: Aurea.violet.opacity(0.16),
                radius: 10, y: 3)
        .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 6)
    }

    // MARK: - Chat stamps (2026-12-26)

    /// One stamp: big official-character image with the
    /// short word over the top (panel cell and sent
    /// bubble share this shape).
    private func stampFigure(index: Int, word: String,
                             side: CGFloat?,
                             wordSize: CGFloat)
        -> some View {
        ZStack(alignment: .top) {
            Image(AureaChatStamps.imageName(index))
                .resizable().scaledToFill()
            LinearGradient(
                colors: [.black.opacity(0.42), .clear],
                startPoint: .top, endPoint: .bottom)
                .frame(height: wordSize * 2.2)
            Text(word)
                .font(.system(size: wordSize,
                              weight: .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.65),
                        radius: 3, y: 1)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
                .padding(.top, 6)
        }
        .frame(width: side, height: side)
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(
            cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(
            cornerRadius: 16, style: .continuous)
            .strokeBorder(Aurea.gold.opacity(0.65),
                          lineWidth: 1.5))
    }

    /// Stamp panel under the composer: history tab +
    /// stamp-set tab on top, store entry (in
    /// preparation, disabled) at the right, 4-column
    /// grid. Labels and words follow the in-app
    /// 16-language setting.
    private var stampPanel: some View {
        let lang = AureaChatStamps.currentLang()
        let shown = stampTabHistory
            ? stampRecent
            : Array(0..<AureaChatStamps.count)
        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button {
                    stampTabHistory = true
                } label: {
                    Image(systemName: "clock")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(
                            stampTabHistory
                                ? Aurea.gold.opacity(0.3)
                                : Color.clear,
                            in: RoundedRectangle(
                                cornerRadius: 12))
                        .foregroundStyle(Theme.ink)
                }
                .accessibilityIdentifier("stamp-tab-history")
                .accessibilityLabel(AureaChatStamps
                    .historyLabel(lang: lang))
                Button {
                    stampTabHistory = false
                } label: {
                    Image(AureaChatStamps.imageName(0))
                        .resizable().scaledToFill()
                        .frame(width: 36, height: 36)
                        .clipShape(RoundedRectangle(
                            cornerRadius: 9))
                        .padding(4)
                        .background(
                            stampTabHistory
                                ? Color.clear
                                : Aurea.gold.opacity(0.3),
                            in: RoundedRectangle(
                                cornerRadius: 12))
                }
                .accessibilityIdentifier("stamp-tab-set")
                .accessibilityLabel(AureaChatStamps
                    .stampsLabel(lang: lang))
                Spacer(minLength: 0)
                // Store entry: in preparation, disabled.
                HStack(spacing: 6) {
                    Image(systemName: "bag")
                    Text(AureaChatStamps
                        .storeLabel(lang: lang))
                    Text(AureaChatStamps
                        .preparingLabel(lang: lang))
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Theme.key, in: Capsule())
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .overlay(Capsule().strokeBorder(
                    Theme.hairline, lineWidth: 1))
                .opacity(0.75)
                .accessibilityIdentifier("stamp-store")
                .accessibilityLabel(
                    AureaChatStamps.storeLabel(lang: lang)
                    + " " + AureaChatStamps
                        .preparingLabel(lang: lang))
            }
            if shown.isEmpty {
                Text(AureaChatStamps
                    .noHistoryLabel(lang: lang))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                    .frame(maxWidth: .infinity,
                           minHeight: 44)
            } else {
                // Build 110: cap the grid and scroll
                // inside the panel; an uncapped 3-row
                // panel pushed the composer/bottom nav
                // off-screen together with other bars.
                ScrollView {
                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(
                            .flexible(), spacing: 8),
                        count: 4),
                    spacing: 8) {
                    ForEach(shown, id: \.self) { index in
                        Button {
                            sendStamp(index)
                        } label: {
                            stampFigure(
                                index: index,
                                word: AureaChatStamps
                                    .word(index, lang: lang),
                                side: nil, wordSize: 15)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier(
                            "stamp-cell-\(index)")
                        .accessibilityLabel(AureaChatStamps
                            .word(index, lang: lang))
                    }
                }
                }
                .frame(maxHeight: 200)
            }
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(
            cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(
            cornerRadius: 18, style: .continuous)
            .strokeBorder(Aurea.gold.opacity(0.35),
                          lineWidth: 1))
        .padding(.horizontal, 12).padding(.bottom, 6)
        .accessibilityIdentifier("stamp-panel")
    }

    /// Send a stamp: the word goes through the existing
    /// send path exactly like typed text (so AUREA
    /// answers and the emergency-stop behaviour is
    /// unchanged); the history entry carries the stamp
    /// index so the bubble renders big. A stamp is
    /// standalone, so any quote is dropped.
    private func sendStamp(_ index: Int) {
        guard AureaChatStamps.isValid(index) else { return }
        let word = AureaChatStamps.word(
            index, lang: AureaChatStamps.currentLang())
        guard !word.isEmpty else { return }
        stampRecent = AureaChatStamps.pushRecent(
            stampRecent, index)
        AureaChatStamps.saveRecent(stampRecent)
        quoteText = nil
        sendGoal(word, stampIndex: index)
    }

    /// Build 83: typing "/" in the composer lists the
    /// seven slash commands with descriptions. Tapping
    /// one fills the composer; sending runs it.
    /// /browser is labelled 準備中 here too.
    @ViewBuilder
    private var slashSuggestions: some View {
        let items = AureaSlashCommands.suggestions(for: draft)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(items, id: \.rawValue) { command in
                    Button {
                        draft = command.composerText
                        slashHint = ""
                        composerFocused = true
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(command.name)
                                        .font(.subheadline
                                            .weight(.bold))
                                        .foregroundStyle(
                                            Theme.ink)
                                    Text(command.title)
                                        .font(.subheadline)
                                        .foregroundStyle(
                                            Theme.ink)
                                    if let label =
                                        command.preparingLabel {
                                        Text(label)
                                            .font(.caption2
                                                .weight(.bold))
                                            .padding(
                                                .horizontal, 6)
                                            .padding(
                                                .vertical, 2)
                                            .background(
                                                Theme.key,
                                                in: Capsule())
                                            .foregroundStyle(
                                                Theme.ink2)
                                    }
                                }
                                Text(command.detail)
                                    .font(.caption)
                                    .foregroundStyle(Theme.ink2)
                                    .multilineTextAlignment(
                                        .leading)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity,
                               minHeight: CGFloat(
                                   AureaA11y.minTapTarget),
                               alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .accessibilityIdentifier(
                        "slash-suggestion-\(command.rawValue)")
                    .accessibilityLabel(
                        "\(command.name) \(command.title)。\(command.detail)")
                    if command != items.last {
                        Divider().overlay(Theme.hairline)
                            .padding(.leading, 12)
                    }
                }
            }
            .background(Theme.surface,
                        in: RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous))
            .overlay(RoundedRectangle(
                        cornerRadius: 16,
                        style: .continuous)
                .strokeBorder(Theme.hairline,
                              lineWidth: 0.5))
            .padding(.horizontal, 12).padding(.top, 8)
        }
    }

    private var slashHintBar: some View {
        Text(slashHint)
            .font(.caption)
            .foregroundStyle(Theme.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.top, 6)
            .accessibilityIdentifier("slash-hint")
    }

    private func handlePickedFile(
        _ result: Result<[URL], Error>) {
        // Build 29: cancelling the picker is silent, exactly
        // like the photo picker; only real failures reply.
        let urls: [URL]
        switch result {
        case .success(let picked):
            if AureaChatReply.pickerOutcome(
                pickedCount: picked.count,
                errorDomain: nil, errorCode: nil) == .silent {
                return
            }
            urls = picked
        case .failure(let error):
            let ns = error as NSError
            if AureaChatReply.pickerOutcome(
                pickedCount: nil, errorDomain: ns.domain,
                errorCode: ns.code) == .silent { return }
            engine.attachmentNotice(
                "ファイルを受け取れませんでした。もう一度選んでください。")
            return
        }
        // Build 52: collect into the preview; history and
        // sending happen only after 送る is tapped.
        pendingExtraCount = max(
            0, urls.count - AureaChatReply.maxAttachmentCount)
        var items: [PendingAttachment] = []
        for url in urls.prefix(AureaChatReply.maxAttachmentCount) {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let name = url.lastPathComponent
            let size = (try? url.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize ?? 0
            let ext = url.pathExtension.lowercased()
            let isImage = ["png", "jpg", "jpeg", "gif", "webp", "heic"]
                .contains(ext)
            var preview: String?
            var image: Image?
            var mediaData: Data?
            let isVideoFile = AureaVideoAttach.isVideoFile(
                name: name)
            if isImage, size <= AureaChatReply.maxAttachmentBytes,
               let data = try? Data(contentsOf: url),
               let ui = UIImage(data: data) {
                image = Image(uiImage: ui)
                mediaData = data
            } else if isVideoFile,
                      size <= AureaChatReply.maxAttachmentBytes {
                mediaData = try? Data(contentsOf: url)
            }
            if isImage, image != nil {
                // handled above
            } else if ["txt", "md", "csv", "json", "log"].contains(ext),
                      size <= AureaChatReply.maxAttachmentBytes,
                      let text = try? String(contentsOf: url,
                                              encoding: .utf8) {
                // Secret-shaped text is masked before it is shown
                // back or persisted in history.
                preview = AureaSecretRedactor.redact(
                    String(text.prefix(2000)))
            }
            items.append(PendingAttachment(
                name: name, isImage: isImage, size: size,
                textPreview: preview, image: image,
                isVideo: isVideoFile, mediaData: mediaData))
        }
        pendingAttachments = items
        showAttachmentPreview = !items.isEmpty
    }

    /// Build 52 pre-send preview sheet. やめる and
    /// swipe-away are silent (no history, no notice).
    private var attachmentPreviewSheet: some View {
        attachmentPreviewSheetBody.aureaSheetChrome()
    }
    private var attachmentPreviewSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(AureaAttachmentPreview.title)
                    .font(.headline).foregroundStyle(Theme.ink)
                ForEach(Array(pendingAttachments.enumerated()),
                        id: \.offset) { _, item in
                    if let image = item.image {
                        image.resizable().scaledToFit()
                            .frame(maxWidth: 240, maxHeight: 240)
                            .clipShape(RoundedRectangle(
                                cornerRadius: 16))
                    }
                    Text(AureaAttachmentPreview.line(
                        name: item.name, isImage: item.isImage,
                        bytes: item.size))
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                    if let preview = item.textPreview,
                       !preview.isEmpty {
                        Text("要点: \(AureaChatReply.attachmentSummary(textPreview: preview))")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if pendingExtraCount > 0 {
                    Text(AureaChatReply.attachmentCountReply())
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                if let first = pendingAttachments.first {
                    // Build 75: video gets its own fixed
                    // question chips plus the pre-send
                    // confirmation notice (preparing).
                    Text(first.isVideo
                         ? AureaVideoAttach.heading
                         : AureaAttachmentAsk.heading)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.ink)
                    ForEach(first.isVideo
                            ? AureaVideoAttach.questions
                            : AureaAttachmentAsk.questions(
                                isImage: first.isImage),
                            id: \.self) {
                        q in
                        Button(q) { attachmentAsk = q }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity,
                                   minHeight: 44,
                                   alignment: .leading)
                            .foregroundStyle(
                                (first.isVideo
                                 ? AureaVideoAttach.sanitized(
                                    attachmentAsk)
                                 : AureaAttachmentAsk.sanitized(
                                    attachmentAsk,
                                    isImage: first.isImage))
                                    == q
                                    ? Aurea.goldDeep
                                    : Theme.ink2)
                            .accessibilityIdentifier(
                                first.isVideo
                                ? "video-ask"
                                : "attachment-ask")
                    }
                    if first.isVideo {
                        Text(AureaVideoAttach.confirmText(
                            name: first.name,
                            ask: attachmentAsk))
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                            .accessibilityIdentifier(
                                "video-confirm")
                    } else if first.isImage {
                        Text(AureaImageAttach.notice)
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                            .accessibilityIdentifier(
                                "image-confirm")
                    }
                }
                let hasVideo = pendingAttachments
                    .contains { $0.isVideo }
                let hasImage = pendingAttachments
                    .contains { $0.isImage }
                let needsLogin = (hasVideo || hasImage)
                    && !AureaKeychain.signedIn
                Button(needsLogin
                       ? AureaVideoAttach.signInLabel
                       : hasVideo
                           ? AureaVideoAttach.sendLabel
                           : hasImage
                               ? AureaImageAttach.sendLabel
                               : AureaAttachmentPreview
                                   .sendLabel) {
                    sendPendingAttachments()
                }
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity, minHeight: 48)
                .disabled(needsLogin)
                .accessibilityIdentifier("attachment-send")
                Button(AureaAttachmentPreview.cancelLabel) {
                    pendingAttachments = []
                    attachmentAsk = ""
                    showAttachmentPreview = false
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
                .accessibilityIdentifier("attachment-cancel")
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("attachment-preview")
    }

    private func sendPendingAttachments() {
        // Build 100: image/video reading is wired. The
        // preview sheet above is the per-send consent;
        // signed-out media never reaches here (disabled).
        if let media = pendingAttachments.first(where: {
            $0.isVideo || $0.isImage
        }), media.mediaData != nil {
            let ask = attachmentAsk
            pendingAttachments = []
            attachmentAsk = ""
            showAttachmentPreview = false
            pendingExtraCount = 0
            prefs.appendHistory(
                fromUser: true,
                text: AureaAttachmentAsk.historyLine(
                    name: media.name,
                    isImage: media.isImage, ask: ask))
            sendMediaRead(media, ask: ask)
            return
        }
        let items = pendingAttachments
        let ask = attachmentAsk
        pendingAttachments = []
        attachmentAsk = ""
        showAttachmentPreview = false
        if pendingExtraCount > 0 {
            engine.attachmentNotice(
                AureaChatReply.attachmentCountReply())
        }
        pendingExtraCount = 0
        for item in items {
            prefs.appendHistory(
                fromUser: true,
                text: AureaAttachmentAsk.historyLine(
                    name: item.name, isImage: item.isImage,
                    ask: ask))
            if !AureaAttachmentPreview.canSend(bytes: item.size) {
                engine.attachmentNotice(
                    AureaChatReply.attachmentTooLargeReply(
                        name: item.name))
                continue
            }
            if let image = item.image { attachedImage = image }
            engine.attachment(name: item.name,
                              isImage: item.isImage,
                              textPreview: item.textPreview,
                              ask: ask)
        }
    }

    /// Downscaled JPEG data URL (original + EXIF stay).
    private func jpegDataURL(
        _ image: UIImage, maxSide: CGFloat,
        maxChars: Int
    ) -> String? {
        let scale = min(1, maxSide
            / max(image.size.width, image.size.height))
        let size = CGSize(
            width: max(1, image.size.width * scale),
            height: max(1, image.size.height * scale))
        let renderer = UIGraphicsImageRenderer(size: size)
        let scaled = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        for quality in [0.7, 0.55, 0.4, 0.3] {
            guard let data = scaled.jpegData(
                compressionQuality: quality) else { continue }
            let url = "data:image/jpeg;base64,"
                + data.base64EncodedString()
            if url.count <= maxChars { return url }
        }
        return nil
    }

    /// Extract still frames on device via AVAsset.
    private func videoFrames(
        data: Data
    ) async -> (frames: [String], seconds: Double) {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "aurea-video-\(UUID().uuidString).mov")
        defer { try? FileManager.default.removeItem(at: tmp) }
        guard (try? data.write(to: tmp)) != nil else {
            return ([], 0)
        }
        let asset = AVURLAsset(url: tmp)
        let duration = (try? await asset.load(.duration))
            .map { CMTimeGetSeconds($0) } ?? 0
        guard duration > 0 else { return ([], 0) }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(
            width: 720, height: 720)
        var frames: [String] = []
        for fraction in AureaVideoAttach.frameFractions(
            durationSeconds: duration) {
            let time = CMTime(
                seconds: duration * fraction,
                preferredTimescale: 600)
            guard let cg = try? await generator.image(
                at: time).image else { continue }
            if let url = jpegDataURL(
                UIImage(cgImage: cg), maxSide: 720,
                maxChars: AureaVideoAttach.maxFrameURLChars),
               AureaVideoAttach.frameURLok(url) {
                frames.append(url)
            }
            if frames.count >= AureaVideoAttach.maxFrames {
                break
            }
        }
        return (frames, duration)
    }

    private func sendMediaRead(
        _ media: PendingAttachment, ask: String
    ) {
        Task { @MainActor in
            let client = AureaServerClient()
            let reply: AureaScreenShareAI.Reply
            if media.isVideo, let data = media.mediaData {
                let extracted = await videoFrames(data: data)
                if extracted.seconds
                    > AureaVideoAttach.maxDurationSeconds {
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaVideoAttach.tooLongNotice)
                    return
                }
                guard !extracted.frames.isEmpty else {
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaVideoAttach.failedNotice)
                    return
                }
                reply = await client.videoRead(
                    frameDataURLs: extracted.frames,
                    question: ask,
                    durationSeconds: extracted.seconds)
                if reply.ok {
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaSecretRedactor.redact(
                            reply.text)
                            + "\n" + reply.billingLabel
                            + "\n"
                            + AureaVideoAttach.honestyNote)
                    return
                }
            } else if let data = media.mediaData,
                      let ui = UIImage(data: data),
                      let url = jpegDataURL(
                        ui, maxSide: 1024,
                        maxChars: AureaImageAttach
                            .maxURLChars) {
                reply = await client.attachRead(
                    imageDataURL: url,
                    question: ask.isEmpty
                        ? "この画像について教えて" : ask)
                if reply.ok {
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaSecretRedactor.redact(
                            reply.text)
                            + "\n" + reply.billingLabel)
                    return
                }
            } else {
                prefs.appendHistory(
                    fromUser: false,
                    text: media.isVideo
                        ? AureaVideoAttach.failedNotice
                        : AureaImageAttach.failedNotice)
                return
            }
            prefs.appendHistory(
                fromUser: false,
                text: reply.errorLabel + "\n"
                    + reply.billingLabel)
        }
    }

    private func send() {
        // Empty draft while running = stop; typed text while
        // running = send (queued, build 37).
        if composerAction == .stop { engine.stopByUser(); return }
        let goal = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return }
        draft = ""
        sendGoal(goal)
    }

    private func sendGoal(_ goal: String,
                          stampIndex: Int? = nil) {
        // Build 83 slash commands. Unknown slash words
        // fall through to normal chat below.
        if let parsed = AureaSlashCommands.parse(goal) {
            slashHint = ""
            switch parsed.command {
            case .swarm, .teamwork, .boost:
                // Sent through the existing chat path as
                // an instruction; history keeps what the
                // user typed.
                guard let instruction =
                    AureaSlashCommands.instruction(
                        for: parsed) else {
                    draft = parsed.command.composerText
                    slashHint = parsed.command.usageHint
                    composerFocused = true
                    return
                }
                let quote = quoteText
                quoteText = nil
                prefs.appendHistory(
                    fromUser: true,
                    text: AureaChatUx.quoteHistoryText(
                        quote: quote, newText: goal))
                conversationTurns = 0
                composerFocused = false
                engine.start(session: session,
                             goal: instruction)
                return
            case .fork:
                guard !engine.running else {
                    draft = parsed.command.composerText
                    slashHint =
                        AureaSlashCommands.runningNotice
                    return
                }
                quoteText = nil
                // Snapshot first, so /rewind returns to
                // exactly the pre-fork conversation.
                let count = prefs.forkHistory()
                prefs.appendHistory(fromUser: true,
                                    text: goal)
                prefs.appendHistory(
                    fromUser: false,
                    text: AureaChatBranch.forkNotice(
                        branchCount: count))
                composerFocused = false
                return
            case .rewind:
                guard !engine.running else {
                    draft = parsed.command.composerText
                    slashHint =
                        AureaSlashCommands.runningNotice
                    return
                }
                quoteText = nil
                let result = prefs.rewindHistory()
                prefs.appendHistory(
                    fromUser: false,
                    text: AureaChatBranch.rewindNotice(
                        result))
                composerFocused = false
                return
            case .browser:
                // Preparing: labelled, nothing executed
                // or sent.
                quoteText = nil
                prefs.appendHistory(fromUser: true,
                                    text: goal)
                prefs.appendHistory(
                    fromUser: false,
                    text: AureaSlashCommands
                        .browserPreparingNotice)
                composerFocused = false
                return
            case .voice:
                // Existing voice input, same as the mic
                // button.
                quoteText = nil
                composerFocused = false
                talk()
                return
            }
        }
        // Quote reply (build 30): the quote is context in the
        // history only. Intent is judged on the new text alone
        // (AureaChatUx.intent), so quoting an old operation
        // never re-runs it; the engine only receives `goal`.
        let quote = quoteText
        quoteText = nil
        prefs.appendHistory(
            fromUser: true,
            text: AureaChatUx.quoteHistoryText(
                quote: quote, newText: goal),
            stampIndex: stampIndex)
        // Autonomous learning (2026-12-26): outcomes and
        // taught procedures are learned on-device; the
        // message itself proceeds unchanged.
        prefs.captureAutoLearn(goal)
        // A manual instruction starts a fresh conversation count.
        conversationTurns = 0
        composerFocused = false
        // スマホAI改善 (2026-12-27, 準備中): a remembered
        // recipe's one phrase replays through the
        // existing engine (approval gate + emergency
        // stop unchanged). Offline / confidential,
        // memo / reminder / plain conversation is
        // answered on this iPhone only.
        if let recipe = AureaImprove7.matchRecipe(
            goal,
            userRecipes:
                AureaImprove7.loadUserRecipes()) {
            engine.start(
                session: session,
                goal: AureaImprove7
                    .executionGoal(recipe))
            return
        }
        if engine.connectivity.state == .offline
            || engine.confidentialMode {
            let items =
                AureaImprove7.loadOfflineItems()
            if let local = AureaImprove7.handleLocal(
                goal, items: items,
                nowMs: Int64(Date()
                    .timeIntervalSince1970 * 1000)) {
                AureaImprove7.saveOfflineItems(
                    local.items)
                prefs.appendHistory(
                    fromUser: false, text: local.reply)
                return
            }
        }
        // Build 73: memory recall is answered on-device
        // only. The question and notes never leave this
        // iPhone and nothing is charged.
        if AureaMemoryRecall.isRecallQuestion(goal) {
            prefs.appendHistory(
                fromUser: false,
                text: AureaMemoryRecall.reply(
                    notes: prefs.memoryNotes))
            return
        }
        // AI電話 (2026-12-25, 準備中): a call instruction
        // becomes a confirm card above the composer.
        // Nothing dials until approval, and approval
        // still only reports preparing until the real
        // line contract and call E2E are done.
        if let pending = pendingAiPhoneCall,
           let filled = AureaAiPhoneCall.fillNumber(
               pending, from: goal) {
            pendingAiPhoneCall = filled
            prefs.appendHistory(
                fromUser: false,
                text: AureaAiPhoneCall
                    .confirmCardText(filled))
            return
        }
        if let call = AureaAiPhoneCall.parse(goal) {
            pendingAiPhoneCall = call
            prefs.appendHistory(
                fromUser: false,
                text: AureaAiPhoneCall
                    .confirmCardText(call))
            return
        }
        // iOS app launch: "テレグラム動かして" opens the
        // app after approval; inside it AUREA can only
        // see the shared screen and guide the next tap.
        if let target = AureaIOSAppLaunch.parse(goal) {
            pendingAppLaunch = target
            prefs.appendHistory(
                fromUser: false,
                text: AureaIOSAppLaunch
                    .confirmCardText(target))
            return
        }
        // In-chat image/video creation (2026-12-26):
        // 「犬の画像を作って」「〇〇の動画を作って」
        // and edits of the previous media
        // (「これを夜にして」) become a confirm card
        // in this chat; nothing is charged until the
        // card's create button is tapped.
        if let media = AureaMediaCreate.detect(
            goal, previous: mediaStore.lastRequest) {
            mediaStore.offer(media)
            prefs.appendHistory(
                fromUser: false,
                text: AureaMediaCreate.label(
                    media.kind == .image ? 0 : 1)
                    + ": " + media.prompt + "\n"
                    + AureaMediaCreate.priceLine(
                        media, probe: mediaStore.probe))
            return
        }
        // Menu chat delegate (2026-12-27): menu items
        // named in chat are done by the AI here, not
        // explained by the server. Approval items
        // wait on the confirm card; preparing items
        // say so honestly; emergency stop is instant.
        if let match = AureaMenuChatDelegate.parse(goal),
           let item = AureaMenuLabels.item(match.itemId) {
            // Link/other four (2026-12-27): report the
            // real state in chat, not just the plan.
            if match.itemId == "complexOps" {
                complexOpsDraft = goal
                complexOpsPlan =
                    AureaComplexOps.makePlan(goal)
            }
            let extra = menuDelegateRealState(match.itemId)
            prefs.appendHistory(
                fromUser: false,
                text: AureaMenuChatDelegate.planText(match)
                    + (extra.isEmpty ? "" : "\n" + extra))
            switch match.mode {
            case .emergency:
                engine.emergencyStop()
                if active { primary() }
            case .approval:
                pendingMenuDelegate = item
            case .open, .preparing:
                openMenuItem(item)
            }
            return
        }
        engine.start(session: session, goal: goal)
    }

    // Menu delegate confirm card: send / pay /
    // contract / delete never run before approval,
    // and emergency stop blocks even after it.
    private func menuDelegateCard(
        _ item: AureaMenuLabels.MenuItem
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AureaMenuLabels.displayLabel(item)
                 + "を実行しますか？")
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity,
                       alignment: .leading)
            HStack(spacing: 10) {
                Button(AureaMenuChatDelegate.approveLabel) {
                    if safety.emergencyStopped {
                        pendingMenuDelegate = nil
                        prefs.appendHistory(
                            fromUser: false,
                            text: AureaMenuChatDelegate
                                .emergencyBlockedText)
                        return
                    }
                    pendingMenuDelegate = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaMenuChatDelegate
                            .approvedText)
                    openMenuItem(item)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Color.black)
                .background(AureaReadable.gold,
                            in: Capsule())
                .accessibilityIdentifier(
                    "menu-delegate-approve")
                Button(AureaMenuChatDelegate.denyLabel) {
                    pendingMenuDelegate = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaMenuChatDelegate
                            .deniedText)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Theme.ink)
                .background(Theme.key, in: Capsule())
                .accessibilityIdentifier(
                    "menu-delegate-deny")
            }
        }
        .padding(14)
        .background(Theme.surface,
                    in: RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .accessibilityIdentifier("menu-delegate-card")
    }

    // iOS app-launch confirm card: approval opens the
    // app via URL scheme; emergency stop blocks it.
    private func appLaunchCard(
        _ target: AureaIOSAppLaunch.Target
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AureaIOSAppLaunch.confirmCardText(target))
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity,
                       alignment: .leading)
            HStack(spacing: 10) {
                Button(AureaIOSAppLaunch.approveLabel) {
                    if safety.emergencyStopped {
                        prefs.appendHistory(
                            fromUser: false,
                            text: AureaIOSAppLaunch
                                .emergencyStoppedText)
                        return
                    }
                    pendingAppLaunch = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaIOSAppLaunch
                            .openedText(target))
                    if let url = target.url {
                        openURL(url)
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Color.black)
                .background(AureaReadable.gold,
                            in: Capsule())
                .accessibilityIdentifier(
                    "app-launch-approve")
                Button(AureaIOSAppLaunch.cancelLabel) {
                    pendingAppLaunch = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaIOSAppLaunch
                            .cancelledText)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Theme.ink)
                .background(Theme.key, in: Capsule())
                .accessibilityIdentifier(
                    "app-launch-cancel")
            }
        }
        .padding(14)
        .background(Theme.surface,
                    in: RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .accessibilityIdentifier("app-launch-card")
    }

    // AI電話 confirm card (準備中): recipient / number /
    // purpose, approval required, emergency stop blocks.
    private func aiPhoneCallCard(
        _ call: AureaAiPhoneCall.Draft
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AureaAiPhoneCall.confirmCardText(call))
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity,
                       alignment: .leading)
            HStack(spacing: 10) {
                Button(AureaAiPhoneCall.approveLabel) {
                    if safety.emergencyStopped {
                        prefs.appendHistory(
                            fromUser: false,
                            text: AureaAiPhoneCall
                                .emergencyStoppedText)
                        return
                    }
                    pendingAiPhoneCall = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaAiPhoneCall
                            .approvedReport(call))
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Color.black)
                .background(AureaReadable.gold,
                            in: Capsule())
                .disabled(!call.isComplete)
                .opacity(call.isComplete ? 1 : 0.45)
                .accessibilityIdentifier(
                    "ai-phone-call-approve")
                Button(AureaAiPhoneCall.cancelLabel) {
                    pendingAiPhoneCall = nil
                    prefs.appendHistory(
                        fromUser: false,
                        text: AureaAiPhoneCall
                            .cancelledText)
                }
                .font(.headline)
                .frame(minWidth: 88, minHeight: 48)
                .foregroundStyle(Theme.ink)
                .accessibilityIdentifier(
                    "ai-phone-call-cancel")
            }
        }
        .padding(14)
        .aureaReadableCard()
        .padding(.horizontal, 12)
        .accessibilityIdentifier("ai-phone-call-card")
    }

    // MARK: - Bottom nav (build 91: sample 4 tabs)

    private var bottomNav: some View {
        AureaReadableTabBar(selected: "チャット",
                            onChat: { composerFocused = true },
                            onPlace: { showPlace = true },
                            onProfile: { showProfile = true },
                            onOther: { showMenu = true })
    }

    /// Build 101: close the unified hub, then open
    /// the card's existing surface.
    private func hubSwitch(_ open: @escaping () -> Void) {
        showUnifiedHub = false
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.35) { open() }
    }

    /// Close the current sheet, then open the next one.
    private func switchSheet(_ open: @escaping () -> Void) {
        showProfile = false
        showPlace = false
        showMenu = false
        showLocationShare = false
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.35) { open() }
    }

    private var profileSheet: some View {

        profileSheetBody.aureaSheetChrome()

    }

    private var profileSheetBody: some View {
        AureaProfileReadableView(
            openSettings: { switchSheet(openSettings) },
            openCredits: { switchSheet { showCredits = true } },
            openConnect: {
                switchSheet { showConnectGuide = true }
            },
            openAccount: { switchSheet { showGift = true } },
            openSkills: {
                switchSheet { showAgentNext = true }
            },
            openPcLink: {
                switchSheet { showPhonePcLink = true }
            },
            openSharedSpace: {
                switchSheet { showSharedSpace = true }
            },
            openPhoneDesk: {
                switchSheet { showPhoneDesk = true }
            },
            openFriends: {
                switchSheet { showFriends = true }
            },
            openOpenRooms: {
                switchSheet { showOpenRooms = true }
            },
            openUserIdSearch: {
                switchSheet { showUserIdSearch = true }
            },
            openCloudWindows: {
                switchSheet { showCloudWindows = true }
            },
            openAgentInbox: {
                switchSheet { showAgentInbox = true }
            },
            openAgentNotifications: {
                switchSheet { showAgentNotifications = true }
            },
            openTalkCashback: {
                switchSheet { showTalkCashback = true }
            },
            openBulkAccountWizard: {
                switchSheet { showBulkAccountWizard = true }
            },
            openCommandTower: {
                switchSheet { showCommandTower = true }
            },
            openPhoneCleanup: {
                switchSheet { showPhoneCleanup = true }
            },
            onChat: { showProfile = false },
            onPlace: { switchSheet { showPlace = true } },
            onOther: { switchSheet { showMenu = true } })
    }

    private var placeSheet: some View {

        placeSheetBody.aureaSheetChrome()

    }

    private var placeSheetBody: some View {
        AureaPlaceReadableView(
            openPcLink: {
                switchSheet { showPhonePcLink = true }
            },
            openSharedSpace: {
                switchSheet { showSharedSpace = true }
            },
            openLocationShare: {
                switchSheet {
                    showLocationShare = true
                }
            },
            onChat: { showPlace = false },
            onProfile: { switchSheet { showProfile = true } },
            onOther: { switchSheet { showMenu = true } })
    }

    // MARK: - Sheets

    // Menu row: icon + name + preparing pill +
    // chevron, like a settings list. Labels are
    // 16-language (AureaMenuLabels).
    private func menuItemRow(
        _ item: AureaMenuLabels.MenuItem
    ) -> some View {
        Button { openMenuItem(item) } label: {
            HStack(spacing: 14) {
                Image(systemName: item.id == "screenShare"
                      && active
                      ? "stop.circle" : item.icon)
                    .font(.body)
                    .frame(width: 26)
                    .foregroundStyle(Theme.ink)
                Text(menuItemTitle(item))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                if item.preparing {
                    Text(AureaMenuLabels
                        .label("preparing"))
                        .font(.caption2.weight(.bold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true,
                                   vertical: false)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Aurea.warn.opacity(0.18),
                            in: Capsule())
                        .foregroundStyle(Aurea.warn)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.ink2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("menu-item-\(item.id)")
    }

    private func menuItemTitle(
        _ item: AureaMenuLabels.MenuItem
    ) -> String {
        if item.id == "screenShare" && active {
            return AureaMenuLabels.label("stopShare")
        }
        var title = AureaMenuLabels.displayLabel(item)
        if item.id == "approvals",
           engine.pendingApproval != nil {
            title += " (1)"
        }
        if item.id == "notices" {
            let unread = AureaNoticeInbox
                .unreadCount(prefs.notices)
            if unread > 0 { title += " (\(unread))" }
        }
        return title
    }

    /// Preparing items without a dedicated sheet:
    /// name + 準備中 detail, entrance stays.
    private func preparingDetailText(
        _ item: AureaMenuLabels.MenuItem
    ) -> String {
        let hubIds = [
            "earnRoutes": "earn_routes",
            "freeBenefits": "free_benefits",
            "copyRevenue": "agent_copy_revenue",
            "gpuSharing": "gpu_sharing",
            "communityTech": "community_tech",
            "gallery": "community_growth",
            "reviewsRevenue": "agent_reviews_revenue",
        ]
        var lines = [AureaPreparingHub.note]
        if let hubId = hubIds[item.id],
           let hub = AureaPreparingHub.item(hubId) {
            lines.append(AureaPreparingHub
                .statusLine(hub, receiverConnected: nil))
        }
        return lines.joined(separator: "\n")
    }

    private func closeMenuThen(
        _ open: @escaping () -> Void
    ) {
        showMenu = false
        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.35) { open() }
    }

    private func openMenuItem(
        _ item: AureaMenuLabels.MenuItem
    ) {
        menuCounts = AureaMenuLabels.recordUse(item.id)
        switch item.id {
        // Build 110: earn routes have a real list
        // sheet now (statuses stay as in Core).
        case "earnRoutes":
            closeMenuThen { showEarnRoutes = true }
        case "freeBenefits":
            closeMenuThen { showFreeBenefits = true }
        case "copyRevenue":
            closeMenuThen { showCopyRevenue = true }
        case "communityTech":
            closeMenuThen { showCommunityTech = true }
        case "gallery":
            closeMenuThen { showGallery = true }
        case "reviewsRevenue":
            closeMenuThen { showReviewsRevenue = true }
        // Preparing detail (no dedicated sheet yet).
        case "gpuSharing":
            preparingMenuItem = item
        case "usefulTools":
            closeMenuThen { showUsefulTools = true }
        case "improve7":
            closeMenuThen { showImprove7 = true }
        case "talkCashback":
            closeMenuThen { showTalkCashback = true }
        case "affiliateAuto":
            closeMenuThen { showAutoAffiliate = true }
        case "sellDesk":
            closeMenuThen { showSellDesk = true }
        case "credits":
            closeMenuThen { showCredits = true }
        case "inviteCode":
            closeMenuThen { showGift = true }
        case "commandTower":
            closeMenuThen { showCommandTower = true }
        case "agentInbox":
            closeMenuThen { showAgentInbox = true }
        case "agentNotifications":
            closeMenuThen {
                showAgentNotifications = true
            }
        case "cloudWindows":
            closeMenuThen { showCloudWindows = true }
        case "agentFleet":
            closeMenuThen { showAgentFleet = true }
        case "bulkAccount":
            closeMenuThen {
                showBulkAccountWizard = true
            }
        case "connector":
            closeMenuThen { showConnectGuide = true }
        case "services":
            closeMenuThen { allInOneSection = .services }
        case "schedule":
            closeMenuThen { showAgentNext = true }
        case "features":
            closeMenuThen { showUnifiedHub = true }
        case "phoneDesk":
            closeMenuThen { showPhoneDesk = true }
        case "browserAi":
            closeMenuThen { showBrowserGuide = true }
        case "quickTalk":
            closeMenuThen { showQuickTalkGuide = true }
        case "workLog":
            closeMenuThen { showWorkLog = true }
        case "phonePc":
            closeMenuThen { showPhonePcLink = true }
        case "complexOps":
            closeMenuThen { showComplexOps = true }
        case "friends":
            closeMenuThen { showFriends = true }
        case "openRooms":
            closeMenuThen { showOpenRooms = true }
        case "userIdSearch":
            closeMenuThen { showUserIdSearch = true }
        case "shared":
            closeMenuThen { showSharedSpace = true }
        case "lineMessage":
            closeMenuThen { showLineMessage = true }
        case "locationShare":
            closeMenuThen { showLocationShare = true }
        case "today":
            closeMenuThen { allInOneSection = .today }
        case "notices":
            closeMenuThen { showNotices = true }
        case "phoneCleanup":
            closeMenuThen { showPhoneCleanup = true }
        case "autoLearn":
            closeMenuThen { showAutoLearn = true }
        case "memory":
            closeMenuThen { showMemory = true }
        case "summary":
            closeMenuThen { showSummary = true }
        case "voiceMemo":
            closeMenuThen { showVoiceMemo = true }
        case "help":
            closeMenuThen { allInOneSection = .help }
        case "profile":
            closeMenuThen { showProfile = true }
        case "place":
            closeMenuThen { showPlace = true }
        case "setup":
            showMenu = false; openSetup()
        case "detailsHistory":
            showMenu = false; openDetails()
        case "appStore":
            closeMenuThen {
                showOfficialAppStore = true
            }
        case "approvalSafety":
            showMenu = false; openSettings()
        case "approvals":
            closeMenuThen {
                allInOneSection = .approvals
            }
        case "screenShare":
            closeMenuThen { primary() }
        case "emergencyStop":
            showMenu = false
            engine.emergencyStop()
            if active { primary() }
        default:
            preparingMenuItem = item
        }
    }

    private var menuSheet: some View {

        menuSheetBody.aureaSheetChrome()

    }

    private var menuSheetBody: some View {
        let searching = !menuQuery
            .trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
        let visible = AureaMenuLabels.filtered(
            query: menuQuery) {
            AureaMenuLabels.displayLabel($0)
        }
        return NavigationStack {
            List {
                Section {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.ink2)
                        TextField(
                            AureaMenuLabels
                                .label("menuSearch"),
                            text: $menuQuery)
                            .textInputAutocapitalization(
                                .never)
                            .autocorrectionDisabled()
                            .accessibilityIdentifier(
                                "menu-search")
                        if searching {
                            Button {
                                menuQuery = ""
                            } label: {
                                Image(systemName:
                                    "xmark.circle.fill")
                                    .foregroundStyle(
                                        Theme.ink2)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear")
                        }
                    }
                }
                if !searching {
                    // Plan card first (無料プラン /
                    // 追加のクレジット / 招待), then
                    // the agent-mail card.
                    Section {
                        AureaPlanCardView(
                            openCredits: {
                                switchSheet {
                                    showCredits = true
                                }
                            },
                            openInvite: {
                                switchSheet {
                                    showGift = true
                                }
                            })
                        .listRowInsets(EdgeInsets(
                            top: 8, leading: 12,
                            bottom: 8, trailing: 12))
                        .listRowBackground(Color.clear)
                    }
                    Section {
                        AureaAgentMailCard {
                            switchSheet { showGift = true }
                        }
                        .listRowInsets(EdgeInsets(
                            top: 8, leading: 12,
                            bottom: 8, trailing: 12))
                        .listRowBackground(Color.clear)
                    }
                    Section(
                        AureaMenuLabels
                            .label("catFrequent")) {
                        ForEach(
                            AureaMenuLabels.frequentIds(
                                counts: menuCounts),
                            id: \.self) { id in
                            if let item = AureaMenuLabels
                                .item(id) {
                                menuItemRow(item)
                            }
                        }
                    }
                }
                ForEach(AureaMenuLabels.categories,
                        id: \.self) { category in
                    let rows = visible.filter {
                        $0.category == category
                    }
                    if !rows.isEmpty {
                        Section(
                            AureaMenuLabels.label(
                                AureaMenuLabels
                                    .categoryLabelKey(
                                        category))) {
                            ForEach(rows) { item in
                                menuItemRow(item)
                            }
                        }
                    }
                }
                if searching && visible.isEmpty {
                    Section {
                        Text(AureaMenuLabels
                            .label("noResults"))
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if !searching {
                    // Verified official SNS accounts
                    // only; tapping opens the
                    // external app / browser.
                    AureaOfficialSocialSection()
                }
            }
            .environment(\.defaultMinListRowHeight, 52)
            .safeAreaInset(edge: .bottom) {
                Text("AUREA Dive build \(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?")（準備中）")
                    .font(.caption).foregroundStyle(Theme.ink2)
                    .padding(.vertical, 8)
                    .accessibilityIdentifier("build-number")
            }
            .navigationTitle(AureaMenuLabels.label("other"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(
                preparingMenuItem.map {
                    AureaMenuLabels.displayLabel($0)
                        + "（"
                        + AureaMenuLabels
                            .label("preparing") + "）"
                } ?? "",
                isPresented: Binding(
                    get: { preparingMenuItem != nil },
                    set: {
                        if !$0 { preparingMenuItem = nil }
                    })) {
                Button("OK") { preparingMenuItem = nil }
            } message: {
                Text(preparingMenuItem.map {
                    preparingDetailText($0)
                } ?? "")
            }
            .onAppear {
                menuCounts = AureaMenuLabels
                    .loadFrequentCounts()
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var giftSheet: some View {

        giftSheetBody.aureaSheetChrome()

    }

    private var giftSheetBody: some View {
        // 2026-12-23: sign-in + own affiliate code / agent
        // email (準備中). Real values only after sign-in;
        // see AureaAccountView / AureaAccountClient.
        AureaAccountView { showGift = false }
    }

    /// Build 102 AIサービス設定: connectors, vault
    /// and LINE remote are configured inside the
    /// smartphone AI only (no web setting route);
    /// see AureaServiceSettingsView.
    private var connectGuideSheet: some View {
        connectGuideSheetBody.aureaSheetChrome()
    }
    private var connectGuideSheetBody: some View {
        AureaServiceSettingsView {
            showConnectGuide = false
        }
    }

    // MARK: - Build 30 preparing sheets (no external send)

    /// Voice memo (build 76): real recording and
    /// on-device transcription. The audio file is
    /// deleted right after transcription; only the
    /// text stays here until the user puts it into
    /// the composer or sends it. Nothing is sent out
    /// for transcription.
    private var voiceMemoSheet: some View {
        voiceMemoSheetBody.aureaSheetChrome()
    }
    private var voiceMemoSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .foregroundStyle(Aurea.gold)
                    Text("音声メモ").font(.headline)
                        .foregroundStyle(Theme.ink)
                }
                Text(AureaVoiceMemoReal.storageNotice)
                    .font(.subheadline).foregroundStyle(Theme.ink2)
                Text(AureaVoiceMemoReal.storedNotice)
                    .font(.footnote).foregroundStyle(Theme.ink2)
                Button(voiceMemoRecorder.recording
                       ? "止めて文字にする"
                       : AureaVoiceMemoReal.menuLabel) {
                    toggleVoiceMemo()
                }
                .buttonStyle(InstrumentKey(fill: Theme.hero))
                .font(.subheadline.bold())
                .accessibilityIdentifier("voice-memo-toggle")
                if voiceMemoRecorder.recording {
                    TimelineView(.periodic(from: .now, by: 1)) {
                        _ in
                        Text("録音中 \(AureaChatUx.voiceMemoDurationLabel(seconds: voiceMemoRecorder.elapsedSeconds))（端末内のみ）")
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.ink)
                    }
                    .accessibilityIdentifier("voice-memo-elapsed")
                    if !voiceMemoRecorder.liveTranscript.isEmpty {
                        Text(voiceMemoRecorder.liveTranscript)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink2)
                    }
                }
                if !voiceMemoRecorder.notice.isEmpty {
                    Text(voiceMemoRecorder.notice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                if !voiceMemoNotice.isEmpty {
                    Text(voiceMemoNotice)
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
                if !voiceMemoTranscripts.isEmpty {
                    Text("文字起こし: \(voiceMemoTranscripts.count)件（このiPhoneの中だけ）")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                    ForEach(Array(voiceMemoTranscripts.enumerated()),
                            id: \.offset) { index, item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(systemName: "waveform")
                                    .foregroundStyle(Aurea.gold)
                                Text(AureaVoiceMemoReal.displayLine(
                                    transcript: item.text,
                                    seconds: item.seconds))
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.ink)
                                Spacer(minLength: 0)
                                Button("消す") {
                                    voiceMemoTranscripts
                                        .remove(at: index)
                                    persistVoiceMemos()
                                }
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                            }
                            HStack(spacing: 12) {
                                Button("入力欄に入れる") {
                                    draft = item.text
                                    showVoiceMemo = false
                                    composerFocused = true
                                }
                                .font(.footnote.bold())
                                .frame(minHeight: 44)
                                Button("送信する") {
                                    showVoiceMemo = false
                                    sendGoal(item.text)
                                }
                                .font(.footnote.bold())
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }
                Button("閉じる") { showVoiceMemo = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.height(480)])
        .presentationDragIndicator(.visible)
        .onAppear { loadVoiceMemos() }
    }

    private func saveVoiceMemo(
        transcript: String?, seconds: Double
    ) {
        voiceMemoStartedAt = nil
        guard AureaChatUx.shouldSaveVoiceMemo(
            seconds: seconds) else {
            voiceMemoNotice =
                AureaChatUx.voiceMemoTooShortMessage
            return
        }
        guard let text = transcript else {
            voiceMemoNotice = AureaVoiceMemoReal
                .emptyTranscriptNotice
            return
        }
        voiceMemoTranscripts.append(
            (text: AureaSecretRedactor.redact(text),
             seconds: seconds))
        if voiceMemoTranscripts.count
            > AureaChatUx.voiceMemoMaxCount {
            voiceMemoTranscripts.removeFirst(
                voiceMemoTranscripts.count
                    - AureaChatUx.voiceMemoMaxCount)
        }
        persistVoiceMemos()
        voiceMemoNotice =
            "文字起こししました。音声は消しました。"
            + "入力欄に入れるか、そのまま送信できます。"
    }

    private func persistVoiceMemos() {
        UserDefaults.standard.set(
            AureaVoiceMemoReal.encodeStored(
                voiceMemoTranscripts.map {
                    .init(text: $0.text, seconds: $0.seconds)
                }),
            forKey: AureaVoiceMemoReal.storageKey)
    }

    private func loadVoiceMemos() {
        guard voiceMemoTranscripts.isEmpty else { return }
        voiceMemoTranscripts = AureaVoiceMemoReal
            .decodeStored(UserDefaults.standard.string(
                forKey: AureaVoiceMemoReal.storageKey))
            .map { (text: $0.text, seconds: $0.seconds) }
    }

    private func toggleVoiceMemo() {
        if voiceMemoRecorder.recording {
            let result = voiceMemoRecorder.stop()
            saveVoiceMemo(transcript: result.transcript,
                          seconds: result.seconds)
        } else {
            voiceMemoNotice = ""
            voiceMemoRecorder.onAutoFinish = { text, secs in
                saveVoiceMemo(transcript: text, seconds: secs)
            }
            Task { @MainActor in
                if await voiceMemoRecorder.start() {
                    voiceMemoStartedAt = Date()
                    voiceMemoNotice =
                        "録音中です（端末内のみ）。"
                        + "もう一度押すと止まって文字になります。"
                }
            }
        }
    }

    /// Shared space (build 97): wired to the live
    /// agent-network backend. Invite code -> the other
    /// person approves -> connected; proposals are sent
    /// only with this user's consent and decided by the
    /// recipient. Screen share is a separate entrance
    /// (menu / composer), never inside this sheet.
    private var sharedSpaceSheet: some View {
        sharedSpaceSheetBody.aureaSheetChrome()
    }
    private var sharedSpaceSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "person.2")
                        .foregroundStyle(Aurea.gold)
                    Text("共同共有").font(.headline)
                        .foregroundStyle(Theme.ink)
                    Text("利用可能")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Theme.signal.opacity(0.18),
                                    in: Capsule())
                        .foregroundStyle(Theme.signal)
                }
                Text(AureaAgentNetwork.liveNotice)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink2)
                if !AureaKeychain.signedIn {
                    Text(AureaAgentNetwork.signInNotice)
                        .font(.subheadline.bold())
                        .foregroundStyle(Aurea.warn)
                }
                if sharedMine?.paused == true
                    || safety.emergencyStopped {
                    Label("緊急停止中は送れません",
                          systemImage: "octagon.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.stop)
                }
                // Invite: create a code, or redeem one.
                Picker("共有範囲", selection: $sharedScope) {
                    ForEach(AureaSharedScope.allCases,
                            id: \.self) { scope in
                        Text(scope.label).tag(scope)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("shared-scope")
                Text(AureaSharedSpaceFinish
                    .scopeExplanation(sharedScope))
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Text(AureaSharedSpaceFinish
                    .secretExclusionNotice)
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                Button(sharedBusy
                       ? "発行しています…"
                       : "招待コードを作る") {
                    sharedInviteCreate()
                }
                .buttonStyle(InstrumentKey(fill: Theme.hero))
                .font(.subheadline.bold())
                .disabled(sharedBusy
                    || !AureaKeychain.signedIn
                    || safety.emergencyStopped)
                .accessibilityIdentifier("shared-invite")
                if !sharedInviteCode.isEmpty {
                    Text("招待コード: \(sharedInviteCode)")
                        .font(.headline.monospaced())
                        .foregroundStyle(Theme.ink)
                        .textSelection(.enabled)
                    Text("相手に渡して、相手が承認すると接続されます。コードは1回限りです。")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                HStack(spacing: 8) {
                    TextField("相手の招待コード",
                              text: $sharedRedeemCode)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier(
                            "shared-redeem-code")
                    Button("承認して接続") {
                        sharedInviteRedeem()
                    }
                    .font(.subheadline.bold())
                    .frame(minHeight: 44)
                    .disabled(sharedBusy
                        || AureaAgentNetwork
                            .inviteRedeemBody(
                                code: sharedRedeemCode)
                            == nil)
                    .accessibilityIdentifier(
                        "shared-redeem")
                }
                // Connections and proposal send.
                if let mine = sharedMine {
                    if mine.connections.isEmpty {
                        Text("まだ接続はありません。")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                    ForEach(mine.connections) { conn in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                Text("\(conn.otherLabel)さんのAUREAと接続中")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.ink)
                                Text("共有範囲: \(AureaAgentNetwork.scopeLabel(conn.myScope))")
                                    .font(.footnote)
                                    .foregroundStyle(Theme.ink2)
                            }
                            Spacer(minLength: 0)
                            Button("解除") {
                                sharedRevoke(conn.id)
                            }
                            .font(.footnote)
                            .frame(minHeight: 44)
                            .foregroundStyle(Theme.stop)
                        }
                    }
                    ForEach(mine.received) { proposal in
                        VStack(alignment: .leading,
                               spacing: 6) {
                            Text("相手からの提案: \(proposal.purpose)")
                                .font(.subheadline.bold())
                                .foregroundStyle(Theme.ink)
                            Text(proposal.shown)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink2)
                            HStack(spacing: 12) {
                                Button("承認") {
                                    sharedDecide(
                                        proposal.id,
                                        approve: true)
                                }
                                .font(.subheadline.bold())
                                .frame(minHeight: 44)
                                Button("却下") {
                                    sharedDecide(
                                        proposal.id,
                                        approve: false)
                                }
                                .font(.subheadline)
                                .frame(minHeight: 44)
                                .foregroundStyle(Theme.stop)
                            }
                        }
                    }
                    ForEach(mine.sentPending) { proposal in
                        HStack(spacing: 8) {
                            Text("送った提案: \(proposal.purpose)（相手の承認待ち）")
                                .font(.footnote)
                                .foregroundStyle(Theme.ink2)
                            Spacer(minLength: 0)
                            Button("取り消す") {
                                sharedCancel(proposal.id)
                            }
                            .font(.footnote)
                            .frame(minHeight: 44)
                            .foregroundStyle(Theme.stop)
                        }
                    }
                }
                TextField("提案（例: 来週の空き時間を合わせたい）",
                          text: $sharedDraft, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                if AureaSharedSpace
                    .containsSecret(sharedDraft) {
                    Label("パスワードや支払い情報は共有できません",
                          systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.stop)
                }
                Toggle(AureaSharedSpaceFinish.consentLabel,
                       isOn: $sharedApproved)
                    .font(.subheadline)
                Button(sharedBusy
                       ? "送っています…"
                       : "同意して提案を送る") {
                    sharedSendProposal()
                }
                .buttonStyle(InstrumentKey(fill: Theme.hero))
                .font(.subheadline.bold())
                .disabled(sharedBusy
                    || !AureaAgentNetwork.canSend(
                        signedIn: AureaKeychain.signedIn,
                        connectionId: sharedMine?
                            .connections.first?.id,
                        text: sharedDraft,
                        consented: sharedApproved,
                        emergencyStopped:
                            safety.emergencyStopped))
                .accessibilityIdentifier("shared-propose")
                if sharedMine?.connections.isEmpty != false {
                    Text("提案は接続相手がいる時に送れます。")
                        .font(.footnote)
                        .foregroundStyle(Theme.ink2)
                }
                if !sharedNotice.isEmpty {
                    Text(sharedNotice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Button("閉じる") {
                    showSharedSpace = false
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { sharedRefresh() }
    }

    private func sharedRefresh() {
        guard AureaKeychain.signedIn else { return }
        Task { @MainActor in
            let reply = await AureaServerClient()
                .agentNetwork(["action": "mine"])
            if let mine = AureaAgentNetwork
                .parseMine(reply) {
                sharedMine = mine
            } else if let error = reply["error"]
                as? String {
                sharedNotice = AureaAgentNetwork
                    .errorText(error)
            }
        }
    }

    private func sharedInviteCreate() {
        sharedBusy = true
        Task { @MainActor in
            defer { sharedBusy = false }
            let reply = await AureaServerClient()
                .agentNetwork(AureaAgentNetwork
                    .inviteCreateBody(scope: sharedScope))
            if let code = reply["code"] as? String,
               !code.isEmpty {
                sharedInviteCode = code
                sharedNotice =
                    "招待コードを作りました。相手に渡してください。"
            } else {
                sharedNotice = AureaAgentNetwork
                    .errorText(reply["error"]
                        as? String ?? "")
            }
        }
    }

    private func sharedInviteRedeem() {
        guard let body = AureaAgentNetwork
            .inviteRedeemBody(code: sharedRedeemCode)
        else { return }
        sharedBusy = true
        Task { @MainActor in
            defer { sharedBusy = false }
            let reply = await AureaServerClient()
                .agentNetwork(body)
            if reply["ok"] as? Bool == true {
                sharedRedeemCode = ""
                sharedNotice = "接続しました。"
                sharedRefresh()
            } else {
                sharedNotice = AureaAgentNetwork
                    .errorText(reply["error"]
                        as? String ?? "")
            }
        }
    }

    private func sharedSendProposal() {
        guard let connectionId = sharedMine?
            .connections.first?.id else { return }
        sharedBusy = true
        Task { @MainActor in
            defer { sharedBusy = false }
            let reply = await AureaServerClient()
                .agentNetwork(AureaAgentNetwork
                    .proposalBody(
                        connectionId: connectionId,
                        text: sharedDraft))
            if reply["ok"] as? Bool == true {
                sharedDraft = ""
                sharedApproved = false
                sharedNotice =
                    "提案を送りました。相手の承認待ちです。"
                sharedRefresh()
            } else {
                sharedNotice = AureaAgentNetwork
                    .errorText(reply["error"]
                        as? String ?? "")
            }
        }
    }

    private func sharedDecide(
        _ proposalId: String, approve: Bool
    ) {
        Task { @MainActor in
            let reply = await AureaServerClient()
                .agentNetwork([
                    "action": "proposal_decide",
                    "proposal_id": proposalId,
                    "approve": approve])
            sharedNotice = reply["ok"] as? Bool == true
                ? (approve ? "承認しました。"
                   : "却下しました。")
                : AureaAgentNetwork.errorText(
                    reply["error"] as? String ?? "")
            sharedRefresh()
        }
    }

    private func sharedCancel(_ proposalId: String) {
        Task { @MainActor in
            let reply = await AureaServerClient()
                .agentNetwork([
                    "action": "proposal_cancel",
                    "proposal_id": proposalId])
            sharedNotice = reply["ok"] as? Bool == true
                ? "提案を取り消しました。"
                : AureaAgentNetwork.errorText(
                    reply["error"] as? String ?? "")
            sharedRefresh()
        }
    }

    private func sharedRevoke(_ connectionId: String) {
        Task { @MainActor in
            let reply = await AureaServerClient()
                .agentNetwork([
                    "action": "revoke",
                    "connection_id": connectionId])
            sharedNotice = reply["ok"] as? Bool == true
                ? "接続を解除しました。"
                : AureaAgentNetwork.errorText(
                    reply["error"] as? String ?? "")
            sharedRefresh()
        }
    }

    /// Real-state lines for the link/other four menu
    /// items, appended to the chat plan text. Real
    /// counts only; signed-out / unpaired states are
    /// said as-is, never as a real zero.
    private func menuDelegateRealState(
        _ itemId: String
    ) -> String {
        switch itemId {
        case "phonePc":
            return AureaPhonePcFinish.connectionLabel(
                    paired: pcPaired)
                + "／" + AureaPhonePcFinish.stopLabel(
                    emergencyStopped:
                        safety.emergencyStopped)
                + "\nPCへ送る指示は、開いた画面の欄から"
                + "送れます。危険な手順はここで承認した"
                + "時だけPCが実行します。"
        case "complexOps":
            guard let plan = complexOpsPlan else {
                return ""
            }
            return AureaComplexOps.progressLines(
                plan,
                preparing: AureaMenuLabels
                    .item("complexOps")?.preparing
                    ?? true).joined(separator: "\n")
                + "\n開いた画面で計画を確認してから"
                + "実行できます。送信・購入・削除・"
                + "契約・支払いは承認カードが必要です。"
        case "notices":
            let unread = AureaNoticeInbox
                .unreadCount(prefs.notices)
            return "このiPhone内のお知らせ: "
                + "\(prefs.notices.count)件"
                + "（未読\(unread)件・実数）。"
                + "あなた宛の実通知は開いた画面で"
                + "読み込みます（ログイン時）。"
        case "appStore":
            let versionName = Bundle.main
                .infoDictionary?[
                    "CFBundleShortVersionString"]
                as? String
            let build = (Bundle.main.infoDictionary?[
                "CFBundleVersion"] as? String)
                .flatMap(Int.init)
            return AureaOfficialAppStore
                .chatSummaryLines(
                    versionName: versionName,
                    build: build)
                .joined(separator: "\n")
        default:
            return ""
        }
    }

    // MARK: - Complex ops plan sheet (2026-12-27)

    private var complexOpsSheet: some View {

        complexOpsSheetBody.aureaSheetChrome()

    }

    private var complexOpsSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "list.number")
                        .foregroundStyle(Aurea.gold)
                    Text("複雑な指示を計画して実行")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                    if AureaMenuLabels
                        .item("complexOps")?.preparing
                        == true {
                        Text("準備中")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(
                                Aurea.gold.opacity(0.25),
                                in: Capsule())
                            .foregroundStyle(Theme.ink)
                    }
                }
                Text("長い指示を手順に分けて、画面確認"
                     + "→操作→結果確認の順で進めます。"
                     + "送信・購入・削除・契約・支払いは"
                     + "承認カードで許可されるまで"
                     + "実行しません。")
                    .font(.footnote)
                    .foregroundStyle(Theme.ink2)
                TextField(
                    "指示（例: 設定を開いて、通知を"
                        + "確認して、それから結果を"
                        + "まとめて）",
                    text: $complexOpsDraft,
                    axis: .vertical)
                    .lineLimit(3...6)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier(
                        "complex-ops-draft")
                Button("計画を作る") {
                    complexOpsPlan = AureaComplexOps
                        .makePlan(complexOpsDraft)
                    complexOpsNotice = ""
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .disabled(complexOpsDraft
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines)
                    .isEmpty)
                .accessibilityIdentifier(
                    "complex-ops-plan")
                if let plan = complexOpsPlan {
                    ForEach(
                        AureaComplexOps.progressLines(
                            plan,
                            preparing: AureaMenuLabels
                                .item("complexOps")?
                                .preparing ?? true),
                        id: \.self) { line in
                        Text(line)
                            .font(.subheadline)
                            .foregroundStyle(Theme.ink)
                    }
                    if safety.emergencyStopped {
                        Label(
                            "緊急停止中は実行できません",
                            systemImage: "octagon.fill")
                            .font(.subheadline
                                .weight(.bold))
                            .foregroundStyle(Theme.stop)
                    }
                    Button("この計画を実行する") {
                        if AureaComplexOps
                            .approvalSteps(plan).isEmpty {
                            submitComplexOps(plan,
                                             approved: false)
                        } else {
                            confirmComplexOpsRun = true
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity,
                           minHeight: 48)
                    .disabled(!AureaComplexOps.canRun(
                        plan,
                        emergencyStopped:
                            safety.emergencyStopped,
                        approvalGranted: true))
                    .accessibilityIdentifier(
                        "complex-ops-run")
                }
                if !complexOpsNotice.isEmpty {
                    Text(complexOpsNotice)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink2)
                }
                Button("閉じる") {
                    showComplexOps = false
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("complex-ops-sheet")
        .confirmationDialog(
            "承認が必要です",
            isPresented: $confirmComplexOpsRun,
            titleVisibility: .visible) {
            Button("許可する") {
                if let plan = complexOpsPlan {
                    submitComplexOps(plan,
                                     approved: true)
                }
            }
            Button("許可しない", role: .cancel) {
                complexOpsNotice =
                    "許可されなかったので実行しません"
                    + "でした。"
            }
        } message: {
            Text(complexOpsApprovalMessage)
        }
    }

    private var complexOpsApprovalMessage: String {
        guard let plan = complexOpsPlan else { return "" }
        let steps = AureaComplexOps.approvalSteps(plan)
            .map {
                "・" + $0.text + "（"
                    + AureaComplexOps.kindLabel($0.kind)
                    + "）"
            }
            .joined(separator: "\n")
        return "次の手順は送信・購入・削除・契約・"
            + "支払いに当たります。\n" + steps
            + "\n許可はこの計画の実行にだけ使います。"
            + "実行中も各操作の承認ゲートと緊急停止は"
            + "有効です。"
    }

    /// Submit each step to the existing engine in
    /// order (first runs, the rest queue). Emergency
    /// stop and secret-shaped steps never submit.
    private func submitComplexOps(
        _ plan: AureaComplexOps.Plan, approved: Bool
    ) {
        guard AureaComplexOps.canRun(
            plan,
            emergencyStopped: safety.emergencyStopped,
            approvalGranted: approved) else {
            complexOpsNotice = safety.emergencyStopped
                ? "緊急停止中です。実行しません。"
                : "承認が必要な手順があるため、"
                    + "まだ実行しません。"
            return
        }
        let submission = AureaComplexOps
            .submissionGoals(plan)
        guard !submission.goals.isEmpty else {
            complexOpsNotice =
                "送れる手順がありませんでした。"
            return
        }
        // Screen share off: the engine keeps only one
        // pending goal, so submit just the first step
        // (it waits for the resume tap) and keep the
        // rest of the plan here instead of losing it.
        guard session.prepared else {
            engine.start(session: session,
                         goal: submission.goals[0])
            complexOpsNotice =
                "画面共有がまだのため、最初の手順だけ"
                + "待機に回しました。共有を始めて"
                + "「始めて」と送ると進みます。"
                + "残りの手順はこの計画に残っています。"
            return
        }
        for goal in submission.goals {
            engine.start(session: session, goal: goal)
        }
        var line = "計画を\(submission.goals.count)手順"
            + "で実行に回しました。進み具合と結果は"
            + "チャットに返ります。"
        if submission.heldBack > 0 {
            line += "秘密情報に当たる"
                + "\(submission.heldBack)手順は"
                + "送っていません。"
        }
        complexOpsNotice = line
        prefs.appendHistory(fromUser: false, text: line)
        showComplexOps = false
    }

    /// Phone-PC link: send / purchase / delete / sign / share
    /// wait for approval on the phone, emergency stop blocks
    /// execution, notices are approval-waiting / ended only.
    /// Build 97: submit/status/decide/emergency-stop are
    /// wired to the paired PC; 準備中 stays until the
    /// real-device round trip is verified.
    private var phonePcLinkSheet: some View {
        phonePcLinkSheetBody.aureaSheetChrome()
    }
    private var phonePcLinkSheetBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "laptopcomputer.and.iphone")
                        .foregroundStyle(Aurea.gold)
                    Text("スマホPC連動").font(.headline)
                        .foregroundStyle(Theme.ink)
                    if AureaMenuLabels
                        .item("phonePc")?.preparing
                        == true {
                        Text("準備中")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Aurea.warn.opacity(0.18),
                                in: Capsule())
                            .foregroundStyle(Aurea.warn)
                    }
                }
                Text(AureaPhonePcLink.headerText)
                    .font(.subheadline).foregroundStyle(Theme.ink2)
                Text(AureaMenuLabels
                        .item("phonePc")?.preparing == true
                     ? AureaPhonePcLink.preparingNotice
                     : "ペアリング済みのPCへ、同じWi-Fiの"
                        + "中で指示を送れます。"
                        + "外出先からの接続は準備中です。")
                    .font(.footnote).foregroundStyle(Theme.ink2)
                VStack(alignment: .leading, spacing: 4) {
                    Text(AureaPhonePcFinish.connectionLabel(
                        paired: pcPaired))
                    Text(AureaPhonePcFinish.stopLabel(
                        emergencyStopped:
                            safety.emergencyStopped))
                    Text(AureaPhonePcFinish.approvalLabel(
                        approvedCount: pcApproved.count,
                        totalCount:
                            AureaPhonePcApprovalCard
                            .cards.count))
                }
                .font(.footnote).foregroundStyle(Theme.ink2)
                .accessibilityIdentifier("pc-status")
                if pcPaired {
                    Button(AureaPhonePcFinish.unpairLabel) {
                        AureaKeychain.pcLinkToken = ""
                        UserDefaults.standard.removeObject(
                            forKey: AureaPhonePcLink
                                .addressStorageKey)
                        pcWaiting = []
                        pcPaired = false
                        pcNotice = AureaPhonePcFinish
                            .unpairedNotice
                    }
                    .font(.subheadline)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.stop)
                    .accessibilityIdentifier("pc-unpair")
                }
                if pcPaired {
                    VStack(alignment: .leading,
                           spacing: 8) {
                        Text("PCへ指示を送る（同じWi-Fi）")
                            .font(.subheadline.bold())
                            .foregroundStyle(Theme.ink)
                        TextField(
                            "指示（例: 資料をまとめて）",
                            text: $pcInstruction,
                            axis: .vertical)
                            .lineLimit(2...4)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityIdentifier(
                                "pc-instruction")
                        Button(pcBusy
                               ? "送っています…"
                               : "PCへ送る") {
                            pcSubmit()
                        }
                        .buttonStyle(
                            InstrumentKey(fill: Theme.hero))
                        .font(.subheadline.bold())
                        .disabled(pcBusy
                            || !AureaPhonePcLink.canSubmit(
                                paired: pcPaired,
                                instruction: pcInstruction,
                                emergencyStopped:
                                    safety
                                    .emergencyStopped))
                        .accessibilityIdentifier(
                            "pc-submit")
                        HStack(spacing: 12) {
                            Button("PCの状態を見る") {
                                pcRefreshStatus()
                            }
                            .font(.subheadline.bold())
                            .frame(minHeight: 44)
                            Button("PCを緊急停止") {
                                pcEmergencyStop()
                            }
                            .font(.subheadline.bold())
                            .frame(minHeight: 44)
                            .foregroundStyle(Theme.stop)
                        }
                        ForEach(pcWaiting) { waiting in
                            VStack(alignment: .leading,
                                   spacing: 6) {
                                Text("承認待ち: \(waiting.label)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.ink)
                                if !waiting.diff.isEmpty {
                                    Text(waiting.diff)
                                        .font(.footnote)
                                        .foregroundStyle(
                                            Theme.ink2)
                                }
                                HStack(spacing: 12) {
                                    Button("許可する") {
                                        pcDecide(waiting,
                                                 approve: true)
                                    }
                                    .font(.subheadline.bold())
                                    .frame(minHeight: 44)
                                    .disabled(
                                        safety
                                        .emergencyStopped)
                                    Button("許可しない") {
                                        pcDecide(waiting,
                                                 approve: false)
                                    }
                                    .font(.subheadline)
                                    .frame(minHeight: 44)
                                    .foregroundStyle(Theme.stop)
                                }
                            }
                            .padding(14)
                            .background(
                                Theme.surface,
                                in: RoundedRectangle(
                                    cornerRadius: 16,
                                    style: .continuous))
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("PCとつなぐ（同じWi-Fi）")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.ink)
                    TextField("PCのアドレス（例: 192.168.1.10）",
                              text: $pcAddress)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("pc-address")
                    TextField("6桁コード（PC画面に表示）",
                              text: $pcPairCode)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("pc-pair-code")
                    Button(pcPairing ? "つないでいます…" : "PCとつなぐ") {
                        pairWithPc()
                    }
                    .disabled(pcPairing
                        || AureaPhonePcLink.normalizeAddress(
                            pcAddress) == nil
                        || !AureaPhonePcLink.isValidPairCode(
                            pcPairCode))
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityIdentifier("pc-pair-button")
                    if !pcAddress.isEmpty
                        && AureaPhonePcLink.normalizeAddress(
                            pcAddress) == nil {
                        Text(AureaPhonePcLink.addressError(
                            pcAddress))
                            .font(.footnote)
                            .foregroundStyle(Aurea.warn)
                    }
                    if !pcPairCode.isEmpty
                        && !AureaPhonePcLink.isValidPairCode(
                            pcPairCode) {
                        Text(AureaPhonePcLink.pairError(
                            pcPairCode))
                            .font(.footnote)
                            .foregroundStyle(Aurea.warn)
                    }
                }
                Text("通知は「\(AureaPhonePcLink.noticeKinds.joined(separator: "」と「"))」だけです。")
                    .font(.footnote).foregroundStyle(Theme.ink2)
                if safety.emergencyStopped {
                    Label("緊急停止中は実行できません",
                          systemImage: "octagon.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.stop)
                }
                ForEach(AureaPhonePcApprovalCard.cards,
                        id: \.category) { card in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Image(systemName: card.systemImage)
                                .foregroundStyle(Aurea.gold)
                                .frame(width: 28)
                            VStack(alignment: .leading,
                                   spacing: 2) {
                                Text(card.category)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Theme.ink)
                                Text(card.detail)
                                    .font(.footnote)
                                    .foregroundStyle(Theme.ink2)
                            }
                            Spacer(minLength: 0)
                            Toggle("", isOn: Binding(
                                get: { pcApproved
                                    .contains(card.category) },
                                set: { on in
                                    if on {
                                        pcApproved
                                            .insert(card.category)
                                    } else {
                                        pcApproved
                                            .remove(card.category)
                                    }
                                }))
                                .labelsHidden()
                                .accessibilityLabel(
                                    "\(card.category)を承認する")
                        }
                        HStack(spacing: 8) {
                            Text(AureaPhonePcApprovalCard
                                .statusLabel(
                                    approved: pcApproved
                                        .contains(card.category),
                                    emergencyStopped:
                                        safety.emergencyStopped))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(
                                    safety.emergencyStopped
                                        ? Theme.stop : Aurea.warn)
                            Spacer(minLength: 0)
                            Button("実行") {
                                pcNotice = pcPaired
                                    ? "上の「PCへ指示を送る」から送ってください。「\(card.category)」の手順は、PCの計画がここへ戻って承認した時だけ実行します。"
                                    : "先にPCとペアリングしてください。"
                            }
                            .disabled(!AureaPhonePcApprovalCard
                                .canExecute(
                                    card: card,
                                    approved: pcApproved
                                        .contains(card.category),
                                    emergencyStopped:
                                        safety.emergencyStopped))
                        }
                    }
                    .padding(14)
                    .background(Theme.surface,
                                in: RoundedRectangle(
                                    cornerRadius: 16,
                                    style: .continuous))
                    .overlay(RoundedRectangle(
                        cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            safety.emergencyStopped
                                ? Theme.stop.opacity(0.6)
                                : Aurea.gold.opacity(0.45),
                            lineWidth: 1))
                    .accessibilityIdentifier(
                        "pc-approval-card-\(card.category)")
                }
                if !pcNotice.isEmpty {
                    Text(pcNotice)
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
                Button("閉じる") { showPhonePcLink = false }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(Theme.ink2)
            }
            .padding(20)
        }
        .background(Theme.paper)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear {
            if pcAddress.isEmpty {
                pcAddress = UserDefaults.standard.string(
                    forKey: AureaPhonePcLink
                        .addressStorageKey) ?? ""
            }
            if pcPaired { pcRefreshStatus() }
        }
    }

    /// Build 97 PC execution wiring: submit / status /
    /// decide / emergency-stop against the paired PC on
    /// the same LAN. The pairing token is read from the
    /// Keychain here and sent only as a Bearer header to
    /// the private-LAN address the user paired with.
    private func pcRequest(
        path: String, method: String,
        body: String?
    ) async -> [String: Any]? {
        let stored = UserDefaults.standard.string(
            forKey: AureaPhonePcLink.addressStorageKey)
            ?? pcAddress
        guard let base = AureaPhonePcLink
            .normalizeAddress(stored),
              let url = URL(string: base + path),
              !AureaKeychain.pcLinkToken.isEmpty
        else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 5
        request.setValue(
            "Bearer \(AureaKeychain.pcLinkToken)",
            forHTTPHeaderField: "Authorization")
        if let body {
            request.setValue(
                "application/json",
                forHTTPHeaderField: "Content-Type")
            request.httpBody = Data(body.utf8)
        }
        do {
            let (data, response) = try await URLSession
                .shared.data(for: request)
            let status = (response as? HTTPURLResponse)?
                .statusCode ?? 0
            guard status == 200 else { return nil }
            return (try? JSONSerialization
                .jsonObject(with: data))
                as? [String: Any]
        } catch {
            return nil
        }
    }

    private func pcSubmit() {
        pcBusy = true
        Task { @MainActor in
            defer { pcBusy = false }
            let reply = await pcRequest(
                path: "/tasks", method: "POST",
                body: AureaPhonePcLink.submitBody(
                    instruction: String(
                        pcInstruction.prefix(500)),
                    idempotencyKey:
                        UUID().uuidString))
            if reply?["ok"] as? Bool == true {
                pcInstruction = ""
                pcNotice =
                    "PCへ送りました。計画と危険な手順は、ここで承認した時だけ実行します。"
                pcRefreshStatus()
            } else {
                pcNotice =
                    "PCへ届きませんでした。同じWi-Fiか、PC側で連動が起動しているか確認してください。"
            }
        }
    }

    private func pcRefreshStatus() {
        Task { @MainActor in
            guard let reply = await pcRequest(
                path: "/status", method: "GET",
                body: nil) else {
                pcNotice =
                    "PCの状態を取れませんでした。同じWi-Fiか確認してください。"
                return
            }
            pcWaiting = AureaPhonePcLink
                .parseWaiting(reply)
            let counts = reply["counts"]
                as? [String: Any] ?? [:]
            pcNotice = AureaPhonePcLink.countsText(
                waiting: counts["waiting"] as? Int ?? 0,
                running: counts["running"] as? Int ?? 0,
                done: counts["done"] as? Int ?? 0,
                emergencyStopped: reply[
                    "emergency_stopped"] as? Bool
                    ?? false)
        }
    }

    private func pcDecide(
        _ waiting: AureaPhonePcLink.Waiting,
        approve: Bool
    ) {
        Task { @MainActor in
            let reply = await pcRequest(
                path: "/decide", method: "POST",
                body: AureaPhonePcLink.decideBody(
                    taskId: waiting.id,
                    approve: approve,
                    fingerprint: waiting.fingerprint))
            pcNotice = reply?["ok"] as? Bool == true
                ? (approve ? "許可しました。"
                   : "許可しませんでした。")
                : "PCへ届きませんでした。もう一度どうぞ。"
            pcRefreshStatus()
        }
    }

    private func pcEmergencyStop() {
        Task { @MainActor in
            let reply = await pcRequest(
                path: "/emergency-stop", method: "POST",
                body: "{}")
            pcNotice = reply?["ok"] as? Bool == true
                ? "PCを緊急停止しました。解除しても止めた作業は自動で再開しません。"
                : "PCへ届きませんでした。同じWi-Fiか確認してください。"
            pcRefreshStatus()
        }
    }

    /// Build 62: real same-LAN pairing attempt. Only a
    /// private-LAN address is ever contacted (normalizeAddress
    /// gate), the 6-digit code is one-use on the PC, and the
    /// returned token goes to the Keychain, never on screen.
    /// Emergency stop on this phone blocks pairing too.
    private func pairWithPc() {
        guard !safety.emergencyStopped else {
            pcNotice = "緊急停止中はPCとつなげません。解除してから試してください。"
            return
        }
        guard let base = AureaPhonePcLink.normalizeAddress(
            pcAddress),
              let url = URL(string: base + "/pair") else {
            pcNotice = AureaPhonePcLink.addressError(pcAddress)
            return
        }
        pcPairing = true
        pcNotice = ""
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5
        request.setValue("application/json",
                         forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(AureaPhonePcLink.pairBody(
            code: pcPairCode).utf8)
        Task { @MainActor in
            defer { pcPairing = false }
            do {
                let (data, response) = try await URLSession
                    .shared.data(for: request)
                let status = (response as? HTTPURLResponse)?
                    .statusCode ?? 0
                let object = (try? JSONSerialization
                    .jsonObject(with: data)) as? [String: Any]
                if status == 200, object?["ok"] as? Bool == true,
                   let token = object?["token"] as? String,
                   !token.isEmpty {
                    AureaKeychain.pcLinkToken = token
                    UserDefaults.standard.set(
                        pcAddress,
                        forKey: AureaPhonePcLink
                            .addressStorageKey)
                    pcPaired = true
                    pcPairCode = ""
                    pcNotice = "PCとつながりました。上の欄から指示を送れます。通知は承認待ちと終わったときだけです。"
                } else {
                    pcNotice = "つながりませんでした。PC画面の新しい6桁コードで試してください。"
                }
            } catch {
                pcNotice = "PCに届きませんでした。同じWi-Fiか、PC側で連動が起動しているか確認してください。"
            }
        }
    }

    /// Approval sheet card: what will happen, the details, then decide.
    /// Nothing runs until 許可する is tapped (gate semantics unchanged).
    private func approvalSheet(_ pending: AureaAgentEngine.PendingApproval) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "shield.lefthalf.filled")
                    .foregroundStyle(Aurea.warn)
                Text("承認が必要です")
                    .font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                Text(AureaApprovalSheetInfo.categoryJapanese(pending.category))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Aurea.warn)
            }
            Text("「\(pending.label)」を操作しようとしています。")
                .font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
            VStack(alignment: .leading, spacing: 6) {
                Label("許可するまで、この操作は実行されません", systemImage: "pause.circle")
                Label("承認するとこの操作だけを1回実行します", systemImage: "1.circle")
                Label("許可しないと、ここで作業を止めます", systemImage: "hand.raised")
                Label("パスワードの自動入力は、どの設定でも行いません", systemImage: "lock")
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    let remaining = AureaApprovalSheetInfo.remainingSeconds(
                        deadlineMs: pending.deadlineMs,
                        nowMs: Int64(Date().timeIntervalSince1970 * 1000))
                    Label("残り\(remaining)秒で自動的に却下されます",
                          systemImage: "timer")
                        .foregroundStyle(remaining <= 10 ? Theme.stop : Theme.ink2)
                }
            }
            .font(.subheadline).foregroundStyle(Theme.ink2)
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                Button("許可しない") { engine.answerApproval(id: pending.id, false) }
                    .buttonStyle(InstrumentKey())
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("approval-deny")
                Button("許可する") { engine.answerApproval(id: pending.id, true) }
                    .buttonStyle(InstrumentKey(fill: Aurea.gold))
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("approval-allow")
            }
            .font(.subheadline.bold())
        }
        .padding(20)
        .background(Theme.paper)
    }
}
#endif
