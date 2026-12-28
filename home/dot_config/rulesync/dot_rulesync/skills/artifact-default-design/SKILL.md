---
name: "artifact-default-design"
description: "Use whenever building any HTML artifact, page, explainer, dashboard, tool or diagram for Ran: apply the Artifact Default design system (GitHub Primer based) unless another style is requested."
# Artifact ツールは Claude にしかない
targets: ["claudecode"]
---

# Artifact Default を既定デザインにする

> この skill の正本は chezmoi 管理の dotfiles（`home/dot_config/rulesync/dot_rulesync/skills/artifact-default-design/`）。変更はそこで行い、claude.ai 側の skill には同じ内容を反映する。

Artifact（手書きの HTML ページ）を作るときは、指示がない限りデザインシステム「Artifact Default」を使う。

- デザインシステム: https://claude.ai/artifact/Skqah2cDtmdot2gZGWiTzP
- 見本（解説ページの型、全図入り）: https://claude.ai/artifact/AgGiW3N4cniLggpki1ZqGv

## 手順
1. Artifact ツールの `read` で、デザインシステムの `project/README.md` を読む（`path: "project/README.md"`）。README が使い方の正本。
2. 同じく `path` で次を読み、ページにインラインで入れる。
   - `project/tokens.css` — `<style>` に入れる。`[data-theme="dark"]` ブロックを `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { … } }` の中にも複製する。
   - `project/components/bundle.css` — tokens.css の後。
   - `project/components/bundle.js` — 図・チャート・コードブロック・拡大表示を使うとき。`<script>` でインライン。
   - Mermaid を使うときだけ `https://cdn.jsdelivr.net/npm/mermaid@11.12.0/dist/mermaid.min.js`。
   - アイコンは `project/assets/Octicons/octicons.json` の `icons` / `icons24` からパスを取り、インライン SVG にする。
3. 使う部品ごとに `project/components/<Name>/preview.html` と `README.md` を読み、HTML 構造をそのまま使う。
4. ページ末尾で必要なものを呼ぶ: `ArtifactDefault.code()`、`ArtifactDefault.mermaid()`、`ArtifactDefault.expandable()`。チャートは `ArtifactDefault.chart(el, {type, …})`。

## 既定の型
- 何かを説明するページ: `DocTop`（灰色の帯にタイトル・結論のリード・meta）→ `Toc`（灰色の sticky 目次）→ 要点の `Box` → `section.DocSection` の繰り返し → `Details`（FAQ）→ `RefList`（出典）。
- 課題・演習・ケーススタディ: 解説ページの型に加え、各課題の先頭に `Ask`（問われていること）→ 状況と図解（`FlowFigure`）→ `Ans`（模範回答、`.Src` に根拠の節番号）→ `Details`（原文引用）。`components/QuestionAnswer` を読む。
- ツール: DocHeader → FormControl / SegmentedControl → Stat / ChartCard。
- ダッシュボード: UnderlineNav → StatGrid → ChartCard → DataTable。
- Issue / PR 由来の部品（PageHeader の番号と操作、StateLabel、Timeline、Avatar、リポジトリ表記）は解説ページに使わない。

## 図とアイコンの既定
- 図は横スクロールさせない。説明の図はまず `FlowFigure`（`components/FlowFigure`、HTML で縦に積む図）で描き、Mermaid はノードが少なく本文幅に収まるときだけ。400px と 768px で横スクロールが出ないことを確認する。
- 文章で済ませず、流れ・分岐・振り分け・範囲・体制は図にする。資料で図だったもの（組織図、体制図、ライフサイクル図など）は図のまま再現する。
- アイコンを多く使う: セクション見出し 24px、目次タブ・小見出し・図のノード・カード・ラベル・時系列の項目 16px（ラベル内 12px）。
- 収録にないアイコンが要るときは `@primer/octicons` 19.43.0 から取り、デザインシステムの `octicons.json`・`assets/Octicons`・`components/Icons` に追加してから使う。
- 本文は図と短文が中心。長い原文引用は `Details` に畳む。

## 守ること
- 値は `var(--token)` で参照し、色や px を直書きしない。
- 文字コントラストは両テーマで 4.5:1 以上（大きな文字は 3:1）。濃い data 色の上に白字を置かず、カテゴリの面はティント（`bgColor-*-muted` + `fgColor-*` の枠 + `fgColor-default` の文字）にする。
- 図の中の文字は 14px（タイトル）/ 13px（ラベル）/ 12px（軸・注記）だけ。
- フローチャートの判断はひし形ではなく `[問い？]:::decision`。階層は Mermaid の mindmap ではなく `Tree`。
- GitHub のロゴ・Octocat・「GitHub」の名称は使わない（色とアイコンは MIT で利用可）。
- 指示で別のスタイルやブランドが指定されたら、そちらを優先する。
