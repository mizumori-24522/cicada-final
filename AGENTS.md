# 蝉Final（cicada-final）作業ガイド

Codex・Claude Code のどちらがこのリポジトリで作業するときも、最初にこのファイルと [HANDOFF.md](HANDOFF.md) を読むこと。

## 最初に
1. `git pull` で最新を取り込む
2. `HANDOFF.md` の「3. モデルの現状」と「6. 次にやること」で、いまの版と次の作業を確かめる
3. 持ち主に作業内容を確認してから始める

## ルール
- このMacのGodot表示テストはMacBook本体へ出す。現在はLGがscreen 0、本体がscreen 1なので、描画テストの起動に `--screen 1` を付ける。接続構成が変わったら画面の対応を確認する。
- 返事と文書は日本語
- .blend は**版ごとに新しいファイル名**で保存する（`blender/Aburazemi_LowPoly_vN.blend`）。過去の版は上書きしない
- **同じ .blend を Codex と Claude が同時に変えない**。.blend はマージできないので、版単位で交代する
- 新しい版を作ったら `blender/renders/vN/` に確認画像を出し、自分で見てから報告する
- 形を直した版には、骨組みとアクションを `blender/scripts/rig_and_animate.py` で入れ直す（使い方は HANDOFF.md 3章）
- 作業が終わったら **HANDOFF.md を更新**し、commit して `git push` する。commit メッセージには何をした版かを書く
- 参照写真（`blender/reference/`）は形の参考専用。ネット由来のものがあるので、ゲームの素材にしない

## 役割（目安）
- Codex：形づくり（Blender MCP を使う）
- Claude Code：骨組み・アニメーション・Godot への書き出し・各版のチェック

## 場所
- `blender/`：Blender のモデル、スクリプト、書き出し、確認画像、参照写真
- `godot/`：Godot 4.6 の蝉ビューア（`Godot --path godot` で起動）
- `HANDOFF.md`：経緯・ルール・次の作業（引き継ぎメモ）
