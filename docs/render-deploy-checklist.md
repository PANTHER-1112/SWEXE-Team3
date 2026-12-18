# Render 本番デプロイ手順・チェックリスト（チーム03）

`main` ブランチ（`873c134` 以降）を Render 上へデプロイする手順です。
`config/master.key` を保持しているメンバーが以下の手順に沿って実施してください。

> **重要（最初に必ず確認）**
> 本リポジトリには Rails 初期生成の `Dockerfile` が残っていますが、PostgreSQL 用のビルドライブラリ（`libpq-dev`）が入っていません。
> Render で Web Service を作成する際は、**Runtime に `Docker` ではなく必ず `Ruby` を選択してください**。

---

## 1. PostgreSQL データベースの作成

1. Render ダッシュボードで **New +** → **PostgreSQL** を選択する。
2. 以下の設定で作成する。
   - **Name**：任意
   - **Region**：Web Service と同じリージョン（例：`Singapore`）
   - **PostgreSQL Version**：デフォルトのままで可
   - **Instance Type**：`Free`
3. 作成完了後、データベース詳細画面の **Connections** から **Internal Database URL** をコピーしておく。

---

## 2. Web Service の作成

1. Render ダッシュボードで **New +** → **Web Service** を選択する。
2. GitHub リポジトリ `SWEXE-Team3` を接続する。
3. 以下の項目を設定する。

| 項目 | 設定値 | 補足 |
| :--- | :--- | :--- |
| **Branch** | `main` | 最新コミット（PR #46 マージ済み）を使用 |
| **Language / Runtime** | **`Ruby`** | **`Docker` は選ばないこと** |
| **Region** | DB と同じリージョン | 例：`Singapore` |
| **Build Command** | `bundle install && bundle exec rails assets:precompile && bundle exec rails db:migrate && bundle exec rails db:seed` | `db/seeds.rb` は何度実行しても安全（冪等）に設計済み |
| **Start Command** | `bundle exec puma -C config/puma.rb` | `config/puma.rb` は `PORT` 環境変数に自動対応済み |
| **Instance Type** | `Free` | |
| **Health Check Path** | `/up` | `config/routes.rb` で設定済み |

---

## 3. 環境変数（Environment Variables）の設定

Web Service の **Environment** タブで、以下を追加する。

| Key | Value | 補足 |
| :--- | :--- | :--- |
| `DATABASE_URL` | 手順 1 でコピーした **Internal Database URL** | `config/database.yml` の `production.url` で参照 |
| `RAILS_MASTER_KEY` | ローカルの `config/master.key` の中身（1行の英数字） | 改行や余分なスペースが入らないよう注意 |
| `RAILS_ENV` | `production` | |
| `WEB_CONCURRENCY` | `1` | Free プランでのメモリ不足防止のため推奨 |

---

## 4. デプロイ実行とログ確認

1. **Create Web Service**（または **Manual Deploy** → **Deploy latest commit**）をクリックする。
2. **Logs** タブで以下がエラーなく完了することを確認する。
   - `bundle install` 完了
   - `assets:precompile` 完了
   - `db:migrate` 完了
   - `Seed完了：Category=3件、Facility=5件` の出力
   - Puma が起動し、ステータスが **Live** になること

---

## 5. デプロイ後の動作確認チェックリスト

公開 URLへアクセスし、以下を確認する。

- [ ] `GET /up` が緑色（HTTP 200）で応答する
- [ ] トップ画面（`/`）が表示され、スタイル（CSS）が崩れていない
- [ ] ニックネーム／班名を入力して簡易ログインできる
- [ ] 施設一覧（`/facilities`）に新飯塚エリアの 5 施設が表示される（旧仮施設が残っていない）
- [ ] 災害別マップ（`/map`）で地図画像が表示され、ピン位置がずれていない・災害タイプ絞り込みが動く
- [ ] 施設詳細画面からチェックインでき、再押下時に重複登録されない
- [ ] スタンプラリー進捗画面（`/rally`）で獲得数・残数・達成率が正しく更新される
- [ ] ログアウトが正常に動作する

---

## 6. よくあるエラーと対処法

| 症状・ログ | 原因 | 対処 |
| :--- | :--- | :--- |
| `libpq-fe.h not found` でビルド失敗 | Runtime に `Docker` が選ばれている | Settings → Runtime を `Ruby` に変更（または Ruby 指定で再作成） |
| `Missing encryption key` / `RAILS_MASTER_KEY` エラー | 環境変数 `RAILS_MASTER_KEY` 未設定・誤入力 | `config/master.key` の文字列をそのまま設定し直して再デプロイ |
| `PG::ConnectionBad` / `fe_sendauth` | `DATABASE_URL` の設定ミス、または External URL を誤使用 | DB 画面の **Internal Database URL** を貼り直して再デプロイ |
| 初回アクセスに 30〜60 秒かかる | Render Free プランのスリープ復帰 | 仕様のため異常ではない（1回起きれば通常速度になる） |