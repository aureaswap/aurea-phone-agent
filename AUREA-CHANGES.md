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
- 2026-12-20 UI/UX (build 23): chat-centered home
  (Sources/App/AureaChatHomeView.swift). Top bar = menu / Vert logo +
  AUREA + work state + preparing pill / voice call + affiliate gift
  (preparing sheet, no code issued yet). Rounded composer (+ / mic /
  send) and five-item bottom nav. Approval is a bottom sheet card
  (swipe-dismiss disabled) on the chat home plus an inline card on the
  instruction screen; both share one engine owned by MainView. Gate,
  billing (0.01 credit on start, logged-in only), voice input/replies
  and emergency stop are unchanged. Build 22 was folder-goal parsing;
  the chat home ships as build 23 so no two IPAs share a version.
