# 2026-11-05 ストレージ整理の結果

持ち主の依頼で現状を再調査し、未保存・未追跡・無視対象を確認してから整理しました。GitHubとも同期確認できました。制作ソースやGit履歴の削除、SSD移動はしていません。

## 片付けたもの

| 対象 | 整理前 | 整理後 | 削除した割当容量 |
|---|---|---|---|
| 本体以外のworktree | 24個 | 0個（本体のみ） | 19.26 GB |
| Mac実行版 | 9世代 | 3世代 | 1.63 GB |

実行版は **v051-r1・v041・v040** を保持。計0.82GB。旧v026・v030・v030-pan・v035・v035-r1・修正前v051を整理しました。例外保存なし。[保持記録](BUILD_RETENTION.json)。

worktreeはCodexアプリの当チャットへの管理添付ではなく通常のGit登録でした。`git worktree remove`を使用し、`--force`、Git clean、一括フォルダ削除は使っていません。ブランチを削除せず、元の24個のHEADがGitに残ることを確認しました。

## 保全したもの

保全先：`/Users/mizumori/SemiFinal/maintenance/storage_2026-11-05/`

- `cicada-walk` に固有の `.blend1` が2件あり、現在のmainや対応ファイルの履歴と一致しないため独立して保持。計1,632,226 bytes。コピー後と整理後にSHA256で照合。
  - `preserved/cicada-walk/blender/Aburazemi_LowPoly_v8.blend1`
  - `preserved/cicada-walk/blender/environment/flowers_v001.blend1`
- 第3段階の未コミット文書は、mainの文書とSHA256まで完全一致。現物と差分を `preserved/observation-stage3/` に保管し、元の段階ブランチへ保全コミット `fd35ab0` を追加。再適用は不要です。
- 削除した実行版6世代の `build.json`、読込・書出しログは `build_records/` に保存。
- 全worktreeで未追跡ファイル0件。その他の無視対象は再生成可能なGodotキャッシュ1,207ファイル（約1.47GB）と.DS_Store24個。使用中のファイル・プロセスも確認しました。
- `preserved_manifest.json` に保全先とハッシュ、`worktrees_before.json`・`removed_worktrees.json` に一覧、`history_verified.json` に履歴の確認を記録。

本体、制作原本、参照写真、写真・設定の利用者フォルダ、音の原本フォルダは整理対象から外しています。過去の文書にある削除済みappのパスは当時の記録として残しています。普段の入口は [START_HERE.md](START_HERE.md) です。

## 実際の空き容量

`df -k` の同じDataボリュームで比較：**59.53 GB → 80.46 GB、約20.93 GB増**。

対象フォルダの割当容量合計は約20.90GB減。OS・ほかのアプリ・APFS等の並行した変化があるため、空き容量の差と完全一致する指標ではありません。[数値JSON](STORAGE_CLEANUP_2026-11-05.json)。

## 今後の運用

提案6項目を採用し、AGENTS.mdと [STORAGE_POLICY.md](STORAGE_POLICY.md) へ記録しました。CLAUDE.mdもAGENTS.mdを参照するため両担当に適用されます。

- worktreeは必要な作業中だけ。main統合・データ保全後に正規の削除／アーカイブ機能で整理。
- 実行版は最新版＋直前の安定版2世代の計3世代。例外は理由を記録。
- キャッシュ・アプリ・PCK・書き出し用フォルダを.gitignoreで除外し、必要な原本・GLB・確認画像は追跡を継続。既存の追跡対象にキャッシュ・アプリ・PCKがないことも確認。
- 片付けと容量記録を作業の完了条件にする。SSDへ無断移動・リンク化しない。

## box_free🍀 の別件

`/Users/mizumori/box_free🍀/.git` は**一切削除・変更していません**。読み取り専用の再調査では一時pack12個・約16.91GBを確認（ほかに正規のpackとloose objectも存在）。今回の再確認時点では対象のオープンファイルは見つかりませんでしたが、以前のGit使用中という調査結果や今後の使用を否定するものではありません。Git内部の状態と使用者を別途確認してから扱います。
