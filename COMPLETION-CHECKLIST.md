# AUREA Phone Agent 完成判定チェックリスト（2026-12-18）

## コード側（完了済み）
- [x] 上流フォーク取得・Apache-2.0/NOTICE保持・変更明示（AUREA-CHANGES.md）
- [x] 接続先をAUREA APIへ置換（api base https://aureaagent.com、ブリッジ
      https://aureaagent.com/api/phone-agent、ヘッダ X-Aurea-Phone-Key）
- [x] Gadget SDKトークン送信除去、Museホスト許可リスト除去
- [x] 承認ゲート（カテゴリ別ON/OFF・既定ON）＋無検閲トグル（既定OFF・
      ローカルのみ）＋緊急停止＋パスワード画面入力拒否＋スクショ即破棄
      （Sources/Core/AureaSafety.swift、タップ経路に配線済み）
- [x] 判断ループ11/11 PASS、トグル17テストOK（Python側）
- [x] 未署名IPA用GitHub Actionsワークフロー（.github/workflows/、xcode-27）

## 残り（本人1手＋その後の助手作業）
- [ ] 本人: GitHub接続 https://agent.meta.ai/connectors/connect/github
      → 助手: リポジトリ作成・push・Actions実行・IPA取得
- [ ] 本人: 基板購入（Seeed XIAO ESP32S3 約1,456円〜）または端末販売用在庫
- [ ] 本人: Apple ID入力・信頼・Developer Mode・画面共有/キーボード許可
      （AltStore導入時。助手がPC側を操作し、入力欄まで開く）
- [ ] サーバー側 /api/phone-agent 実装（phone/pair・phone/next・phone/result
      の3エンドポイント、開始時0.01クレジット、スクショ即破棄）※別担当と要調整

## 実機で確認すれば完成（E2E）
1. AltStoreでIPA導入→アプリ起動→7日失効の更新が回る
2. 基板ファームをブラウザから書き込み→BLEペアリング成功
3. 「メモ帳を開いてテストと入力」でタップ・日本語入力が通る
4. 送信ボタンで承認シートが出て、承認なしでは実行されない
5. 承認OFFカテゴリでは止まらず実行され、バッジが常時表示される
6. パスワード画面で入力が拒否される
7. 緊急停止で即座に止まる
8. スクショがサーバー・端末に残らない（ハッシュのみ）
9. 無検閲ON/OFFが本人操作でのみ切り替わる
10. 課金が開始時0.01クレジット1回だけ

## 2026-12-19 サーバー側進捗
- [x] /api/phone-agent 課金配線: pair時にJWTがあれば固定課金RPC
      (feature phone_agent, idem=session) で開始時0.01クレジット1回。
      JWTなし/レート未適用は charged:0 + billing状態を返す。
      レートseedは patch #649 (phone-agent-rate-649-patch.sql) 適用待ち。
- [x] LLMプランナー接続: PHONE_PLANNER_URL/KEY/MODEL env設定時に
      要素ラベル+目標のみで次の一手を生成、未設定時はルールプランナー。
      本番は現在 rule_fallback（env未設定）。
- [x] セッションを署名付きステートレス化（isolate間共有不可の欠陥修正）。
- [x] 本番実測: GET 200 / pair charged:0 preparing_no_auth /
      needs_approval(send) / rule plan ok / emergency_stopped。
      販売ページ両面200。準備中維持・告知なし。
- [ ] patch #649適用後の実アカウント課金E2E（0.01×1回確認）
- [ ] PHONE_PLANNER_* env設定後のプランナー実測
- [ ] 基板到着・IPA・実機E2E 10項目

## 2026-12-19 担当B追記
- [x] SQL #649 適用済み（親エージェント既存状態）。実アカウント課金E2Eは残る
- [x] サーバーテスト 11→23/23（ルール順序・プランナーモック・課金モック
      charged0.01/balance・残高不足402・レート未適用・偽造セッション拒否）
- [x] ルールプランナー改善: 目標文に複数ラベルがある場合は文中で先に
      出る要素を先にタップ（危険カテゴリは承認ゲート通過が必須のまま）。
      一致なしは done のまま推測タップしない
- [x] 基板なし代替: Firmware host-tests（enroll/status）全件pass
      （ASan/UBSan付き、status最長176/180 bytes）
- [ ] PHONE_PLANNER_* env設定（キー発行・設定は本人判断/秘密値のため切り分け。
      未設定時は rule_fallback で本番稼働中を実測）
- [ ] 基板到着・IPA実機・実アカウント課金E2E
