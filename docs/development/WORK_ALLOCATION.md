# 作業担当と引き継ぎ

2026-10-29：第9段階は音の導入から「地面と小道の見た目」へ変更。音声素材は持ち主がClaudeと相談して決めるまで保留。Codexが `codex/observation-stage9`、`/Users/mizumori/cicada-final-worktrees/observation-stage9` で地面材質・比較用観察v009・進捗文書を担当する。同PCでのAIの実装は交代制とし、Claudeへ実作業を送信していない。

2026-10-29：Codexは第8段階を実装・検証して保存。ブランチ `codex/observation-stage8` からmainへ統合。木の部位別計測、幹の接写材質、切り株断面、新しい観察v008を追加した。

第1〜8段階はmainへ統合した区切りを次の担当へ渡す。Claudeなど別担当は `docs/audio/` で音源候補と利用条件、または `docs/gameplay/` で本編候補の整理を並行できる。環境と観察コードは同時編集しない。

## 正とする場所

- リポジトリ：`/Users/mizumori/cicada-final`、GitHubの `mizumori-24522/cicada-final` のmain。
- 最新の起動口：`godot/observation/木と切り株を観察する.command`。
- [最初の案内](START_HERE.md)／[現在の進捗](PROGRESS.json)／[第8段階の画像](OBSERVATION_STAGE8.md)。
- 別フォルダの `cicada-final-worktrees/observation-stageN` は制作ブランチの作業用コピー。次の作業は最新mainから始める。

## 今回Codexが変更した範囲

- `godot/observation/`：独立した観察シーン、入力、草、足場、移動、写真、停止、しおり・設定、光の比較。
- `godot/models/environment/`：地面・小物・大木のゲーム用出力と配置情報。
- `blender/environment/` と環境出力用スクリプト：v001〜v003を追加。制作原本は上書きしない。
- `docs/development/`、README、HANDOFF：進捗・検証・使い方。

蝉v7の形・リグ・元GLB、既存のmain.gd／main.tscn／project.godot、元の草原v003は変更していない。`docs/試作/` は持ち主側の既存作業として保持し、今回のcommitに含めていない。

## 次に進める候補

1. 音源候補と利用条件の整理、鳴き声の使い分け（051以降）。並行担当を分けやすい。
2. 木の接写範囲だけの立体樹皮片と距離別の葉、影を詰める（015・066）。部位別計測011と切り株接写069はv008で完了。
3. 土と草の色境界・地面の模様を整える（067）。草の3種類・境界の密度減衰はv007で実装済み。
4. v008樹皮の枝のUV投影、根張りのUV伸びと反復を調整する。
5. 観察・間接操作など、本編の短い試験案を選ぶ。遊び方を未相談のまま確定しない。

## Claudeなど別担当で同時に進めるなら

- `docs/audio/` で鳴き声・反応音・風音の候補と利用条件を整理する。
- `docs/gameplay/` で観察／間接操作の案を比較し、短い試験条件を書く。
- 造形やリグを変更する場合は新しい版・専用ブランチを使い、`godot/models/aburazemi.glb` の差し替えを別担当へ伝える。

これは同時作業の候補で、別チャットへ作業を送信したわけではない。実際に着手する担当は、先にgit pullと最新HANDOFFを読み、この担当表へブランチ・編集対象を追記してpushする。同じファイルを同時に保存しない。.blendは版単位で交代する。

依頼文の例：

> 最新のAGENTS.md、HANDOFF.md、WORK_ALLOCATION.mdを読んで、docs/audio/へアブラゼミの鳴き声候補と利用条件をまとめてください。観察シーン・環境素材・既存モデルは編集しないでください。

## 保存済みの段階

[1：最小観察](OBSERVATION_STAGE1.md) → [2：大木と草](OBSERVATION_STAGE2.md) → [3：足場と移動](OBSERVATION_STAGE3.md) → [4：撮影と停止](OBSERVATION_STAGE4.md) → [5：しおりと設定](OBSERVATION_STAGE5.md) → [6：昼と夕方](OBSERVATION_STAGE6.md) → [7：草と足元](OBSERVATION_STAGE7.md) → [8：木と切り株](OBSERVATION_STAGE8.md)。

草原原本：`/Users/mizumori/SemiFinal/assets/meadow/SemiFinal_Meadow_Kusunoki_v003.blend`。SHA256は `3cafe1cc02f0480cb69298031f5122394e17f80975fe15e913e7edb232d24b68` を維持。
