# ゲーム用環境の抽出版

`Observation_Environment_v001.blend`：草原v003から地面約8m区画・切り株・年輪を取り出したもの。蝉v7を比較用に読み込み、60fpsで確認する。原本のv003と蝉v7は上書きしていない。

Godot用GLBは `godot/models/environment/`。書き出しには環境コレクションのみを含め、蝉モデルとカメラを重複させない。

起動・再制作・確認・残りは `docs/development/OBSERVATION_STAGE1.md` を参照。
