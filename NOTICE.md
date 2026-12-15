# NOTICE

Astertrail は非公式のファンメイドです。Square Enix、CatsEyeXI、VanaCore とは関係ありません。
FINAL FANTASY XI は株式会社スクウェア・エニックスの登録商標です。

## 参考にしたもの

- Based on YunaUI by Yunas - https://github.com/YunasXI/yunaui
  画面の見た目・使い心地の考え方を参考にしました。
  フォントの読み込み（Windows のメイリオを ImGui に足し、大きさごとに使う）は、YunaUI のフォントの読み込みをもとにしています（作者 Tsukasa が YunaUI 側で書いた部分を、本人の許可を得て使っています）。フォントの選択・一覧・合成（MergeMode）は使っていません。
- アストラルの見た目の英語見出しに使う Melete Bold（https://dotcolon.net/font/melete/ ）は SIL Open Font License 1.1 です。公式配布（https://dotcolon.net/files/fonts/melete_0200.zip）のライセンス全文を `fonts/melete/OFL.txt` として同梱しています。ImGui の `AddFontFromFileTTF` は CFF 輪郭の OTF（OTTO）を読めないため、同じ公式フォントを TrueType 輪郭にした `fonts/melete/Melete-Bold.ttf` も同梱しています（SIL OFL 1.1）。本文と日本語は Windows のメイリオです。

## データ

- クエスト一覧の参照元: FF11用語辞典 https://wiki.ffo.jp/
  （データの各項目に出典URLと確認日を入れています。ゲームの画面には出しません）
- 手順の文は独自に書いた短い要約（下書き）で、記事の本文は含みません。
- CatsEye 独自のクエストは、CatsEyeXI のクエストの一覧（シート）をもとに、CatsEyeXI 日本語Wiki・BG Wiki を見て、手順を独自に短く書きました。モードの絵（`assets/marks/example/ce_*.png`・`assets/icons/ce_*_32.png`）は、このアドオンのために図形から描いたものです（`dev/gen_catseye_icons.py`）。
- Journal・Questlog のデータは使っていません。

## Tables included

- `src/core/zonedat.lua` contains a 256-byte key table (KT) used to decode the collision data (MZB) in the game's own zone DAT files, which are read from the player's installation at runtime. The table is a fixed part of the FFXI client file format. The same values are published in several open FFXI tools, for example LandSandBoat/FFXI-NavMesh-Builder (GPL-3.0, https://github.com/LandSandBoat/FFXI-NavMesh-Builder), kuluu-ffxi (GPL-3.0, https://github.com/jondwillis/kuluu-ffxi) and Vanalytics (MIT, https://github.com/Soverance/Vanalytics). No code from those projects is included.
- `src/platform/cp932.lua` contains a Shift_JIS (Windows CP932) to Unicode conversion table, used only as a fallback when VanaCore's own converter is not available. Its mappings match the CP932 mapping published by the Unicode Consortium (https://www.unicode.org/Public/MAPPINGS/VENDORS/MICSFT/WINDOWS/CP932.TXT), plus the CP932 user-defined character range (0xF040-0xF9FC mapped to U+E000-U+E757).

## コード

- JSON の読み書き（src/lib/json.lua）を含め、ほとんどはこのアドオンのために書いたものです。
- フォントの読み込み（src/ui/crisp_font.lua、メイリオ）は、YunaUI のフォントの読み込みをもとにしています（上記）。選択・一覧・合成のコードは使っていません。それ以外の YunaUI のコードは含んでいません。Ashita／VanaCore の公開されている API の使い方を参考にしています。

## 効果音

- `assets/sounds/sf_accept.wav` と `sf_complete.wav` は、このアドオンのために数式から作った短い効果音です（`dev/gen_sf_sounds.py`）。ゲームや他のアドオン、配布の音源は使っていません。ライセンスはアドオン本体と同じ GNU GPL-3.0 です（リポジトリ直下の `LICENSE`）。

## ライセンス

GNU General Public License v3.0（全文は LICENSE）。

Copyright (C) 2026 Tsukasa
