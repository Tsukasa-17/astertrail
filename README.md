# Astertrail（アスタートレイル）

ファイナルファンタジーXI のクエスト・ミッション・エミネンス・レコードを、日本語の画面で管理しながら攻略するための **非公式** アドオンです。β バージョンです。

画面は日本語、クエスト名と NPC 名は英語のまま、報酬は資料の日本語名を使います。作者は Tsukasa です。

**バージョン 1.1.357**（公開 β）／ データ `2026.11.20-125`

> **CatsEyeXI の承認待ちです。** いま CatsEyeXI のスタッフに使ってよいかを確認してもらっています。承認されるまでは、CatsEyeXI での使用は控えてください。

リポジトリ：https://github.com/Tsukasa-17/astertrail ／ ダウンロード：[Releases](https://github.com/Tsukasa-17/astertrail/releases)

## 動かす環境

**VanaCore 専用** です（Ashita v4 形式で書いてあり、VanaCore の Ashita 互換層で動かします）。

置き場所は `Vanacore\addons\vanacore\astertrail\` です。読み込みは次のとおりです。

```
/addon load astertrail vanacore
```

Ashita v4 単体での動作は保証しません（動作保証外です）。所持の数えや、ゲームのメニューとの重なりなど、一部の機能は VanaCore の窓口が無いと動きません（所持は「未確認」と出ます）。

## できること

- **冒険の本**：ミッション・クエスト・エミネンスをまとめて見られる本です。上のタブで切り替えます。
  - **左（見出し）**：クエストは地域とエリア、ミッションは系列、エミネンスは分類ごとに分かれています。見出しの横に「達成数/総数」が出ます。いちばん上の「すべて」で全部を出せます。
  - **中央（一覧）**：選んだ見出しの中身が並びます。上の「表示」のチェックで、出すものを選べます（ミッション・クエストは受注中・未受注・完了・未実装、エミネンスは受注中・未受注・達成・未実装・お気に入りのみ）。名前で検索もできます。
  - **右（詳細）**：一覧で選んだものの場所・相手・手順などが出ます。ダブルクリックすると、詳細だけの窓で開きます。
  - 列の並び・幅・出す／隠すは自分で変えられて、タブごとに覚えます。
  - 本を閉じているときは、画面の入口アイコンから開けます。
- **詳細**：一覧で選んだものの中身です。
  - 場所と発生 NPC、状態（未受注・受注中・完了。ゲームの記録から読みます）が出ます。
  - 手順の一覧と「今の手順」が出ます。今の手順は自分で選べます。
  - 相手の名前を押すと、地図でその場所を開きます。
  - ピン留めすると、トラッカーに出ます。
- **トラッカー**：ピン留めしたものを、遊びながら見られる小さな窓です。
  - 最大 10 件まで出せます（数は設定で変えられます）。ミッションはいつもいちばん上です。
  - 今の手順と、必要な品の所持が出ます。時間帯・天候の指定は、資料にあるときだけ出ます。
  - ◀▶ で手順を前後に送れます。
  - 一覧で出すか、タブで出すかを選べます。タブの名前の文字の大きさは、中身と別に変えられます。
- **エミネンス**：エミネンス・レコードを見たり、受けたりできます。
  - 本の「エミネンス」タブで、全部のレコードを見られます。受けているものと進み具合は、小さな窓にも出せます（初期は隠す）。
  - 「受ける」「解除」は、**押したときに 1 回だけ** ゲームのメニューと同じ通信を送ります。自動では送りません。
  - 今日・今週は受けられない目標は灰色で出て、「受ける」は押せません。
  - 「達成」のチェックを外しても、くり返しできるものは残ります（初期はオフ）。
  - 「未実装」のチェックを外すと、このサーバーで未実装のものを隠します。受けているものは残ります（初期はオン）。
  - お気に入りと ★（小さな窓に出すピン）は別のものです。
  - 名前・目標・報酬などは、手元のゲームのデータファイルから読みます（同梱しません）。
- **コンパス**：いまいるエリアで受けられるクエストを、近い順に出します（初期は隠す）。
- **地図**：手順の場所を地図で確かめられます。
  - 手順の場所、自分の位置、となりのエリアへの出口が出ます。着いたあたりには輪（◎）が出ます。
  - 出口がどの階にあるか分からないときは、出口を置きません。
  - 地図の画像は同梱せず、手元のクライアントの地図ファイルをその場で読みます。読めないときはマス目だけになります。
  - ゲームに地図が無い天の塔だけは、ゲームのゾーンのデータから自分で描いた 4 枚（地下・1階・侍女の間・羅星の間）を同梱しています。いる高さの地図に自動で切りかわります。
  - 「現在地」で開いているときは、別の地図のページやエリアに移ると、その地図に自動で切りかわります。自分で選んだページはそのままです。
- **アイコンと足元の輪**：話す相手や倒す敵に、目印をつけます。
  - 見えている相手にだけ、クエストの状態に合わせた印が頭の上に出ます（未受注・受注中・討伐・ゲートガード・名声を教えてくれる人など）。
  - 討伐の印は、手順に名前や種族が書いてあるモンスターに出ます。倒さなくていい敵と見分けられます。
  - 印のついた相手の足元には、同じ色の光の輪が出ます。
  - 頭上のクエスト名・オブジェクト名は、フォント（Windows に入っているもの）・色・グラデーションの向き（左から右／上から下）・文字と背景の透明度を変えられます。
  - 絵は自分のものに差し替えられます。`assets/marks/` に PNG を置き、`/astertrail icons` で読み直します。無い名前は `assets/marks/example/` の絵を使います。詳しくはそのフォルダの `README.txt` を見てください。
- **所持**：手順に必要な品を、いくつ持っているか数えます。
  - 数えるのは、かばん・金庫・金庫2・モグ収納・モグロッカー・サッチェル・サック・ケース・ワードローブ1〜8 です。テンポラリと報酬は数えません。
  - 手順の必要な品の横に「(持っている数/必要な数)」が出ます。名前を押すと正式名称だけをコピーし、数にマウスを乗せると、どこにいくつあるかが出ます。だいじなものは、持っていれば緑のチェック、持っていなければ赤のバツです。
  - まだ読み込まれていない入れ物は空とみなさず、「未確認」と出します。
  - 持っているだけでは、手順は終わりになりません。
- **お知らせと効果音**：受けたときや終えたときに知らせます。
  - クエスト・ミッションを受けた・終えたとき、ふわっと知らせが出て、短いファンファーレが鳴ります。音はこのアドオンのために作ったもので、ゲームやほかのアドオンの音は使いません。
  - 知らせの中で、ピン留めするかどうかを選べます（パッドでも選べます）。
  - 設定の「お知らせ」で、効果音の音量（0〜100%、10% きざみ、初期 70%）を変えたり、知らせを試しに出したりできます。
- **CatsEye 独自のクエスト**：CatsEyeXI 独自のクエスト 82 件を、本の地域の絞り込みの「Catseye」で見られます（CatsEyeXI につないでいるときだけ出ます）。
  - モード（ACE・CW・WEW）と所属国は、CatsEyeXI の公式サイトの公開キャラ情報から読み、そのモードで受けられないものは隠します。読めないときは全部出します。
  - アイコンはモードの絵（ACE は緑の宝石、CW はピンク〜ラベンダーの宝石、WEW は黒猫）で、足元の輪と地図のピンの輪は専用の色です（設定で変えられます）。
  - 受注・完了は、ゲームのチャットの「Quest Accepted」「Quest Completed」の行から合わせます。設定の「今すぐ確認」で `!quest` を打って読み直すこともできます。
- **ゲームの記録**：受注・完了を、ゲームが持っている記録から合わせます（読むだけです）。つながるのは 1625 件で、204 件はつながりません（後述）。
- **マイレイアウト**：窓の並べ方を保存しておけます。
  - 設定の「保存」に 5 つの枠があります。
  - 覚えるのは、各窓の位置・大きさ・出す／隠すと、見た目や列などの設定です。
  - 進行・ピン・お気に入り・名声・デバッグの設定は入りません。
- **ショートカット**：設定の「操作」で、パッドのボタンの組み合わせを割り当てられます（初期値はなし）。
  - 本を開く、トラッカーの表示／非表示と操作、エミネンスとコンパスの表示／非表示に使えます。
- **見た目**：好みの見た目に変えられます。
  - 初期はアストラルで、設定の「見た目」でクラシックや YunaUI 風に変えられます。
  - 文字サイズと背景の濃さは、窓ごとに変えられます。
  - 自分で決めた窓の大きさは、文字サイズを変えてもそのままです。

## 入れ方と更新

1. [Releases](https://github.com/Tsukasa-17/astertrail/releases) から `astertrail-ui-1.1.357.zip` などの zip を取ってきて展開し、フォルダ名が `astertrail` であることを確認します（中に `astertrail.lua` があります）。
2. そのフォルダを `Vanacore\addons\vanacore\astertrail\` に置きます。
3. ゲームで `/addon load astertrail vanacore` と打ちます。毎回読むときは、ほかのアドオンと同じく `boot.txt` などに `//addon load astertrail vanacore` を足します。
4. 外すときは `/addon unload astertrail` です。

