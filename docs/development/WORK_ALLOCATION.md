> **作業中：第6段階／Codex／2026-10-28**
> ブランチ `codex/observation-stage6`。`godot/observation/light_compare.*` と確認画像で昼／夕方を比較。既存設定形式・モデル・リグ・音声は変更しない。
> Claudeは `docs/audio/` または `docs/gameplay/` を別担当で進められる。

> **第5段階の区切り：Codex／2026-10-28**
> ブランチ `codex/observation-stage5`。視点しおり・表示設定保存・不正値復帰・3分間の確認を完了。
> 次は昼／夕方の光の比較。Claudeは `docs/audio/` または `docs/gameplay/` を別担当で進められる。

> **第4段階の区切り：Codex／2026-10-28**
> ブランチ `codex/observation-stage4`。観察UI・撮影・一時停止・リセットを実装し、実機検証済み。`godot/observation/` の新シーンと、草を止める時計を更新。
> 次は視点のしおり・設定保存。Claudeは `docs/audio/` または `docs/gameplay/` を別担当で進められる。

> **第3段階の区切り：Codex／2026-10-28**
> ブランチ `codex/observation-stage3`。3足場と飛行／落下、カメラの地面・幹への接触を追加。検証と保存を終えた状態をmainへ統合する。
> 次は第4段階の観察UI・撮影・一時停止。Claudeは `docs/audio/` または `docs/gameplay/` を別担当で進められる。

> **第2段階の区切り：Codex／2026-10-28**
> ブランチ：`codex/observation-stage2`。対象は `godot/observation/`、`godot/models/environment/`、`blender/environment/`、環境書き出し用スクリプト、`docs/development/`。
> 草原・大木の移行と計測を完了。次は第3段階の足場と移動。Claudeは `docs/audio/`、`docs/gameplay/` を別担当で進められる。蝉v7・既存ビューア・リグ生成コードは今回も変更しない。

# 作業担当と引き継ぎ

2026-10-28：Codexの第1段階・最小観察シーンを実装・検証し、mainへ統合済み。次の作業開始時は最新のgitとこの記録を読む。

## 今回Codexが変更した範囲

- 制作ブランチ：`codex/observation-stage1`。原本のmainとは分離した作業フォルダを使う。
- 追加するファイル：`godot/observation/`、`godot/models/environment/`、`blender/environment/`、`blender/scripts/export_observation_environment.py`、`docs/development/`。
- 共通ファイルはHANDOFF.mdとREADME.mdの案内だけ。既存main.gd、蝉v7、リグ生成コード、動作ビューアは編集しない。
- 目標：地面・切り株・蝉の観察シーン、全景／接写、素材の点検・出力手順、確認画像。
- 草原の元シーンは `/Users/mizumori/SemiFinal/assets/meadow/SemiFinal_Meadow_Kusunoki_v003.blend` を読み取り、新しいファイルへ保存。

## Claudeが同時に進めるなら

以下は競合しにくい候補。実際に着手するときは担当ブランチ・ファイルを追記する。

- 別の `docs/audio/` で音源の出典・条件・鳴き声の仕様を整理する（観察シーンのコードは変更しない）。
- 別の `docs/gameplay/` で遊び方の比較案・観察シナリオを整理する。
- 蝉の造形・動作を変えるなら新しい版と専用ブランチで作り、`godot/models/aburazemi.glb` の差し替えはCodex作業の統合後にする。

同じファイルを並行保存しない。担当が分からないファイルは変更前に最新HANDOFFを確認。完成時はテスト結果と未完了を記録し、この担当欄を更新する。

## 区切り後の担当

この区切りがmainに統合されていれば、未保存の作業や実行中の長期処理は残していない。次の環境作業は「第2段階：大木・草の試験導入」。着手する担当は、先に自分のブランチと対象ファイルを追記する。

Claudeへの依頼例：

> 最新のAGENTS.mdとHANDOFF.mdを読んで、`docs/audio/` にアブラゼミの鳴き声の候補・利用条件・SingとFinalの使い分けを整理してください。Codexが作った `godot/observation/` と環境素材、既存モデルは編集しないでください。音源は未確定ならリンクで残してください。

> または、`docs/gameplay/` に「観察」「環境への間接操作」から1〜2案を短く比較するメモを作ってください。ルールを本編へ実装する前に比較材料を残してください。
