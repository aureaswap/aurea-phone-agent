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
