# ADR-001: 本番環境（Render 単一 PostgreSQL）に向けた solid_* アダプタ設定の簡素化

- **ステータス**：採用済み（PR #46 / Issue #44、2026-12-11 `main` マージ済み）
- **対象ファイル**：
  - `config/database.yml`
  - `config/environments/production.rb`
  - `config/cable.yml`
  - `config/cache.yml`
  - `config/puma.rb`

---

## 1. 背景・課題

Rails 8.1 の初期構成では、キャッシュ・非同期ジョブ・WebSocket（Action Cable）向けに DB バックエンドの `solid_cache` / `solid_queue` / `solid_cable` が標準採用されており、本番環境では `primary` とは別に `cache` / `queue` / `cable` 用のデータベース接続と専用スキーマを前提としている。

一方、本プロジェクトの本番環境およびアプリ要件は以下の通りである。

1. **インフラ制約**：Render の無料プランで利用できる PostgreSQL は **単一データベース（`DATABASE_URL` 1本）** のみ。
2. **アプリ要件（MVP）**：防災施設一覧・静的マップ・スタンプラリーの同期リクエスト処理が中心であり、分散キャッシュ・バックグラウンドジョブ・リアルタイム双方向通信（Action Cable）は使用していない。

このまま初期設定でデプロイすると、未定義のデータベース接続や未作成テーブル参照、Puma 内での `solid_queue` プラグイン起動により本番起動失敗やランタイムエラーが発生するリスクがあった。

---

## 2. 決定内容

本番環境（`production`）を **単一 PostgreSQL 構成** に最適化し、`solid_*` の専用 DB 依存を外すため、以下 5 ファイルを整理した。

1. **`config/database.yml`**
   - `production` 環境の接続設定を `url: <%= ENV['DATABASE_URL'] %>` の単一 DB 定義に統一。
   - ローカル開発時の接続性向上のため、`default.username` の既定値を `ENV.fetch("PGUSER", "postgres")` に明示。
2. **`config/environments/production.rb`**
   - `config.cache_store = :memory_store` に変更（DB テーブル不要のインメモリキャッシュ）。
   - `config.active_job.queue_adapter = :async` に変更（インプロセス非同期実行）。
3. **`config/cable.yml`**
   - `production` のアダプタを `async` に変更（DB 不要のインプロセス構成）。
4. **`config/cache.yml`**
   - 単一 DB 構成と競合する `solid_cache` 用の専用設定を整理。
5. **`config/puma.rb`**
   - `plugin :solid_queue if ENV["SOLID_QUEUE_IN_PUMA"]` を削除し、Puma 起動時の不要なキューワーカー起動を防止。

> ※ `Gemfile` 上の gem 定義は他環境との差分を最小限に保つため維持し、設定層（`config/`）で安全にインプロセス構成へ切り替えている。

---

## 3. メリット・トレードオフ

### メリット
- Render 無料プランの単一 PostgreSQL 環境で、追加の DB インスタンスや手動スキーマ投入なしに安定稼働できる。
- 構成がシンプルになり、大学3年生メンバー全員が本番設定の仕組みを把握・説明しやすい。

### トレードオフ（割り切り）
- `:memory_store` / `:async` は単一プロセス内のメモリに依存するため、サーバー再起動時にキャッシュが揮発し、複数インスタンス間のジョブ共有もできない。
- ただし本アプリの MVP は単一インスタンス運用かつ永続データはすべて PostgreSQL（4テーブル）に保存されるため、機能面・学習デモ面での支障はない。