このアドオンは ImGui を使っています。使う前に、VanaCore の設定で ImGui のフォントを、日本語に対応したものにしておく必要があります。場所は **Client > VanaCore > ADDON WINDOWS > Font (ImGui)** です。例：`meiryo.ttc`（日本語の出るフォントならほかでも構いません）。日本語に対応していないフォントのままだと、画面の文字が出ません。

![VanaCore の設定。ADDON WINDOWS の Font (ImGui) で日本語対応のフォントを選んだところ（画像は Meiryo.ttf の例）](docs/images/vanacore-imgui-font.png)

更新するときは、同じ場所の `astertrail` フォルダを新しいものに差し替えます。進行と設定は次の場所に残るので、上書きされません。自分で置いたアイコン（`assets/marks/` の PNG。`example/` 以外）も、更新では上書きしません。設定の「見た目」の UPDATES から、新しいバージョンの zip をダウンロードして差し替えることもできます（`version.json` の `zip_url` と `sha256` を使います。進行と設定は触りません）。

```
Vanacore\config\addons\astertrail\catseye_<キャラ名>\
  progress.json     進み具合
  settings.json     設定（窓の位置も含む）
  layouts.json      マイレイアウト
  *.bak / backups\  自動のバックアップ
```

`dev\` などの開発用ファイルは、ゲームで使うには不要です。（`dev\sources\` など、ほかのプロジェクトの資料やゲームのデータファイル、CatsEye のシートの写しはリポジトリに入れていません。データを作り直すスクリプトはそれらが手元にあるときだけ動きます）

## 日本語入力（任意）

入力欄（本の検索・エミネンスの検索・マイレイアウトの名前）に日本語を打ちたいときは、プラグイン [japanese_ime](https://github.com/Tsukasa-17/japanese_ime) を入れます。入れなくても Astertrail はそのまま使えます（日本語が欄に入らないだけです）。

1. [japanese_ime の Releases](https://github.com/Tsukasa-17/japanese_ime/releases) から `japanese_ime.dll` を取ってきて、`Vanacore\plugins\ashita\` に置きます。
2. ゲームで `/plugin load japanese_ime` と打ちます。

入れると、ゲームのチャット欄を閉じたまま入力欄に日本語を打てます。入力欄を使っている間は、Space や Enter でゲームのチャット欄が開きません。

## コマンド

`/astertrail` のほか、短い `/ast` でも同じです（サブコマンドも含みます）。

| コマンド | 内容 |
|---|---|
| `/astertrail` または `/ast` または `open` | 冒険の本を開く |
| `/astertrail toggle` | 本を開く／閉じる |
| `/astertrail close` | トラッカー以外の窓を閉じる |
| `/astertrail tracker show` / `hide` / `focus` | トラッカーを出す／隠す／操作する |
| `/astertrail compass [show/hide]` | コンパスを出す／隠す（引数なしで切り替え） |
| `/astertrail eminence [show/hide]` | エミネンスの窓を出す／隠す（引数なしで切り替え） |
| `/astertrail settings` | 本を設定の表示で開く |
| `/astertrail map` | 地図を開く |
| `/astertrail marks [on/off]` | アイコンのオン／オフ（引数なしで切り替え） |
| `/astertrail icons` | 自分のアイコンを読み直す |
| `/astertrail focus` | 開いている窓を操作する |
| `/astertrail notice` | 出ているお知らせを操作する |
| `/astertrail release` | 操作をやめて、入力をゲームへ戻す |
| `/astertrail save` | 今すぐ保存する |
| `/astertrail status` | バージョン・データ・キャラ・状態を表示する |
| `/astertrail floor` | いまいる階の判定を表示する |
| `/astertrail target`（別名 `pos`） | いまのターゲットの座標と番号を表示する |
| `/astertrail gamelog [read]` | ゲームの記録の読み取りの様子。`read` で読み直す |
| `/astertrail roe [read/reload]` | エミネンスの読み取りの様子。`read` で読み直し、`reload` でデータファイルを読み直す |
| `/astertrail menus` | ゲームのメニューの読み取りの様子 |
| `/astertrail debug perf [on/off/show]` | 重さの計測（初期はオフ）。`show` で平均を出す |
| `/astertrail resetlayout` | 窓を初期配置に戻す |

引数が分からないときは、使い方がチャットに出ます。

## 設定

設定は本の中に、タブで出ます。⚙️、ゲームのコンフィグのボタン、`/astertrail settings` のどれでも開けます。

- **見た目**：アストラル／クラシック／YunaUI 風、文字サイズ、くっきりフォント、背景の濃さ、動きを減らす
- **配置**：配置のロック、初期配置に戻す、入口アイコン、前回の位置を覚える、コンパスを出す
- **トラッカー**：出す、件数の上限、出し方（一覧／タブ）、そろえ、× を出す、所持の欄
- **地図**：地図を使う
- **アイコン**：印・名前・足元の輪・位置や色、名前のフォント・透明度、ズームに合わせた位置（試し）、名声の人の印
- **お知らせ**：受注・完了のお知らせと効果音、CatsEye（受注・完了のチャットを読む、今すぐ確認、名声を公式サイトから読む）
- **操作**：パッドで画面を操作、ショートカット、ゲームのメニューとのつなぎ
- **保存**：今すぐ保存、マイレイアウト
- **エミネンス**：本で達成したものを隠す、など
- **このアドオンについて**：バージョンとデータのバージョン、アップデートのお知らせ（オン／オフ）

## 操作の要点

- **マウス**：普通にクリック。アドオンの窓の外をクリックすると、操作をやめます。
- **キーボード**（操作中だけ）：本では、左の見出しで ↑↓に見出しを選び、←で閉じる・→で開く（開いていれば下の見出しへ）、Enter で中央の一覧へ入ります。一覧では ↑↓で行、←→は同じ行の中、Esc で見出しへ戻ります。見出しや右の詳細で Esc を押すと本を閉じます。乗っている／選ばれているほかの窓（詳細だけの窓、地図、設定、エミネンス、コンパス）も Esc で閉じます。トラッカーは遊びながら見る窓なので、Esc では閉じません。Tab／Shift+Tab で場所（絞り込み・見出し・一覧・詳細）を移動します。タブ（ミッション／クエスト／エミネンス）は上の行です。
- **パッド**（操作中、または受注・完了のお知らせが出ているとき）：本では、左の見出しで上下に見出しを選び、左右で開く・閉じる（右で下の見出しへ）、決定で中央の一覧へ入ります。一覧では上下で行、左右は行の中、キャンセルで見出しへ戻ります。見出しでキャンセルすると本を閉じます。LB／RB で場所（絞り込み・見出し・一覧・詳細）を移動します。ショートカットは設定の「操作」で決めます（初期値はなし）。
- トラッカーは、見えているだけではキーもパッドも受け取りません（操作のショートカットで操作します）。
- 受注・完了のお知らせが出ているあいだは、パッドで「ピン留めする／しない」を選べます（決定で押す、キャンセルで閉じる）。閉じたあと、ゲームのボタンが押しっぱなしにならないよう入力を離します。キーで操作するときは `/astertrail notice`（`/ast notice`）か、ほかの窓を操作しているときです。

## わかっている制限（β）

- これは β バージョンです。まだ変わることがあり、不具合もあるかもしれません。
- 収録はクエスト・ミッション 1829 件です。このうち **ゲームの記録とつながるのは 1625 件** で、**204 件はつながりません**（カンパニエ・TVR、一部のミッションなど）。つながらないものは、受注・完了が自動では変わりません（公開バージョンでは手で変える操作はありません）。
- 手順ごとの進み具合は、ゲームから自動では読みません（受注・完了だけです）。
- 名声の段階は、ゲームの数値としては読めません。名声を教えてくれる人に話すと覚えます。
- 最後の手順をチェックしても、クエストは自動では完了になりません。
- CatsEye 独自のクエストは、地図の場所（MAP・座標）がまだ分からない手順があります。分からない手順は、地図にピンが出ないことがあります。
- アイテムを移す・売る・捨てる・渡す通信は送りません。ゲームへ送る通信は、エミネンスの「受ける」「解除」を押したときの 1 回だけです。CatsEye の「今すぐ確認」は、ふつうのチャットコマンド `!quest` を打つだけです。
- CatsEyeXI につないでいるときだけ、CatsEyeXI の公式サイトの公開キャラ情報（`https://catseyexi.com/api/char/<キャラID>`）を、読み込んだあとに読みます（モード・所属国・名声。読むだけです）。名声を読むのは設定で止められます。
- アップデートのお知らせがオンのとき、読み込んだあとに 1 回だけ、このリポジトリの `version.json`（https://raw.githubusercontent.com/Tsukasa-17/astertrail/main/version.json）を読みます。読むだけで、ほかの通信はしません。つながらないときは何もしません。設定の「このアドオンについて」で止められます。
- Ashita v4 単体は動作保証外です。地図の出口や階が分からない場所では、印を置かないことがあります。

