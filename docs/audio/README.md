# 音素材の候補と再生準備

2026-10-30。持ち主の依頼で、Codexからターミナル版Claude Codeを直接呼び出した。ClaudeはWeb調査のみ、Codexは配布元の照合とGodotの再生部品を担当。ファイルを同時編集せずに並行作業できることを確認した。

**まだ素材は採用・取得・試聴していない。現在の観察最新版はv021で、音は鳴らない。** 以下は掲載情報に基づく候補で、耳による種の同定・雑音・ループ品質は未確認。次は主役候補2を配布ページで試聴し、好みを確かめる。

## 試聴候補

| 候補 | 配布ページ・作者 | 掲載情報と用途 | 残る確認 |
|---|---|---|---|
| 1 アブラゼミの鳴き声1 | [効果音ラボ 自然・動物](https://soundeffect-lab.info/sound/animal/)／効果音ラボ | アブラゼミ明記。主役の声の比較用。MP3。 | 背景音・尺・ループの切り出し位置 |
| 2 アブラゼミの鳴き声2 | [同じ配布ページ](https://soundeffect-lab.info/sound/animal/)／効果音ラボ | 1匹の鳴き声と説明されている。主役用の試聴第一候補。MP3。 | 音質・背景音・尺・ループの切り出し位置 |
| 3 Tokyo-cicadas.wav | [Freesound個別ページ](https://freesound.org/people/xserra/sounds/320519/)／xserra | 東京の公園、群れの録音。WAV、2分18.669秒、44.1kHz、16bit、ステレオ。背景候補。 | 種名不明。距離感と他の音の混在。取得はログインが必要 |
| 4 Tokyo_Cicada.wav | [Freesound個別ページ](https://freesound.org/people/sound%20pro/sounds/483360/)／sound pro | 東京の夏の午後。WAV、23.075秒、48kHz、24bit、6ch。背景の補欠。 | 種名不明。チャンネル整理とループの継ぎ目。取得はログインが必要 |
| 5 風に揺れる草木1 | [効果音ラボ 環境音](https://soundeffect-lab.info/sound/environment/)／効果音ラボ | 弱風と説明されている。葉擦れ・風の候補。MP3。 | 鳥などの混在とループ品質 |

リンク先でタイトルを探して試聴する。効果音ラボの音源ファイルへ直接リンクを張らず、掲載ページを案内する。今回の検索で見つけられなかった音源について、サイト全体に存在しないとは断定しない。

## 利用条件の照合

- **効果音ラボ（1・2・5）**：[利用規約](https://soundeffect-lab.info/agreement/)と[FAQ](https://soundeffect-lab.info/faq/)をCodexでも確認。商用利用・改変可、クレジットは任意。FAQにはゲーム／アプリへの組み込み、GitHub上のアプリ、WAV/OGGへの形式変換について説明がある。素材自体の再配布や音を聴かせることが主目的のアプリ等には制限があるため、観察ゲームとしての使い方を採用時にも確認する。素材単体を試聴用配布物として添付しない。
- **xserra（3）**：個別ページはCC BY 4.0。[CCの説明](https://creativecommons.org/licenses/by/4.0/)では商用・編集可、適切なクレジット、ライセンスへのリンク、変更の表示等が必要とされる。採用時に素材名・作者・個別URL・ライセンスURL・実際の編集内容をクレジットへ記録する。
- **sound pro（4）**：個別ページはCC0。[CC0の説明](https://creativecommons.org/publicdomain/zero/1.0/)も確認。商用利用・編集・配布可とされる。出典は制作記録へ残す。

これは2026-10-30時点の掲載情報。今回ダウンロード・規約への同意・問い合わせ・会員登録は実施していない。採用は未決定。

## Godot側で準備したもの

`godot/observation/observation_audio.gd` は単体の再生部品。**観察シーンへの接続はこれから**。

- 主役のSing・Finalの短い反応音・遠い蝉・風の4枠。FinalへSingの声を流用しない。
- 主役と遠景はAudioStreamPlayer3D。位置と距離の設定、独立した遠景位置を用意。
- Singの開始終了、短いフェード、Finalは状態に入ったとき1回だけ。風量へ音量を追従。
- 全体／蝉／環境の音量と無音化、一時停止・再開・リセット。
- ループ用資源を複製し、元の音源の設定を変更しない。実素材の自然なループ編集やクロスフェードは未実施。
- `godot/sounds/observation_audio.json` に出典・利用条件・採用状態を記録。全枠未採用。OGG/WAV対応。MP3候補は選定後に変換する。

**確認**：[無音PCMによる44項目](../development/checks/audio_collaboration/audio_checks.log)成功。[既存観察55項目](../development/checks/audio_collaboration/experience_regression.log)も成功。実音の聴感、カメラの左右と音量、UI接続、音量設定の保存、製品への書き出しは未確認。今回は画面やスピーカーでの試験を行っていない。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot --script res://observation/tests/audio_checks.gd
```

## 直接連携の記録

[実行記録](../development/checks/audio_collaboration/claude_run.json)。Claude Code 2.1.284、実際に返されたモデルは `claude-opus-5-5`。既存のClaudeアカウントによる実行。Read/Glob/Grep/WebSearch/WebFetchだけを渡し、編集・シェル・MCP操作の道具は渡していない。依頼は標準入力、結果はJSONで受け取り、Codexが照合してこの候補表へ整理した。Claudeの回答を無検証で採用していない。

Ghosttyの自動画面操作は、この環境のコンピューター操作ツールから安全上の理由で拒否されたため実施できなかった。Ghosttyをお手元で開けば、実際の調査履歴を次で開ける。

```sh
cd /Users/mizumori/cicada-final
claude --resume cefe7034-3efb-4787-a8ff-063530bf4f28
```

この履歴はMac内のClaude Codeのもの。Claudeアプリの既存会話を自動で共有する仕組みではない。依頼原稿の手渡しファイルは作成していない。
