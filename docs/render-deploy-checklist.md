# Render 本番デプロイ手順・チェックリスト（チーム03）

`PANTHER-1112/SWEXE-Team3` の `main` ブランチを Render 上へデプロイ・再現するための手順書です。
現在、既存の無料 Web Service `SWEXE-L5` を再利用し、**Ruby ランタイム**で https://swexe-l5-1kc4.onrender.com/ にて公開済みです。

> **重要（最初に必ず確認）**
> 本リポジトリには Rails 初期生成の `Dockerfile` が残っていますが、Docker ビルド時に `fiddle` が必要とする `libffi` の開発用ファイル不足によりビルドが停止します。
> Render で Web Service を設定・再作成する際は、**Runtime に `Docker` ではなく必ず `Ruby` を選択してください**。

---

## 1. PostgreSQL データベースの作成・確認

1. Render ダッシュボードで **New +** → **PostgreSQL** を選択する（作成済みの専用 DB がある場合はそれを利用）。
2. 以下の設定で作成する。
   - **Region**：Web Service と同じリージョン
   - **Instance Type**：`Free`
3. データベース詳細画面の **Connections** から **Internal Database URL** をコピーしておく。

---

## 2. Web Service の設定（現行：`SWEXE-L5`）

1. 既存の無料 Web Service `SWEXE-L5`（または新規 Web Service）で GitHub リポジトリ `PANTHER-1112/SWEXE-Team3` を接続する。
2. 以下の項目を設定する。

| 項目 | 設定値 | 補足 |
| :--- | :--- | :--- |
| **Branch** | `main` | |
| **Language / Runtime** | **`Ruby`** | **`Docker` は選ばないこと** |
| **Build Command** | `bundle install && env -u RAILS_MASTER_KEY RAILS_ENV=production SECRET_KEY_BASE_DUMMY=1 bundle exec rails assets:precompile` | アセットのプリコンパイルまでを実施 |
| **Start Command** | `env -u RAILS_MASTER_KEY RAILS_ENV=production bundle exec rails db:prepare && exec env -u RAILS_MASTER_KEY RAILS_ENV=production bundle exec rails server -b 0.0.0.0 -p "$PORT"` | 初回は `db:prepare` で空の DB へ新飯塚 5 施設が自動投入される |
| **Instance Type** | `Free` | |
| **Health Check Path** | `/up` | `config/routes.rb` で設定済み |

> **データ投入（`db:prepare` / `db:seed`）に関する注意**
> - 初回の空 DB 構築時は Start Command の `rails db:prepare` によってマイグレーションと初期データ（新飯塚 5 施設）の登録まで完了します。
> - `db/seeds.rb` には旧仮施設および関連するスタンプ履歴を削除する処理が含まれているため、**毎回のビルドで `rails db:seed` を自動実行する構成にはしません**。

---

## 3. 環境変数（Environment Variables）の設定

Web Service の **Environment** タブで、以下を設定する。

| Key | Value | 補足 |
| :--- | :--- | :--- |
| `DATABASE_URL` | 専用 PostgreSQL の **Internal Database URL** | `config/database.yml` の `production.url` で参照 |
| `SECRET_KEY_BASE` | Render 画面で生成したランダム文字列（Generate Value） | `env -u RAILS_MASTER_KEY` と組み合わせて利用 |
| `WEB_CONCURRENCY` | `1`（任意） | Free プランでのメモリ不足防止のため推奨 |

---

## 4. デプロイ実行とログ確認

1. **Manual Deploy** → **Deploy latest commit**（または `main` へのマージによる自動デプロイ）を実行する。
2. **Logs** タブで以下がエラーなく完了することを確認する。
   - `bundle install` および `assets:precompile` の完了
   - 起動時の `rails db:prepare` の完了（初回は `Seed完了：Category=3件、Facility=5件` を出力）
   - Puma が `0.0.0.0:$PORT` で起動し、ステータスが **Live** になること

---

## 5. デプロイ後の動作確認チェックリスト

公開 URL（https://swexe-l5-1kc4.onrender.com/）へアクセスし、以下を確認する。

- [x] トップ画面（`/`）が表示される
- [x] 防災マップ（`/map`）が開き、新飯塚の 5 施設が表示される
- [ ] `GET /up` が HTTP 200 で応答する
- [ ] ニックネーム／班名を入力して簡易ログインできる
- [ ] 施設一覧（`/facilities`）に新飯塚エリアの 5 施設が表示される
- [ ] 災害別マップ（`/map`）で災害タイプ絞り込みが動作し、ピン位置の大きなズレがない
- [ ] 施設詳細画面からチェックインでき、再押下時に重複登録されない
- [ ] スタンプラリー進捗画面（`/rally`）で獲得数・残数・達成率が正しく更新される
- [ ] ログアウトが正常に動作する

---

## 6. よくあるエラーと対処法

| 症状・ログ | 原因 | 対処 |
| :--- | :--- | :--- |
| Docker ビルド時に `fiddle` のコンパイルで停止する（`libffi` の開発用ファイル不足） | Runtime に `Docker` が選ばれており、コンテナ内に `libffi` 開発用ファイルが入っていない | Runtime を `Ruby` に切り替えてデプロイする |
| `Missing secret_key_base` / 認証キー関連エラー | `SECRET_KEY_BASE` 未設定、または不要な `RAILS_MASTER_KEY` との競合 | `SECRET_KEY_BASE` を設定し、コマンド側で `env -u RAILS_MASTER_KEY` を維持する |
| `PG::ConnectionBad` / `fe_sendauth` | `DATABASE_URL` の設定ミス、または External URL を誤使用 | DB 画面の **Internal Database URL** を貼り直して再デプロイ |
| 初回アクセスに 30〜60 秒かかる | Render Free プランのスリープ復帰 | 仕様のため異常ではない（1回起きれば通常速度になる） |