## クレジット

一覧と手順の参照は、[FF11用語辞典](https://wiki.ffo.jp/) を主な資料にしています。足りないところは BG Wiki、LandSandBoat（LSB）、HorizonXI を確認しています。CatsEye 独自のクエストは、CatsEyeXI のクエストの一覧（シート）をもとに、CatsEyeXI 日本語Wiki・BG Wiki を見て手順を書きました。天の塔の地図はゲームに地図が無いため、ゲームのゾーンのデータ（DAT）の床・壁・坂の形と面の印から自分で描いた画像を同梱しています。見た目（色・線・縁の A〜O と 1〜15）は [FF11 Database](https://ff11db.sakura.ne.jp/) の地図の印象を参考にしましたが、画像やコードは使っていません。手順の文は独自に書いた短い要約で、記事の本文は含みません。Journal や Questlog のデータは使っていません。

画面の作りは YunaUI を参考にしています（コードは写していません）。**Based on YunaUI by Yunas — https://github.com/YunasXI/yunaui**

アストラルの見た目の英語見出し（ロゴや MISSION / QUEST / EMINENCE、OBJECTIVE / REWARD / LOCATION など）には、[Melete Bold](https://dotcolon.net/font/melete/)（SIL Open Font License 1.1）を使っています。本文と日本語は、いままでどおり Windows のメイリオです。ライセンス全文は `fonts/melete/OFL.txt` です。

## 非公式であること

このアドオンはファンメイドの非公式なものです。Square Enix とは関係がなく、公式のものでもありません。CatsEyeXI や VanaCore とも関係がありません。ゲームの画像・音・データファイルは同梱しません。地図は、実行時に手元のクライアントの DAT を読むだけです（ゲームに地図が無い天の塔だけ、自分で描いた地図を同梱しています）。効果音は自作です。

## ライセンス

[GNU General Public License v3.0](LICENSE) です。

Copyright (C) 2026 Tsukasa

リポジトリ：https://github.com/Tsukasa-17/astertrail

---

# English

> **Pending CatsEyeXI approval.** This addon is currently under review by the CatsEyeXI staff. Please do not use it on CatsEyeXI until it has been approved.

Astertrail is an **unofficial** fan-made addon for Final Fantasy XI. It helps you follow quests, missions, and Eminence records in a Japanese UI (quest and NPC names stay in English). This is a public **β** release (v1.1.357, data `2026.11.20-125`). Repository: https://github.com/Tsukasa-17/astertrail (downloads on the Releases page). Author: Tsukasa.

It is **VanaCore only** (Ashita v4 addon format, loaded through VanaCore's compatibility layer). Place the `astertrail` folder at `Vanacore\addons\vanacore\astertrail\` and run `/addon load astertrail vanacore`. Standalone Ashita v4 is not supported (no guarantee of operation); some features need VanaCore.

This addon uses ImGui. Before using it, in the VanaCore client settings (**Client > VanaCore > ADDON WINDOWS > Font (ImGui)**), set the ImGui font to a Japanese-capable font such as `meiryo.ttc` (any Japanese-capable font is fine). Otherwise Japanese text will not display. See the screenshot in the Japanese setup section above.

Commands: `/astertrail` and the short alias `/ast` accept the same subcommands.

In the book, with a pad or keys, up/down picks a heading (or a row) at the current level, confirm enters a heading (opening it if it was closed), left/right on a heading closes or opens it, and cancel goes up one level (cancel at the top heading closes the book). In a row, left/right still moves within the row, and LB/RB or Tab changes area.

To update, replace the addon folder. Progress and settings stay in `Vanacore\config\addons\astertrail\catseye_<character>\`.

It is not affiliated with or endorsed by Square Enix, CatsEyeXI, or VanaCore. No game assets are bundled. Maps are read from your local client DAT files at runtime (only Heaven's Tower, which has no in-game map, ships its own drawn maps). Sounds are original. Of 1829 quests and missions, 1625 can be matched to the game's records; **204 cannot** (including Campaign, TVR, and some missions). CatsEyeXI's 82 custom quests are included separately and only appear while connected to CatsEyeXI; their mode and nation are read from the public character info on catseyexi.com (read-only).

Update notice: when enabled, the addon reads this repository's `version.json` once after loading (read-only) and prints one chat line if a newer version exists. From this build, the notice can also download the release zip (`zip_url` and `sha256`) and swap the addon files without touching your progress or settings. You can turn it off in the settings.

License: [GNU GPL v3.0](LICENSE).

Reference sources (not shown in the in-game UI): FF11 Yougo Jiten (https://wiki.ffo.jp/), with gaps checked against BG Wiki, LandSandBoat, and HorizonXI. The Heaven's Tower maps are drawn by us from the floor, wall and slope shapes and surface flags in the game's zone data (DAT); the look takes FF11 Database (https://ff11db.sakura.ne.jp/) maps only as an impression, with no images or code taken from it. Step text is our own short summary, not copied article text. Look is inspired by YunaUI (no code copied): Based on YunaUI by Yunas — https://github.com/YunasXI/yunaui The Astral look bundles [Melete Bold](https://dotcolon.net/font/melete/) (SIL Open Font License 1.1) for English heading labels. Body text and Japanese stay Meiryo. The license text is in `fonts/melete/OFL.txt`.
