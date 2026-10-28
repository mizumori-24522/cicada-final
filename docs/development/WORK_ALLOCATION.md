# 作業担当と引き継ぎ

2026-10-28：Codex作業中。

## Codexの範囲

- ブランチ予定：`codex/observation-stage1`。原本のmainとは分離した作業フォルダを使う。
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
