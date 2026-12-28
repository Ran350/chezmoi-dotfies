---
name: repo-security
description: GitHub リポジトリのセキュリティ設定を点検し、安全側に揃える。Actions の権限と SHA 固定、Dependabot（cooldown・自動マージ）、npm/pnpm のサプライチェーン対策、ブランチ保護、CodeQL、secret scanning、SECURITY.md、連携アプリの棚卸しを扱う。「repo のセキュリティ設定して」「ベスプラに揃えて」「権限大丈夫？」「Dependabot 入れて」「サプライチェーン対策して」や、新規リポジトリの初期設定で使う。アプリのコード自体の脆弱性レビューには使わない。
---

# リポジトリのセキュリティ設定

流れは「点検 → 方針の確認 → PR → マージ → GitHub 側の設定 → 検証」。
**順番に意味がある。** SHA 固定の強制や必須チェックを先に有効にすると、まだ直していない CI が止まり、自分の PR もマージできなくなる。

以下 `<skill>` はこの SKILL.md があるディレクトリ。

## 1. 点検（何も変更しない）

```bash
bash <skill>/scripts/github-settings.sh audit OWNER/REPO
```

「取得できず」は無効という意味ではない。権限不足、未設定（404）、プラン対象外のどれかを切り分ける。

ファイル側で見るもの：

- `.github/workflows/`：トップレベルの `permissions`、`uses:` の SHA 固定、`persist-credentials: false`、`timeout-minutes`、`pull_request_target`、`run:` に直接埋めた `${{ github.event.* }}`、PAT の利用
- `.github/dependabot.yml`、`.npmrc` / `pnpm-workspace.yaml`、lockfile、Node の版、`SECURITY.md`

## 2. 方針の確認

不足・理由・直し方を表で出し、まとめて了承を取る。人によって答えが変わるのは次の点なので、分からなければ聞く。

- **Dependabot の自動マージ**：main へのマージで自動デプロイされるリポジトリでは、依存更新がそのまま本番に出る
- **必須にするチェック**
- **GitHub 公式以外の action を許可するか**

公開・デプロイのワークフロー（CD）は、頼まれない限り作らない。公開用の認証情報を CI に置くこと自体が攻撃面になる。手元での公開手順もリポジトリには書かない。

## 3. ファイルの変更（PR）

`assets/` を雛形にし、既存のファイルがあれば上書きせず差分だけ足す。

| 雛形 | 置き場所 | 直すところ |
|---|---|---|
| `ci.yml` | `.github/workflows/ci.yml` | Node の版ファイル、実行するコマンド |
| `dependabot.yml` | `.github/dependabot.yml` | ecosystem。`labels` は存在するものだけ |
| `dependabot-auto-merge.yml` | `.github/workflows/` | `OWNER/REPO`。自動マージする場合だけ置く |
| `npmrc` | `.npmrc` | npm のときだけ |
| `SECURITY.md` | `SECURITY.md` | `OWNER/REPO`、サポートする版。public のときだけ |

### Actions

- 雛形の SHA は古くなる。使う前に、公開から 7 日以上たった最新リリースのコミット SHA を `gh api repos/actions/checkout/commits/vX.Y.Z --jq .sha` で引き直し、`# vX.Y.Z` を添える
- `dependency-review` は public（または GitHub Advanced Security のある）リポジトリでだけ動く。private では外す
- 自動マージに PAT は使わない。`GITHUB_TOKEN` で足りる。ただし `GITHUB_TOKEN` によるマージでは、main の push をきっかけにする workflow は起動しない
- 自動マージは必須チェックがあって初めて安全になる。ブランチ保護なしでは入れない

### npm

- `min-release-age` は npm 11.10 以降でだけ効く。古い npm は黙って無視するので、`npm --version` を確認し、Node の版を固定する
- `ignore-scripts=true` は `npm run` の `pre*` / `post*` も止める。`prebuild` などに頼っていれば本体のコマンドにまとめる。インストール時のビルドが必要な依存（Electron、esbuild など）は `npm ci` 後に動作を確かめる
- lockfile に公開 7 日未満の版が残っていると、Dependabot が `ETARGET` で失敗する。更新後に必ず調べる：

```bash
node <skill>/scripts/lock-age.mjs package-lock.json
```

- 最後にクリーンな状態で `npm ci`、lint、テスト、ビルド、`npm audit` を通す

### pnpm

`.npmrc` の雛形は使わない。`pnpm-workspace.yaml` に `minimumReleaseAge: 10080`（分）を書き、依存のビルドスクリプトは必要なものだけ許可する。設定名は版で変わるので、使っている版の公式ドキュメントで確かめる。

## 4. GitHub 側の設定（PR のマージ後）

PR のマージと以下の適用は、了承を得てから行う。

main の全 workflow が SHA 固定済みで、GitHub 公式の action だけを使っていることを確認する。

```bash
bash <skill>/scripts/github-settings.sh apply OWNER/REPO
```

`apply` は Actions の許可リストを「GitHub 公式のみ」で上書きする。公式以外を使うなら、直後に `patterns_allowed` を設定する。

次にブランチ保護。チェック名は workflow の job 名で、**PR で一度実行され、成功しているものだけ**を渡す。存在しない名前を必須にすると、永久に待ち続けてマージできなくなる。

```bash
bash <skill>/scripts/github-settings.sh protect OWNER/REPO test dependency-review
```

- レビュー必須数は 0。1 人で保守するリポジトリで 1 以上にすると、自分の PR をマージできない
- private のブランチ保護には有料プランが必要
- 自動マージを使う場合だけ `gh repo edit OWNER/REPO --enable-auto-merge`

`NG` が出た項目は、原因とともに報告する。

## 5. 検証

- `audit` をもう一度実行して、狙いどおりか見る
- main の最新コミットで CI、CodeQL、デプロイが成功しているか見る
- 自動マージは、次に来る Dependabot の PR で実際に確かめる。minor / patch は自動でマージされ、major は残るのが正しい

## 6. 棚卸し（頼まれたとき、または全体の点検時）

API で見られないものが多いので、次のページをユーザーに開いてもらうか、許可を得てブラウザで見る。

- 連携アプリ：`https://github.com/settings/installations`、`https://github.com/settings/applications`
- PAT：`https://github.com/settings/tokens`、`https://github.com/settings/personal-access-tokens`
- 2FA と SSH 鍵：`https://github.com/settings/security`、`https://github.com/settings/keys`

見るときの注意：

- GitHub App の権限はアプリ単位で、**リポジトリごとに読み書きを変えられない**。絞る手段は対象リポジトリの選択だけ。public は選ばなくても読める
- アプリはアンインストールしても、「Authorized GitHub Apps」の認可や、リポジトリの webhook が残ることがある
- `secrets` に使われていない PAT が残っていないか、workflow の参照と突き合わせる
- 削除や取り消しは戻せないものが多い。名前を挙げて了承を得てから行う

## 報告

変更した設定、残した設定とその理由、ユーザー本人にしかできない作業の順に短く書く。確認できなかった項目は「問題なし」に含めない。
