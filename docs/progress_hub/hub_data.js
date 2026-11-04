// 自動生成ファイル。手で編集しない。
// 作り直し: python3 docs/progress_hub/build_hub_data.py
window.HUB_DATA = {
 "fingerprint": "bda18e8d64b4c58d",
 "generated_at": "2026-11-04T10:08+09:00",
 "thumbnail_mode": "sips",
 "settings": {
  "title": "蝉Final 制作の地図",
  "title_is_provisional": true,
  "title_candidates": [
   {
    "name": "蝉Final 制作の地図",
    "note": "現在地と、次に選ぶ道が分かる（Codexのおすすめ）"
   },
   {
    "name": "蝉Final 制作の入口",
    "note": "既存の試作名を引き継ぎ、資料もまとめて見る"
   },
   {
    "name": "蝉Final 開発ボード",
    "note": "優先・作業中・できた、が分かりやすい"
   },
   {
    "name": "蝉Final 制作ノート",
    "note": "記録と振り返りを大事にする、やわらかい名前"
   },
   {
    "name": "蝉Final 進み具合",
    "note": "初めて見ても役目が伝わる、率直な名前"
   }
  ]
 },
 "progress": {
  "date": "2026-11-04",
  "milestone": "第42〜51段階：風景比較・季節・目印・読み込み・広域試験（v051 r1）",
  "status": "verified",
  "details": "OBSERVATION_STAGE51.md",
  "next": "比較画面の見た目を持ち主が確認。未導入の128（素材集の色合わせ）・125（別種の蝉）、124の残り（驚きの自動きっかけ）が候補。音は再開依頼まで保留。",
  "other_items": "未着手または今回の対象外。101以降は採用未定。",
  "audio_status": "2026-10-30：持ち主の依頼で一旦保留。候補調査と再生部品（44項目確認）は保存済み。取得・試聴・採用と観察画面への接続は未実施。再開依頼まで音の取得・加工・組み込みは進めない。再開手順・素材配置パス・Claude/Codexの分担はdocs/audio/README.md。",
  "additional_features": [
   {
    "id": "falling_leaves",
    "stage": 14,
    "status": "verified",
    "details": "OBSERVATION_STAGE14.md",
    "scope": "樹冠から少数の装飾用葉を発生。共通風・時計、中心線分の接触、6秒の着地表示、最大8枚、停止再開・R。111の小物セット全体の完了には含めない。",
    "implementation_commit": "96ed6e0e521483d2aee370558823a1a5ac9c78d0"
   },
   {
    "id": "river_prototype",
    "version": "v001",
    "status": "prototype_verified",
    "adoption": "未決定",
    "details": "RIVER_PROTOTYPE.md",
    "scope": "草原右側に幅約1.6〜2.2m・中心水深約25cmの小川を別シーンで追加。4視点、元の草原との切替、停止に連動する水面、川床の当たり判定。第27〜30段階とは別。",
    "verification": {
     "river_checks": 31,
     "existing_journey_checks": 39,
     "native_input_checks": 13,
     "native_successful_launches": 2,
     "native_failed_launches": 0,
     "screen": 1,
     "performance_comparison_measured": false,
     "main_integrated": true,
     "canonical_import_and_validate": true
    },
    "implementation_commit": "10246dd"
   },
   {
    "id": "riverside_v035",
    "stages": [
     31,
     32,
     33,
     34,
     35
    ],
    "status": "verified",
    "details": "OBSERVATION_STAGE35.md",
    "app": "/Users/mizumori/SemiFinal/builds/macOS/v035-r1/SemiFinal_Observation_v035_r1.app",
    "river_version": "v002",
    "direct_control": "limited_prototype",
    "audio": "deferred"
   },
   {
    "id": "walk_climb",
    "stage": 36,
    "status": "verified",
    "details": "OBSERVATION_STAGE36.md",
    "scope": "案121として記録。v8の動き4本とv036の操作部品。",
    "checks": {
     "walk": 32,
     "riverside_walk": 14,
     "pilot_v035_regression": 40
    }
   },
   {
    "id": "flight_profiles",
    "stage": 37,
    "status": "verified",
    "details": "OBSERVATION_STAGE37.md",
    "scope": "案122（一部）として記録。v9の動き4本、FlightProfileと型4つ、v037。",
    "checks": {
     "flight": 46
    }
   },
   {
    "id": "summer_flowers",
    "stage": 38,
    "status": "verified",
    "details": "OBSERVATION_STAGE38.md",
    "scope": "案126。",
    "checks": {
     "flower": 25
    }
   },
   {
    "id": "flight_follow_camera",
    "stage": 39,
    "status": "verified",
    "details": "OBSERVATION_STAGE39.md",
    "scope": "案123。",
    "checks": {
     "follow": 14
    }
   },
   {
    "id": "semi_final",
    "stage": 40,
    "status": "verified",
    "details": "OBSERVATION_STAGE40.md",
    "scope": "案124（一部）。",
    "checks": {
     "final": 28
    }
   },
   {
    "id": "ending",
    "stage": 41,
    "status": "verified",
    "details": "OBSERVATION_STAGE41.md",
    "scope": "最期の見せ方（間・引き・夕方・終わりの一枚・記録）。案120（タイトルと終わりの一枚）の発展。",
    "checks": {
     "ending": 19
    },
    "apps": [
     "/Users/mizumori/SemiFinal/builds/macOS/v040/SemiFinal_Observation_v040.app",
     "/Users/mizumori/SemiFinal/builds/macOS/v041/SemiFinal_Observation_v041.app"
    ]
   },
   {
    "id": "landscape_expansion_v051",
    "stages": [
     42,
     43,
     44,
     45,
     46,
     47,
     48,
     49,
     50,
     51
    ],
    "backlog_items": [
     "113",
     "114",
     "116",
     "117",
     "118",
     "119",
     "129",
     "075",
     "089",
     "130"
    ],
    "status": "comparison_verified",
    "details": "OBSERVATION_STAGE51.md",
    "app": "/Users/mizumori/SemiFinal/builds/macOS/v051-r1/SemiFinal_Observation_v051_r1.app",
    "audio": "deferred",
    "scope": "元の川辺へ戻せる比較部品。小物の専用足場、積雪の衝突、種別の生態は未実装。",
    "benchmark": "checks/stages42_51/stress.json"
   }
  ],
  "experiments": [
   {
    "id": "101",
    "stage": 21,
    "status": "prototype_tested",
    "adoption": "未決定",
    "scope": "3分の見守りを実時間で完走。音なし、面白さの判断は持ち主が試してから。"
   },
   {
    "id": "108",
    "stage": 25,
    "status": "prototype_tested",
    "adoption": "未決定",
    "scope": "v025の1枚選択・再読込に加え、v030のタイトルと終了画面で同じ写真とメモを表示。点数・自動選定なし。"
   },
   {
    "id": "120",
    "stage": 30,
    "status": "prototype_tested",
    "adoption": "未決定",
    "scope": "木陰のタイトルから観察へ入り、選んだ一枚で静かに区切る比較版。蝉の最期や本編ルールは確定していない。"
   }
  ],
  "game_direction": {
   "updated": "2026-10-31",
   "owner_intent": "最終的には蝉を直接操作できるゲームにする。翅と既存の動作を活かしたい。 『蝉Final』は蝉の最期（2026-11-02）。Deadは入れる方向。",
   "direct_control_status": "walk_climb_and_flight_profiles_verified",
   "undecided": [
    "操作キー・速度の本採用",
    "本編の目的と結末",
    "飛び方の型の数値（参考動画で確認）"
   ],
   "next_candidate": "風景と季節の比較を持ち主が確認。驚きの自動きっかけ、素材集との色合わせ、別種の蝉。"
  },
  "verification": {
   "pilot_checks": 40,
   "riverside_checks": 60,
   "presentation_regression_checks": 58,
   "camera_pan_regression_checks": 21,
   "native_input_checks": 17,
   "native_flow_checks": 7,
   "manual_checks": 9,
   "screen": 1,
   "bones": 33,
   "actions": 7,
   "native_minimization_full_cycle_verified": false,
   "runtime_errors": []
  },
  "main_integrated": true
 },
 "progress_details": "OBSERVATION_STAGE51.md",
 "sections": [
  {
   "key": "A",
   "name": "制作物をゲームへ渡す基盤",
   "from": "001",
   "to": "010"
  },
  {
   "key": "B",
   "name": "木・草・地面のゲーム用素材",
   "from": "011",
   "to": "020"
  },
  {
   "key": "C",
   "name": "Godotに「蝉のいる一角」を作る",
   "from": "021",
   "to": "030"
  },
  {
   "key": "D",
   "name": "小さな蝉を見失わないカメラ",
   "from": "031",
   "to": "040"
  },
  {
   "key": "E",
   "name": "蝉の動作を環境につなげる",
   "from": "041",
   "to": "050"
  },
  {
   "key": "F",
   "name": "鳴き声と風の音",
   "from": "051",
   "to": "060"
  },
  {
   "key": "G",
   "name": "風景の空気と見た目",
   "from": "061",
   "to": "070"
  },
  {
   "key": "H",
   "name": "観察しやすい画面と記録",
   "from": "071",
   "to": "080"
  },
  {
   "key": "I",
   "name": "負荷を測り、調整を楽にする",
   "from": "081",
   "to": "090"
  },
  {
   "key": "J",
   "name": "壊れていないことを確かめ、続けられる形にする",
   "from": "091",
   "to": "100"
  },
  {
   "key": "K",
   "name": "遊び方を見つける実験",
   "from": "101",
   "to": "110"
  },
  {
   "key": "L",
   "name": "背景・造形・表現を育てる選択案",
   "from": "111",
   "to": "120"
  },
  {
   "key": "M",
   "name": "動き・季節・素材の作り方を育てる",
   "from": "121",
   "to": "130"
  }
 ],
 "items": [
  {
   "id": "001",
   "title": "素材の対応表と自動点検を用意する",
   "done_when": "地面・木・草・蝉・小物の元ファイル、出力先、版、材質、動作を一覧にできる",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "原本のオブジェクト一覧・寸法・面数・動作、出力先とハッシュを記録",
   "remaining": "全素材の材質まで網羅する台帳",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "002",
   "title": "比較用の基準画像を残す",
   "done_when": "Blenderの3視点とGodotの既存7動作を、版・撮影条件付きで保存できる。既存撮影処理を使う",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "元ビューア7状態、新環境2視点＋7状態、Blender2視点を撮影",
   "remaining": "元草原3視点の再撮影",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/viewer_baseline_v001__1_Idle.jpg",
     "m": "thumbs/m/viewer_baseline_v001__1_Idle.jpg",
     "orig": "../development/checks/viewer_baseline_v001/1_Idle.png",
     "anim": false,
     "name": "1_Idle.png"
    },
    {
     "s": "thumbs/s/viewer_baseline_v001__3_Fly.jpg",
     "m": "thumbs/m/viewer_baseline_v001__3_Fly.jpg",
     "orig": "../development/checks/viewer_baseline_v001/3_Fly.png",
     "anim": false,
     "name": "3_Fly.png"
    }
   ]
  },
  {
   "id": "003",
   "title": "制作用とゲーム用の保存先を分ける",
   "done_when": "原本・軽量版・GLB・確認画像が区別でき、前の版へ戻す手順がある",
   "section": "A",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "004",
   "title": "書き出す対象をまとめる",
   "done_when": "コレクションで地面・木・小物を選べ、参照画像や練習用カメラを意図せず出力しない",
   "section": "A",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage2_blender__overview_v002.jpg",
     "m": "thumbs/m/stage2_blender__overview_v002.jpg",
     "orig": "../development/checks/stage2_blender/overview_v002.png",
     "anim": false,
     "name": "overview_v002.png"
    }
   ]
  },
  {
   "id": "005",
   "title": "寸法・軸・原点の受け渡しを点検する",
   "done_when": "1mの目印と蝉・切り株で、向きと縮尺をBlender／Godot間で比較できる。蝉の大きさは勝手に変えない",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "Blender→Godotの軸・配置・実寸境界が一致",
   "remaining": "全素材の検査と、1mの物理目印での比較",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/godot_observation_v001__closeup.jpg",
     "m": "thumbs/m/godot_observation_v001__closeup.jpg",
     "orig": "../development/checks/godot_observation_v001/closeup.png",
     "anim": false,
     "name": "closeup.png"
    }
   ]
  },
  {
   "id": "006",
   "title": "地面の一部と切り株をGLBへ出す",
   "done_when": "小さい試験場面を、表裏・位置・大きさの崩れなく読み込める",
   "section": "A",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/godot_observation_v001__overview.jpg",
     "m": "thumbs/m/godot_observation_v001__overview.jpg",
     "orig": "../development/checks/godot_observation_v001/overview.png",
     "anim": false,
     "name": "overview.png"
    }
   ]
  },
  {
   "id": "007",
   "title": "土の道と樹皮の材質を試験移植する",
   "done_when": "各1サンプルで色・凹凸・粗さを確認し、画像へ焼くかGodot側で組むかを決められる",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "小道の色ベイクと単純材質、大木の樹皮の色ベイク",
   "remaining": "樹皮の凹凸・粗さの最終調整。画像へ焼くかGodotで組むかの決定は未確認",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表・OBSERVATION_STAGE2.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage8_godot__trunk_new_noon.jpg",
     "m": "thumbs/m/stage8_godot__trunk_new_noon.jpg",
     "orig": "../development/checks/stage8_godot/trunk_new_noon.png",
     "anim": false,
     "name": "trunk_new_noon.png"
    },
    {
     "s": "thumbs/s/stage9_godot__closeup_new_noon.jpg",
     "m": "thumbs/m/stage9_godot__closeup_new_noon.jpg",
     "orig": "../development/checks/stage9_godot/closeup_new_noon.png",
     "anim": false,
     "name": "closeup_new_noon.png"
    }
   ]
  },
  {
   "id": "008",
   "title": "蝉と草の時間を個別に合わせる",
   "done_when": "草原内でも蝉の7動作の秒数が元と対応し、草の揺れは意図した速さを保つ。別名blendで確認する",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "新環境版は60fpsで元の蝉の秒数と対応",
   "remaining": "元草原（24fps）の草と蝉の個別調整",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "009",
   "title": "再書き出しを再現できる手順にする",
   "done_when": "対象名・保存先を指定して出力でき、不足部品や既存リグの重複を変更前に検出する",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "抽出・ベイク・出力・原本ハッシュ確認をスクリプト化",
   "remaining": "全素材の検査と、新しい版へのGodot参照切替",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "010",
   "title": "開発メモと素材READMEを整える",
   "done_when": "古いv002案内と現在のv003の関係、開くファイル、出力・確認の手順が一致する",
   "section": "A",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "リポジトリの現在地・起動手順を更新",
   "remaining": "原本草原側の古いREADMEの整理",
   "remaining_source": "OBSERVATION_STAGE1.md の120案表",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "011",
   "title": "大木の負荷を部品ごとに計測する",
   "done_when": "幹・細枝・葉・樹皮片を切り替え、Godotの同一視点で処理時間の違いを記録できる",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v008で幹・太枝/細枝・葉柄/葉/原型の樹皮片を切替、12条件を同一全景で計測。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md",
    "OBSERVATION_STAGE8.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md",
    "OBSERVATION_STAGE8.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage8_godot__tree_parts_comparison.jpg",
     "m": "thumbs/m/stage8_godot__tree_parts_comparison.jpg",
     "orig": "../development/checks/stage8_godot/tree_parts_comparison.png",
     "anim": false,
     "name": "tree_parts_comparison.png"
    }
   ]
  },
  {
   "id": "012",
   "title": "幹・太枝の軽量版を作る",
   "done_when": "二股と曲がった大枝の輪郭を保ち、面数と見た目を原版と並べて比較できる",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage8_godot__02_new_all.jpg",
     "m": "thumbs/m/stage8_godot__02_new_all.jpg",
     "orig": "../development/checks/stage8_godot/02_new_all.png",
     "anim": false,
     "name": "02_new_all.png"
    },
    {
     "s": "thumbs/s/stage8_godot__12_legacy_all.jpg",
     "m": "thumbs/m/stage8_godot__12_legacy_all.jpg",
     "orig": "../development/checks/stage8_godot/12_legacy_all.png",
     "anim": false,
     "name": "12_legacy_all.png"
    }
   ]
  },
  {
   "id": "013",
   "title": "葉の軽量な表現を比較する",
   "done_when": "現在の実形状、簡単な葉、葉の集まりを描く板を小範囲で比較し、裏側・影・透けの破綻を確認できる",
   "section": "B",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "原型／軽量木の画像・数値の比較",
   "remaining": "葉の集まりを描く板の比較（第10段階で未実装と記録）。裏側・影・透けの確認は未確認",
   "remaining_source": "OBSERVATION_STAGE2.md・OBSERVATION_STAGE10.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE10.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE10.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage10_godot__detail_near_comparison.jpg",
     "m": "thumbs/m/stage10_godot__detail_near_comparison.jpg",
     "orig": "../development/checks/stage10_godot/detail_near_comparison.png",
     "anim": false,
     "name": "detail_near_comparison.png"
    }
   ]
  },
  {
   "id": "014",
   "title": "木に近・中・遠の表示を用意する",
   "done_when": "距離に応じた細かさを選べ、切替時に輪郭が大きく跳ねない。必要な段階数は計測で決める",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "35mで簡略形、30mで従来形へ復帰する2段階。全景・遠景・近景・下から比較して2段階を採用。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE10.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE10.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage10_godot__overview_comparison.jpg",
     "m": "thumbs/m/stage10_godot__overview_comparison.jpg",
     "orig": "../development/checks/stage10_godot/overview_comparison.png",
     "anim": false,
     "name": "overview_comparison.png"
    },
    {
     "s": "thumbs/s/stage10_godot__upward_near.jpg",
     "m": "thumbs/m/stage10_godot__upward_near.jpg",
     "orig": "../development/checks/stage10_godot/upward_near.png",
     "anim": false,
     "name": "upward_near.png"
    }
   ]
  },
  {
   "id": "015",
   "title": "樹皮の細片を接写範囲へ絞る",
   "done_when": "低い幹の立体感を残し、遠い部分は画像の凹凸表現と比較できる",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v012で幹の足場周辺だけ1,877枚/11,262三角形の薄い樹皮片。3.5mで表示し4.5mで省略。根・枝は三方向投影、元の幹と衝突は保持。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE8.md",
    "OBSERVATION_STAGE10.md",
    "OBSERVATION_STAGE12.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE8.md",
    "OBSERVATION_STAGE10.md",
    "OBSERVATION_STAGE12.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage12_godot__trunk_comparison.jpg",
     "m": "thumbs/m/stage12_godot__trunk_comparison.jpg",
     "orig": "../development/checks/stage12_godot/trunk_comparison.png",
     "anim": false,
     "name": "trunk_comparison.png"
    },
    {
     "s": "thumbs/s/stage13_godot__trunk_noon_tuned.jpg",
     "m": "thumbs/m/stage13_godot__trunk_noon_tuned.jpg",
     "orig": "../development/checks/stage13_godot/trunk_noon_tuned.png",
     "anim": false,
     "name": "trunk_noon_tuned.png"
    }
   ]
  },
  {
   "id": "016",
   "title": "ゲーム用の草束を数種類作る",
   "done_when": "小さな草束を繰り返しても単調になりにくく、根元と揺れる先端が区別できる",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v007で短草・長草・広葉の草株の3形状を実装。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage7_godot__grass_species_comparison.jpg",
     "m": "thumbs/m/stage7_godot__grass_species_comparison.jpg",
     "orig": "../development/checks/stage7_godot/grass_species_comparison.png",
     "anim": false,
     "name": "grass_species_comparison.png"
    },
    {
     "s": "thumbs/s/stage7_godot__06_clump_foot.jpg",
     "m": "thumbs/m/stage7_godot__06_clump_foot.jpg",
     "orig": "../development/checks/stage7_godot/06_clump_foot.png",
     "anim": false,
     "name": "06_clump_foot.png"
    }
   ]
  },
  {
   "id": "017",
   "title": "草の配置を区画ごとに作る",
   "done_when": "密度・種類・乱数の種を指定でき、小道・切り株・幹の上に意図しない草が生えない",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v007で種類指定・混合、密度とseed、除外範囲、境界の密度減衰を実装。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE6.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage7_godot__03_mixed_foot.jpg",
     "m": "thumbs/m/stage7_godot__03_mixed_foot.jpg",
     "orig": "../development/checks/stage7_godot/03_mixed_foot.png",
     "anim": false,
     "name": "03_mixed_foot.png"
    },
    {
     "s": "thumbs/s/stage7_godot__08_mixed_overview.jpg",
     "m": "thumbs/m/stage7_godot__08_mixed_overview.jpg",
     "orig": "../development/checks/stage7_godot/08_mixed_overview.png",
     "anim": false,
     "name": "08_mixed_overview.png"
    }
   ]
  },
  {
   "id": "018",
   "title": "地面を移行し、簡単な当たり判定を作る",
   "done_when": "足元の起伏と見た目が大きく食い違わず、蝉やカメラ用の接地位置を取得できる",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage2_godot__01_base.jpg",
     "m": "thumbs/m/stage2_godot__01_base.jpg",
     "orig": "../development/checks/stage2_godot/01_base.png",
     "anim": false,
     "name": "01_base.png"
    }
   ]
  },
  {
   "id": "019",
   "title": "切り株・小石・花をゲーム素材にする",
   "done_when": "色・縮尺・接地が揃い、部品の差し替えができる。既存素材をまず再利用する",
   "section": "B",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage9_godot__grass_new_noon.jpg",
     "m": "thumbs/m/stage9_godot__grass_new_noon.jpg",
     "orig": "../development/checks/stage9_godot/grass_new_noon.png",
     "anim": false,
     "name": "grass_new_noon.png"
    }
   ]
  },
  {
   "id": "020",
   "title": "木と小物を再利用できる部品にする",
   "done_when": "木1本／切り株1個を配置しても材質や衝突設定が欠けず、元モデル再出力後も設定を保てる",
   "section": "B",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v016で木の定義・配置・個別効果・幹足場を部品化。クスノキ3本と別名パーツ定義で検証。切り株等の小物は未部品化のため部分完了。",
   "remaining": "切り株などの小物の部品化",
   "remaining_source": "OBSERVATION_STAGE16.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE16.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE16.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage16_godot__three_noon.jpg",
     "m": "thumbs/m/stage16_godot__three_noon.jpg",
     "orig": "../development/checks/stage16_godot/three_noon.png",
     "anim": false,
     "name": "three_noon.png"
    },
    {
     "s": "thumbs/s/stage16_godot__three_evening.jpg",
     "m": "thumbs/m/stage16_godot__three_evening.jpg",
     "orig": "../development/checks/stage16_godot/three_evening.png",
     "anim": false,
     "name": "three_evening.png"
    }
   ]
  },
  {
   "id": "021",
   "title": "観察用のシーンを別に作る",
   "done_when": "既存の動作ビューアを保ち、環境付き試作を独立して起動できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/godot_observation_v001__closeup.jpg",
     "m": "thumbs/m/godot_observation_v001__closeup.jpg",
     "orig": "../development/checks/godot_observation_v001/closeup.png",
     "anim": false,
     "name": "closeup.png"
    }
   ]
  },
  {
   "id": "022",
   "title": "エディタで配置を見えるようにする",
   "done_when": "地面・光・カメラ・蝉を実行前に選択して確認できる。必要な部分を現在のmain.gdから切り出す",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": []
  },
  {
   "id": "023",
   "title": "地面・切り株・蝉を一緒に置く",
   "done_when": "Aの小さな素材セットを表示でき、蝉の7動作も従来どおり確認できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/godot_observation_v001__state_Idle.jpg",
     "m": "thumbs/m/godot_observation_v001__state_Idle.jpg",
     "orig": "../development/checks/godot_observation_v001/state_Idle.png",
     "anim": false,
     "name": "state_Idle.png"
    }
   ]
  },
  {
   "id": "024",
   "title": "大木を1本追加する",
   "done_when": "幹・葉・根元を全景と見上げで確認でき、距離や影の設定で途中から消えない",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage2_godot__03_game_tree.jpg",
     "m": "thumbs/m/stage2_godot__03_game_tree.jpg",
     "orig": "../development/checks/stage2_godot/03_game_tree.png",
     "anim": false,
     "name": "03_game_tree.png"
    }
   ]
  },
  {
   "id": "025",
   "title": "草の試験区画を追加する",
   "done_when": "草なし／ありを同じカメラ条件で比較し、まず小面積で動作を確認できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage7_godot__01_legacy_foot.jpg",
     "m": "thumbs/m/stage7_godot__01_legacy_foot.jpg",
     "orig": "../development/checks/stage7_godot/01_legacy_foot.png",
     "anim": false,
     "name": "01_legacy_foot.png"
    }
   ]
  },
  {
   "id": "026",
   "title": "蝉の止まり場所を3種類用意する",
   "done_when": "切り株・幹・地面の目印に位置と向きを設定し、蝉を直接操作せず配置できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "033の注視点を配置位置へ合わせる処理を先に（120案の計画メモ）"
   ],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__perch_trunk.jpg",
     "m": "thumbs/m/stage3_godot__perch_trunk.jpg",
     "orig": "../development/checks/stage3_godot/perch_trunk.png",
     "anim": false,
     "name": "perch_trunk.png"
    },
    {
     "s": "thumbs/s/stage3_godot__perch_stump.jpg",
     "m": "thumbs/m/stage3_godot__perch_stump.jpg",
     "orig": "../development/checks/stage3_godot/perch_stump.png",
     "anim": false,
     "name": "perch_stump.png"
    },
    {
     "s": "thumbs/s/stage3_godot__perch_ground.jpg",
     "m": "thumbs/m/stage3_godot__perch_ground.jpg",
     "orig": "../development/checks/stage3_godot/perch_ground.png",
     "anim": false,
     "name": "perch_ground.png"
    }
   ]
  },
  {
   "id": "027",
   "title": "足場の向きと蝉の姿勢を合わせる",
   "done_when": "幹の側面でも向きが合い、足・腹が大きく浮く／埋まる状態を避けられる",
   "section": "C",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "地面・切り株・幹の3足場で、接触点と法線から配置。幹では頭が上・背中が外",
   "remaining": "6本の脚を表面へ個別に合わせる仕組み（IK）。幹での浮き・めり込みの確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__contact_trunk.jpg",
     "m": "thumbs/m/stages17_21__contact_trunk.jpg",
     "orig": "../development/checks/stages17_21/contact_trunk.png",
     "anim": false,
     "name": "contact_trunk.png"
    },
    {
     "s": "thumbs/s/stages17_21__contact_trunk_before.jpg",
     "m": "thumbs/m/stages17_21__contact_trunk_before.jpg",
     "orig": "../development/checks/stages17_21/contact_trunk_before.png",
     "anim": false,
     "name": "contact_trunk_before.png"
    }
   ]
  },
  {
   "id": "028",
   "title": "配置を調整用の設定にする",
   "done_when": "木・切り株・蝉の位置をスクリプトの数値を探し回らず変更できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": []
  },
  {
   "id": "029",
   "title": "観察と動作点検を切り替える",
   "done_when": "景色を見る画面では点検ボタンを隠し、必要時に7動作や状態情報を表示できる",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__organized_ui.jpg",
     "m": "thumbs/m/stages17_21__organized_ui.jpg",
     "orig": "../development/checks/stages17_21/organized_ui.png",
     "anim": false,
     "name": "organized_ui.png"
    }
   ]
  },
  {
   "id": "030",
   "title": "環境付き観察試作v001をまとめる",
   "done_when": "地面・大木・草区画・蝉が一緒に動き、起動方法・画像・計測結果・既知の問題が残る",
   "section": "C",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage2_godot__04_tree_and_grass.jpg",
     "m": "thumbs/m/stage2_godot__04_tree_and_grass.jpg",
     "orig": "../development/checks/stage2_godot/04_tree_and_grass.png",
     "anim": false,
     "name": "04_tree_and_grass.png"
    }
   ]
  },
  {
   "id": "031",
   "title": "全景・接写・見上げの視点を作る",
   "done_when": "Blenderの3視点に対応する位置へ、ボタンまたはキーで移れる",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "見上げの確認は木を入れてから（024）"
   ],
   "records": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage2_godot__06_upward.jpg",
     "m": "thumbs/m/stage2_godot__06_upward.jpg",
     "orig": "../development/checks/stage2_godot/06_upward.png",
     "anim": false,
     "name": "06_upward.png"
    },
    {
     "s": "thumbs/s/stage2_godot__05_closeup.jpg",
     "m": "thumbs/m/stage2_godot__05_closeup.jpg",
     "orig": "../development/checks/stage2_godot/05_closeup.png",
     "anim": false,
     "name": "05_closeup.png"
    }
   ]
  },
  {
   "id": "032",
   "title": "視点を滑らかに切り替える",
   "done_when": "近景と遠景の移動が急に跳ばず、即時切替にも設定できる",
   "section": "D",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "033",
   "title": "移動する蝉へ注視点を追従させる",
   "done_when": "原点以外へ蝉を置いても、体の中心を見失わず追える",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__flight_midpoint.jpg",
     "m": "thumbs/m/stage3_godot__flight_midpoint.jpg",
     "orig": "../development/checks/stage3_godot/flight_midpoint.png",
     "anim": false,
     "name": "flight_midpoint.png"
    }
   ]
  },
  {
   "id": "034",
   "title": "全景と接写で表示範囲を調整する",
   "done_when": "36mの草原と数cmの蝉をそれぞれ見られ、近くの翅や遠い木が欠けない",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md",
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage2_godot__05_closeup.jpg",
     "m": "thumbs/m/stage2_godot__05_closeup.jpg",
     "orig": "../development/checks/stage2_godot/05_closeup.png",
     "anim": false,
     "name": "05_closeup.png"
    }
   ]
  },
  {
   "id": "035",
   "title": "観察カメラの地面・幹抜けを防ぐ",
   "done_when": "観察モードでは地中へ潜らず、点検モードでは従来の腹側確認ができる",
   "section": "D",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "地面の高さ制限と、半径2cmの球で幹・床を止める処理",
   "remaining": "登録視点への切替は例外のため、全配置での衝突は未解決。点検モードの腹側確認との両立は未確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md",
    "OBSERVATION_STAGE1.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE1.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage10_godot__upward_near.jpg",
     "m": "thumbs/m/stage10_godot__upward_near.jpg",
     "orig": "../development/checks/stage10_godot/upward_near.png",
     "anim": false,
     "name": "upward_near.png"
    }
   ]
  },
  {
   "id": "036",
   "title": "周囲を見渡す自由観察を追加する",
   "done_when": "蝉を動かさず、限定した範囲で視点だけ移動できる",
   "section": "D",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "037",
   "title": "「蝉に戻る」を作る",
   "done_when": "視点を遠くへ動かしても一操作で蝉の接写へ戻れる",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": []
  },
  {
   "id": "038",
   "title": "視点のしおりを保存する",
   "done_when": "気に入った位置を少数登録し、再起動後も呼び出せる",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE5.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage5_godot__bookmarks_ui.jpg",
     "m": "thumbs/m/stage5_godot__bookmarks_ui.jpg",
     "orig": "../development/checks/stage5_godot/bookmarks_ui.png",
     "anim": false,
     "name": "bookmarks_ui.png"
    }
   ]
  },
  {
   "id": "039",
   "title": "景色用の撮影モードを作る",
   "done_when": "UIを隠して画像を保存でき、保存先を示し、以前の画像を上書きしない",
   "section": "D",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE4.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage4_godot__trunk_ui_free.jpg",
     "m": "thumbs/m/stage4_godot__trunk_ui_free.jpg",
     "orig": "../development/checks/stage4_godot/trunk_ui_free.png",
     "anim": false,
     "name": "trunk_ui_free.png"
    }
   ]
  },
  {
   "id": "040",
   "title": "新しい視点操作も入力機器間で確認する",
   "done_when": "マウスとMacトラックパッドで切替・移動・解除が一致し、既存ドラッグ診断にも通る",
   "section": "D",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "第4段階でマウス／トラックパッド入力の模擬確認13項目（範囲は未確認（案ごとの範囲の記録なし））",
   "remaining": "実機のマウスとトラックパッドでの一致の確認は未確認",
   "remaining_source": "OBSERVATION_STAGE4.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": []
  },
  {
   "id": "041",
   "title": "動作の名前と再生規則をデータ化する",
   "done_when": "7動作の秒数・繰り返し・次の状態・音を1か所で確認できる",
   "section": "E",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "未確認（案ごとの範囲の記録なし）",
   "remaining": "7動作の秒数・繰り返し・次の状態・音を1か所で見る表があるかは未確認。音は保留中",
   "remaining_source": "PROGRESS.json（第3段階で一部に追加）",
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の部分は音の再開待ち"
   ],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/viewer_baseline_v001__2_Sing.jpg",
     "m": "thumbs/m/viewer_baseline_v001__2_Sing.jpg",
     "orig": "../development/checks/viewer_baseline_v001/2_Sing.png",
     "anim": false,
     "name": "2_Sing.png"
    }
   ]
  },
  {
   "id": "042",
   "title": "繰り返しと一回動作を分ける",
   "done_when": "鳴く／待つは必要に応じて継続し、落下等は終了後の状態へ進む。点検用の反復も残す",
   "section": "E",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/viewer_baseline_v001__6_Final.jpg",
     "m": "thumbs/m/viewer_baseline_v001__6_Final.jpg",
     "orig": "../development/checks/viewer_baseline_v001/6_Final.png",
     "anim": false,
     "name": "6_Final.png"
    }
   ]
  },
  {
   "id": "043",
   "title": "状態間のつなぎを整える",
   "done_when": "とまる→鳴く、飛ぶ→とまる等で体や脚が大きく飛ばず、接地が崩れない",
   "section": "E",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "飛行→到着姿勢→Idle、落下→OnBack のつなぎ",
   "remaining": "とまる→鳴く など他の組み合わせで体や脚が飛ばないかは未確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__contact_ground.jpg",
     "m": "thumbs/m/stages17_21__contact_ground.jpg",
     "orig": "../development/checks/stages17_21/contact_ground.png",
     "anim": false,
     "name": "contact_ground.png"
    }
   ]
  },
  {
   "id": "044",
   "title": "短い飛行経路を作る",
   "done_when": "2つの目印間を体ごと移動し、向きと羽ばたきが対応する",
   "section": "E",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/viewer_baseline_v001__3_Fly.jpg",
     "m": "thumbs/m/viewer_baseline_v001__3_Fly.jpg",
     "orig": "../development/checks/viewer_baseline_v001/3_Fly.png",
     "anim": false,
     "name": "3_Fly.png"
    }
   ]
  },
  {
   "id": "045",
   "title": "飛び立ちと着地をつなぐ",
   "done_when": "地面／幹から出発し、到着先で速度が落ちて足場の姿勢へ移れる",
   "section": "E",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__flight_landed.jpg",
     "m": "thumbs/m/stage3_godot__flight_landed.jpg",
     "orig": "../development/checks/stage3_godot/flight_landed.png",
     "anim": false,
     "name": "flight_landed.png"
    }
   ]
  },
  {
   "id": "046",
   "title": "落下を実際の移動にする",
   "done_when": "高さが減り、地面で止まって仰向けへつながる。単に7cm浮く表示から進める",
   "section": "E",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__fall_midpoint.jpg",
     "m": "thumbs/m/stage3_godot__fall_midpoint.jpg",
     "orig": "../development/checks/stage3_godot/fall_midpoint.png",
     "anim": false,
     "name": "fall_midpoint.png"
    }
   ]
  },
  {
   "id": "047",
   "title": "仰向けとセミファイナルの遷移を作る",
   "done_when": "決めた試験条件でOnBack→Final→落ち着く動作を確認でき、連続発火しない",
   "section": "E",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "落下後にOnBackへ移る",
   "remaining": "Finalの後に自動で次の状態へ進む演出（未実装と記録）。連続発火しないかは未確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__fall_onback.jpg",
     "m": "thumbs/m/stage3_godot__fall_onback.jpg",
     "orig": "../development/checks/stage3_godot/fall_onback.png",
     "anim": false,
     "name": "fall_onback.png"
    },
    {
     "s": "thumbs/s/stage3_godot__final.jpg",
     "m": "thumbs/m/stage3_godot__final.jpg",
     "orig": "../development/checks/stage3_godot/final.png",
     "anim": false,
     "name": "final.png"
    }
   ]
  },
  {
   "id": "048",
   "title": "小さなしぐさの間隔を変える",
   "done_when": "触角・脚・腹の既存動作を壊さず、同じ短周期の繰り返し感を弱める。再現用の固定乱数も使える",
   "section": "E",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v019でIdleの速度だけを共通の経過時間からゆっくり変え、待機のしぐさの間隔を変化。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE19.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__watch_030.jpg",
     "m": "thumbs/m/stages17_21__watch_030.jpg",
     "orig": "../development/checks/stages17_21/watch_030.png",
     "anim": false,
     "name": "watch_030.png"
    }
   ]
  },
  {
   "id": "049",
   "title": "全動作の接地を点検する",
   "done_when": "切り株・地面・幹で脚・腹・翅の干渉を記録し、必要箇所だけ補正する",
   "section": "E",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v019でIdle/Singの近接した足先を最大20度・4mm以内で補正。空中・全ポーズ・全脚IKは未対応。",
   "remaining": "空中・全ポーズ・全脚のIK",
   "remaining_source": "PROGRESS.json の scope_notes",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md",
    "OBSERVATION_STAGE19.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__contact_stump.jpg",
     "m": "thumbs/m/stages17_21__contact_stump.jpg",
     "orig": "../development/checks/stages17_21/contact_stump.png",
     "anim": false,
     "name": "contact_stump.png"
    },
    {
     "s": "thumbs/s/stages17_21__contact_stump_before.jpg",
     "m": "thumbs/m/stages17_21__contact_stump_before.jpg",
     "orig": "../development/checks/stages17_21/contact_stump_before.png",
     "anim": false,
     "name": "contact_stump_before.png"
    }
   ]
  },
  {
   "id": "050",
   "title": "動作の診断表示を追加する",
   "done_when": "現在の状態・再生秒数・次の遷移・足場を見られ、一時停止とコマ送りで確認できる",
   "section": "E",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "未確認（案ごとの範囲の記録なし）",
   "remaining": "未確認",
   "remaining_source": "PROGRESS.json（第3段階で一部に追加）",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage3_godot__perch_ground.jpg",
     "m": "thumbs/m/stage3_godot__perch_ground.jpg",
     "orig": "../development/checks/stage3_godot/perch_ground.png",
     "anim": false,
     "name": "perch_ground.png"
    }
   ]
  },
  {
   "id": "051",
   "title": "音源の割当表と素材情報を作る",
   "done_when": "鳴き声・短い反応音・風・葉擦れについて、使用素材、出典、利用条件、未入手を区別できる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の再開を持ち主が依頼すること（docs/audio/README.md）"
   ],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "052",
   "title": "蝉の音に位置と距離を持たせる",
   "done_when": "接写と全景で音量・左右の聞こえ方が変わり、カメラを回して確かめられる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の再開を持ち主が依頼すること（docs/audio/README.md）"
   ],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "053",
   "title": "鳴き声を自然に繰り返す",
   "done_when": "ループの継ぎ目で大きく途切れず、始まりと終わりに短い音量変化を付けられる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の再開を持ち主が依頼すること（docs/audio/README.md）"
   ],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "054",
   "title": "SingとFinalの音を分ける",
   "done_when": "それぞれ別素材・別音量・別の再生タイミングを指定できる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "055",
   "title": "風と葉擦れを接続する",
   "done_when": "風の強さに応じて変わり、常に同じ大きさで鳴り続けない",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "056",
   "title": "遠くの環境音を試す",
   "done_when": "主役の蝉と背景の鳴き声を分け、音の数や範囲を調整できる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "057",
   "title": "再生状態と音を同期する",
   "done_when": "一時停止・状態変更・シーン切替で音が置き去りにならない",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "058",
   "title": "音量を用途別に調整する",
   "done_when": "全体・蝉・環境の音量を別々に変えられ、無音にもできる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "059",
   "title": "視点移動時の音の変化を整える",
   "done_when": "全景→接写で急激な音量ジャンプが起きず、短い反応音にも上限を設ける",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "060",
   "title": "音の点検用場面を用意する",
   "done_when": "近い／遠い／無音／欠損素材／ループ／停止を順に確認し、結果を記録できる",
   "section": "F",
   "status": "hold",
   "status_source": "hub_settings.json の保留：鳴き声の導入は持ち主の依頼で保留（PROGRESS.json の audio_status）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "061",
   "title": "昼と夕方の照明を比較できるようにする",
   "done_when": "同じ配置で2つの光を切り替え、どちらでも蝉の形を読める",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE6.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE6.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage6_godot__light_comparison.jpg",
     "m": "thumbs/m/stage6_godot__light_comparison.jpg",
     "orig": "../development/checks/stage6_godot/light_comparison.png",
     "anim": false,
     "name": "light_comparison.png"
    },
    {
     "s": "thumbs/s/stage6_godot__overview_evening.jpg",
     "m": "thumbs/m/stage6_godot__overview_evening.jpg",
     "orig": "../development/checks/stage6_godot/overview_evening.png",
     "anim": false,
     "name": "overview_evening.png"
    }
   ]
  },
  {
   "id": "062",
   "title": "風向き・強さの共通設定を作る",
   "done_when": "草・葉・環境音が同じ値を参照し、無風に戻せる",
   "section": "G",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "草・枝・葉が同じ風の強さ・向き・時計を参照し、無風と停止を確認。環境音は相談待ちで未導入。",
   "remaining": "環境音を同じ風の値につなぐこと（音は保留中）",
   "remaining_source": "PROGRESS.json の scope_notes",
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "環境音の部分は音の再開待ち"
   ],
   "records": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE11.md",
    "OBSERVATION_STAGE13.md",
    "OBSERVATION_STAGE15.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md",
    "OBSERVATION_STAGE11.md",
    "OBSERVATION_STAGE13.md",
    "OBSERVATION_STAGE15.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage11_godot__overview_wind_on.jpg",
     "m": "thumbs/m/stage11_godot__overview_wind_on.jpg",
     "orig": "../development/checks/stage11_godot/overview_wind_on.png",
     "anim": false,
     "name": "overview_wind_on.png"
    }
   ]
  },
  {
   "id": "063",
   "title": "Godotで草の先端を揺らす",
   "done_when": "根元を固定し、位置ごとに少し位相が違う揺れが出る",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage15_godot__grass_peak.jpg",
     "m": "thumbs/m/stage15_godot__grass_peak.jpg",
     "orig": "../development/checks/stage15_godot/grass_peak.png",
     "anim": false,
     "name": "grass_peak.png"
    }
   ]
  },
  {
   "id": "064",
   "title": "葉と細枝を控えめに揺らす",
   "done_when": "太い幹の根元は動かず、先端ほど風へ反応する",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "太い幹を固定し、細枝・葉に近さと葉先の重みを付け、草と共通の風で描画。近/簡略の根元・先端重みが全枚数で一致。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE11.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE11.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage11_godot__wind_preview.jpg",
     "m": "thumbs/m/stage11_godot__wind_preview.jpg",
     "orig": "../development/checks/stage11_godot/wind_preview.gif",
     "anim": true,
     "name": "wind_preview.gif"
    },
    {
     "s": "thumbs/s/stage11_godot__wind_near.jpg",
     "m": "thumbs/m/stage11_godot__wind_near.jpg",
     "orig": "../development/checks/stage11_godot/wind_near.png",
     "anim": false,
     "name": "wind_near.png"
    }
   ]
  },
  {
   "id": "065",
   "title": "短い風の波を作る",
   "done_when": "弱風から少し強い風へ滑らかに移り、草・葉・音の反応が揃う",
   "section": "G",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v015で共通時計の7秒の波を24秒ごとに加え、草・枝葉・落ち葉の風量を共通化。手動・停止再開・無風・基準値保存を確認。音の反応は未導入のため部分完了。",
   "remaining": "音の反応（音は保留中）",
   "remaining_source": "PROGRESS.json の scope_notes",
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の反応は音の再開待ち"
   ],
   "records": [
    "OBSERVATION_STAGE15.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE15.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage15_godot__gust_preview.jpg",
     "m": "thumbs/m/stage15_godot__gust_preview.jpg",
     "orig": "../development/checks/stage15_godot/gust_preview.gif",
     "anim": true,
     "name": "gust_preview.gif"
    },
    {
     "s": "thumbs/s/stage15_godot__grass_comparison.jpg",
     "m": "thumbs/m/stage15_godot__grass_comparison.jpg",
     "orig": "../development/checks/stage15_godot/grass_comparison.png",
     "anim": false,
     "name": "grass_comparison.png"
    }
   ]
  },
  {
   "id": "066",
   "title": "木陰と日なたの見え方を整える",
   "done_when": "幹の下でも蝉が真っ黒にならず、葉の影が草原の距離でも適切に見える",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v013で65mの影範囲を維持し、実カメラ距離に応じて接写の影分割/biasを連続調整。昼夕・6視点の比較。全景は昼夕とも従来と画素一致。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE6.md",
    "OBSERVATION_STAGE13.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE6.md",
    "OBSERVATION_STAGE13.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage13_godot__overview_noon_tuned.jpg",
     "m": "thumbs/m/stage13_godot__overview_noon_tuned.jpg",
     "orig": "../development/checks/stage13_godot/overview_noon_tuned.png",
     "anim": false,
     "name": "overview_noon_tuned.png"
    },
    {
     "s": "thumbs/s/stage13_godot__trunk_shadow_comparison.jpg",
     "m": "thumbs/m/stage13_godot__trunk_shadow_comparison.jpg",
     "orig": "../development/checks/stage13_godot/trunk_shadow_comparison.png",
     "anim": false,
     "name": "trunk_shadow_comparison.png"
    }
   ]
  },
  {
   "id": "067",
   "title": "草と土の境界をなじませる",
   "done_when": "道の端に隙間・一直線の草壁・浮いた草が目立たない",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v007の密度・形状・風の減衰に加え、v009で土から草への色の遷移と地面の渦模様を修正。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE7.md",
    "OBSERVATION_STAGE9.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage9_godot__new_ground_comparison.jpg",
     "m": "thumbs/m/stage9_godot__new_ground_comparison.jpg",
     "orig": "../development/checks/stage9_godot/new_ground_comparison.png",
     "anim": false,
     "name": "new_ground_comparison.png"
    },
    {
     "s": "thumbs/s/stage9_godot__grass_new_noon.jpg",
     "m": "thumbs/m/stage9_godot__grass_new_noon.jpg",
     "orig": "../development/checks/stage9_godot/grass_new_noon.png",
     "anim": false,
     "name": "grass_new_noon.png"
    }
   ]
  },
  {
   "id": "068",
   "title": "蝉の翅に控えめなまだらを試す",
   "done_when": "不透明の茶色・翅脈を残した比較版を作り、資料写真をそのままゲーム画像に貼らない",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v023で翅の膜・色面6surfaceに写真を使わない局所座標のまだら模様。翅脈4surfaceと原本形状を維持し比較。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE23.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages22_26__wing_pattern.jpg",
     "m": "thumbs/m/stages22_26__wing_pattern.jpg",
     "orig": "../development/checks/stages22_26/wing_pattern.png",
     "anim": false,
     "name": "wing_pattern.png"
    },
    {
     "s": "thumbs/s/stages22_26__wing_plain.jpg",
     "m": "thumbs/m/stages22_26__wing_plain.jpg",
     "orig": "../development/checks/stages22_26/wing_plain.png",
     "anim": false,
     "name": "wing_plain.png"
    }
   ]
  },
  {
   "id": "069",
   "title": "切り株の接写表現を整える",
   "done_when": "年輪の太い立体線を自然な断面表現と比較し、蝉の形が主役として読みやすい",
   "section": "G",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v008で太い立体年輪を薄い平面帯へ変更し、蝉の同姿勢・同構図で昼夕の旧新比較を確認。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE8.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE8.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage8_godot__stump_new_noon.jpg",
     "m": "thumbs/m/stage8_godot__stump_new_noon.jpg",
     "orig": "../development/checks/stage8_godot/stump_new_noon.png",
     "anim": false,
     "name": "stump_new_noon.png"
    },
    {
     "s": "thumbs/s/stage8_godot__stump_legacy_noon.jpg",
     "m": "thumbs/m/stage8_godot__stump_legacy_noon.jpg",
     "orig": "../development/checks/stage8_godot/stump_legacy_noon.png",
     "anim": false,
     "name": "stump_legacy_noon.png"
    }
   ]
  },
  {
   "id": "070",
   "title": "見た目の設定をまとめる",
   "done_when": "光・空・影・草の色をプリセットで戻せ、変更前後の同一構図画像を残せる",
   "section": "G",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "光と背景色の2プリセット",
   "remaining": "草の色・影まで含めたプリセット。変更前後の同じ構図の画像は未確認",
   "remaining_source": "OBSERVATION_STAGE6.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE6.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE6.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage13_godot__ui.jpg",
     "m": "thumbs/m/stage13_godot__ui.jpg",
     "orig": "../development/checks/stage13_godot/ui.png",
     "anim": false,
     "name": "ui.png"
    }
   ]
  },
  {
   "id": "071",
   "title": "最小限の観察UIを作る",
   "done_when": "視点切替・停止・設定だけを邪魔にならない位置へ置き、必要時に隠せる",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage4_godot__compact_ui.jpg",
     "m": "thumbs/m/stage4_godot__compact_ui.jpg",
     "orig": "../development/checks/stage4_godot/compact_ui.png",
     "anim": false,
     "name": "compact_ui.png"
    }
   ]
  },
  {
   "id": "072",
   "title": "小さな蝉を選びやすくする",
   "done_when": "見た目の蝉を巨大化せず、適切な範囲で選択・接写へ移れる",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v017で蝉の小さなクリック範囲と遮蔽の確認、接写への移動。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE17.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage16_godot__trunk_0.jpg",
     "m": "thumbs/m/stage16_godot__trunk_0.jpg",
     "orig": "../development/checks/stage16_godot/trunk_0.png",
     "anim": false,
     "name": "trunk_0.png"
    }
   ]
  },
  {
   "id": "073",
   "title": "点検情報の表示を段階化する",
   "done_when": "通常表示、動作の説明、骨や状態名を見る開発表示を切り替えられる",
   "section": "H",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "普段は視点・停止・撮影・リセットだけを表示し、詳細欄を分けた",
   "remaining": "骨や状態名を見る開発表示を含めた切り替えは未確認",
   "remaining_source": "OBSERVATION_STAGE4.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage9_godot__ui.jpg",
     "m": "thumbs/m/stage9_godot__ui.jpg",
     "orig": "../development/checks/stage9_godot/ui.png",
     "anim": false,
     "name": "ui.png"
    }
   ]
  },
  {
   "id": "074",
   "title": "簡単な観察メモを作る",
   "done_when": "写真と「鳴いていた／飛んだ」等の記録を結び付けられる。生死の正解を自動で教える仕様にはまだしない",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v020で写真と短いメモ・状態を保存し、一覧から振り返る。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE20.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__journal_ui.jpg",
     "m": "thumbs/m/stages17_21__journal_ui.jpg",
     "orig": "../development/checks/stages17_21/journal_ui.png",
     "anim": false,
     "name": "journal_ui.png"
    }
   ]
  },
  {
   "id": "075",
   "title": "見つけた対象へ戻れるようにする",
   "done_when": "木・切り株・蝉など登録した目印を選び、観察位置へ移れる",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v049：主木・切り株・川辺・ひまわりの名前付き目印と自作視点の永続保存・削除。蝉の位置を変えずカメラのみ移動。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE49.md",
    "OBSERVATION_STAGE51.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE49.md",
    "OBSERVATION_STAGE51.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stages42_51__06_landmarks.jpg",
     "m": "thumbs/m/stages42_51__06_landmarks.jpg",
     "orig": "../development/checks/stages42_51/06_landmarks.png",
     "anim": false,
     "name": "06_landmarks.png"
    }
   ]
  },
  {
   "id": "076",
   "title": "世界全体の一時停止を作る",
   "done_when": "蝉・風・音の停止範囲が明確で、再開時に時間が飛ばない",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "導入済みの蝉移動・骨・草を停止。音は未導入。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage4_godot__compact_ui.jpg",
     "m": "thumbs/m/stage4_godot__compact_ui.jpg",
     "orig": "../development/checks/stage4_godot/compact_ui.png",
     "anim": false,
     "name": "compact_ui.png"
    }
   ]
  },
  {
   "id": "077",
   "title": "画面サイズと文字サイズに対応する",
   "done_when": "既存Retina対応を保ち、小さなウィンドウでも重要な操作が画面外へ出ない",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md",
    "OBSERVATION_STAGE22.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages22_26__ui_final__small_window.jpg",
     "m": "thumbs/m/stages22_26__ui_final__small_window.jpg",
     "orig": "../development/checks/stages22_26/ui_final/small_window.png",
     "anim": false,
     "name": "small_window.png"
    }
   ]
  },
  {
   "id": "078",
   "title": "設定の保存対象を広げる",
   "done_when": "既存の回転感度に、音量・画質・表示設定を追加し、既定値へ戻せる",
   "section": "H",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v022で画質・木の本数・草の種類、v023/024で翅の模様と草の距離表示を保存。音量は音導入保留で未対応。",
   "remaining": "音量の保存（音は保留中）",
   "remaining_source": "PROGRESS.json の scope_notes",
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音量の保存は音の再開待ち"
   ],
   "records": [
    "OBSERVATION_STAGE5.md",
    "OBSERVATION_STAGE6.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE5.md",
    "OBSERVATION_STAGE6.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stage16_godot__ui.jpg",
     "m": "thumbs/m/stage16_godot__ui.jpg",
     "orig": "../development/checks/stage16_godot/ui.png",
     "anim": false,
     "name": "ui.png"
    }
   ]
  },
  {
   "id": "079",
   "title": "撮影画像の履歴を見られるようにする",
   "done_when": "039で保存した画像を順番に見られ、画像がない場合も正常表示する",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v020以降に保存した最新200件の写真/メモを一覧表示。以前の写真の自動取込は未対応。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE20.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages27_30__native__records.jpg",
     "m": "thumbs/m/stages27_30__native__records.jpg",
     "orig": "../development/checks/stages27_30/native/records.png",
     "anim": false,
     "name": "records.png"
    }
   ]
  },
  {
   "id": "080",
   "title": "初期状態へ戻して観察をやり直せるようにする",
   "done_when": "視点・蝉・試作イベントをリセットでき、音や古い処理が重複しない",
   "section": "H",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage4_godot__reset_overview.jpg",
     "m": "thumbs/m/stage4_godot__reset_overview.jpg",
     "orig": "../development/checks/stage4_godot/reset_overview.png",
     "anim": false,
     "name": "reset_overview.png"
    }
   ]
  },
  {
   "id": "081",
   "title": "場面別の負荷計測を追加する",
   "done_when": "地面のみ／木あり／草あり／蝉接写で、解像度・レンダラー・平均と遅いフレームを記録できる",
   "section": "I",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stages17_21__quality_3_standard.jpg",
     "m": "thumbs/m/stages17_21__quality_3_standard.jpg",
     "orig": "../development/checks/stages17_21/quality_3_standard.png",
     "anim": false,
     "name": "quality_3_standard.png"
    }
   ]
  },
  {
   "id": "082",
   "title": "調整値の置き場所を整理する",
   "done_when": "草密度・描画距離・風・視点が名前付き設定で変えられ、初心者が触る値を区別できる",
   "section": "I",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "未確認（案ごとの範囲の記録なし）",
   "remaining": "未確認",
   "remaining_source": "PROGRESS.json（第17〜21段階で一部に追加）",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "083",
   "title": "草を区画単位でまとめて描く方式を比較する",
   "done_when": "小区画のMultiMesh等と現方式を同条件で比較し、速くなる範囲と見た目の差を記録できる",
   "section": "I",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "草区画の計測",
   "remaining": "MultiMeshなどとの同じ条件での比較は未確認",
   "remaining_source": "OBSERVATION_STAGE2.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE2.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE2.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stages22_26__grass_overview_full.jpg",
     "m": "thumbs/m/stages22_26__grass_overview_full.jpg",
     "orig": "../development/checks/stages22_26/grass_overview_full.png",
     "anim": false,
     "name": "grass_overview_full.png"
    }
   ]
  },
  {
   "id": "084",
   "title": "距離に応じて草を減らす",
   "done_when": "手前は保ち、遠い草の密度や形を変えても境界が急に見えない",
   "section": "I",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v024で10〜28mの距離表示。草の根を保ち、縮小とMultiMesh送出数の制限を組み合わせる。全景2055→891本、速度向上は未確認。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE24.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages22_26__grass_grass_lod.jpg",
     "m": "thumbs/m/stages22_26__grass_grass_lod.jpg",
     "orig": "../development/checks/stages22_26/grass_grass_lod.png",
     "anim": false,
     "name": "grass_grass_lod.png"
    },
    {
     "s": "thumbs/s/stages22_26__grass_grass_full.jpg",
     "m": "thumbs/m/stages22_26__grass_grass_full.jpg",
     "orig": "../development/checks/stages22_26/grass_grass_full.png",
     "anim": false,
     "name": "grass_grass_full.png"
    }
   ]
  },
  {
   "id": "085",
   "title": "画面外の区画を描かない構成を確認する",
   "done_when": "画面を反対へ向けた時の描画量が減り、草の揺れによる境界の欠けもない",
   "section": "I",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "086",
   "title": "影の設定を近景と遠景で調整する",
   "done_when": "蝉の足元の影と大木の影を維持しながら、不要な遠景の影を減らせる",
   "section": "I",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "087",
   "title": "画像と材質のメモリを見直す",
   "done_when": "接写に必要な解像度を保ち、似た材質の統合前後のメモリ・見た目を比較できる",
   "section": "I",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "088",
   "title": "画質を低・標準・高で切り替える",
   "done_when": "草密度・影・表示距離の組合せが変わり、設定の効果を実測できる",
   "section": "I",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "草密度・影距離の3画質、画質の永続保存、草の距離表示を実装。草の距離閾値は3画質共通で、速度向上の保証はしない。",
   "remaining": "設定の効果の実測（速度向上は保証していないと記録）",
   "remaining_source": "PROGRESS.json の scope_notes",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE18.md",
    "OBSERVATION_STAGE22.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__quality_1_high.jpg",
     "m": "thumbs/m/stages17_21__quality_1_high.jpg",
     "orig": "../development/checks/stages17_21/quality_1_high.png",
     "anim": false,
     "name": "quality_1_high.png"
    },
    {
     "s": "thumbs/s/stages17_21__quality_1_low.jpg",
     "m": "thumbs/m/stages17_21__quality_1_low.jpg",
     "orig": "../development/checks/stages17_21/quality_1_low.png",
     "anim": false,
     "name": "quality_1_low.png"
    }
   ]
  },
  {
   "id": "089",
   "title": "読み込み中と素材欠損を扱う",
   "done_when": "起動中の状態が分かり、欠けたモデルや動作の名前を説明して止まれる／代替表示できる",
   "section": "I",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v050：不足ファイルとSkeleton/Root/7動作を点検し、別スレッド読込と配置待ち表示。再試行と仮表示へ移れる。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE50.md",
    "OBSERVATION_STAGE51.md"
   ],
   "records_auto": [
    "OBSERVATION_STAGE50.md",
    "OBSERVATION_STAGE51.md"
   ],
   "media": [
    {
     "s": "thumbs/s/stages42_51__07_loading.jpg",
     "m": "thumbs/m/stages42_51__07_loading.jpg",
     "orig": "../development/checks/stages42_51/07_loading.png",
     "anim": false,
     "name": "07_loading.png"
    }
   ]
  },
  {
   "id": "090",
   "title": "一定時間動かして変化を測る",
   "done_when": "固定条件で数分動かし、処理時間・メモリの増加・音の重複等を確認できる",
   "section": "I",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE5.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__watch_end.jpg",
     "m": "thumbs/m/stages17_21__watch_end.jpg",
     "orig": "../development/checks/stages17_21/watch_end.png",
     "anim": false,
     "name": "watch_end.png"
    }
   ]
  },
  {
   "id": "091",
   "title": "モデルの必須構造を点検する",
   "done_when": "Skeleton・Root・7動作がない場合、配列参照のエラーだけで終わらず不足名が分かる",
   "section": "J",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": []
  },
  {
   "id": "092",
   "title": "動作の遷移を繰り返して確認する",
   "done_when": "状態の素早い切替でも飛行処理・音・姿勢が重複せず、停止／再開ができる",
   "section": "J",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "新しい配置・動作を指定すると古い移動を取り消す",
   "remaining": "音を含めた重複の確認（音は未接続）。素早い切替の繰り返し確認は未確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」・OBSERVATION_STAGE4.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [
    "音の重複確認は音の再開待ち"
   ],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/viewer_baseline_v001__5_OnBack.jpg",
     "m": "thumbs/m/viewer_baseline_v001__5_OnBack.jpg",
     "orig": "../development/checks/viewer_baseline_v001/5_OnBack.png",
     "anim": false,
     "name": "5_OnBack.png"
    }
   ]
  },
  {
   "id": "093",
   "title": "入力の取りこぼしを確認する",
   "done_when": "既存ドラッグ診断を新シーンへ広げ、UI上での解除・ズーム・視点切替を確認できる",
   "section": "J",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": []
  },
  {
   "id": "094",
   "title": "確認画像をまとめて残す",
   "done_when": "既存7動作に環境の3視点を追加し、版・設定・失敗した撮影を報告できる",
   "section": "J",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "第4段階で操作パネル・小窓などの確認画像（範囲は未確認（案ごとの範囲の記録なし））",
   "remaining": "環境3視点の追加と、失敗した撮影の報告は未確認",
   "remaining_source": "OBSERVATION_STAGE4.md",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE4.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage13_godot__stump_shadow_comparison.jpg",
     "m": "thumbs/m/stage13_godot__stump_shadow_comparison.jpg",
     "orig": "../development/checks/stage13_godot/stump_shadow_comparison.png",
     "anim": false,
     "name": "stump_shadow_comparison.png"
    }
   ]
  },
  {
   "id": "095",
   "title": "音源がない状態を確認する",
   "done_when": "音素材未配置でも観察を続けられ、開発画面では未入手と分かる",
   "section": "J",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "096",
   "title": "処理速度が変わっても時間を保つ",
   "done_when": "表示fpsを変えても飛行・風・動作の秒数が大きく変わらない",
   "section": "J",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "模擬の移動制御で30／60fpsの到着を確認（208条件）",
   "remaining": "風や動作の秒数がfpsで変わらないかの実機確認は未確認",
   "remaining_source": "OBSERVATION_STAGE3.md の「残り」",
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE3.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage11_godot__wind_time_comparison.jpg",
     "m": "thumbs/m/stage11_godot__wind_time_comparison.jpg",
     "orig": "../development/checks/stage11_godot/wind_time_comparison.png",
     "anim": false,
     "name": "wind_time_comparison.png"
    }
   ]
  },
  {
   "id": "097",
   "title": "保存設定の異常から復帰する",
   "done_when": "初回起動、設定の欠損・不正値・古い版で、適切な既定値へ戻れる",
   "section": "J",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE5.md"
   ],
   "records_auto": [],
   "media": []
  },
  {
   "id": "098",
   "title": "Mac用のローカル試作を出力する",
   "done_when": "エディタ外で起動し、モデル・音・設定保存が使えることを実機で確認する",
   "section": "J",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v026を公式macOSテンプレートからappへ書き出し、内部名を英数字に揃えてad-hoc署名・検証。LaunchServicesと実表示、写真/設定保存をこのMacで確認。公証と他Mac検証は未実施。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE22.md",
    "OBSERVATION_STAGE26.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages22_26__ui_final__watch_finished.jpg",
     "m": "thumbs/m/stages22_26__ui_final__watch_finished.jpg",
     "orig": "../development/checks/stages22_26/ui_final/watch_finished.png",
     "anim": false,
     "name": "watch_finished.png"
    }
   ]
  },
  {
   "id": "099",
   "title": "Windows向け出力を試す",
   "done_when": "設定と成果物を用意し、Windowsで確認できた項目と未確認項目を分ける。Macでの出力だけで動作確認済みにしない",
   "section": "J",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "100",
   "title": "各段階の引き継ぎ記録を作る",
   "done_when": "完了項目、変更ファイル、実行方法、確認画像、残った問題、次の候補を短く残す",
   "section": "J",
   "status": "todo",
   "status_source": "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "101",
   "title": "3分ほど見守るだけの場面",
   "done_when": "接写・鳴き声・小さな変化で時間を過ごせる。「操作が少なくても見ていたいか」を確かめる",
   "section": "K",
   "status": "review",
   "status_source": "PROGRESS.json の experiments（prototype_tested・採用は未決定）",
   "scope": "3分の見守りを実時間で完走。音なし、面白さの判断は持ち主が試してから。",
   "remaining": null,
   "remaining_source": null,
   "adoption": "未決定",
   "stage": 21,
   "prerequisites": [
    "遊びの採否は持ち主が試してから決める"
   ],
   "records": [
    "OBSERVATION_STAGE21.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages17_21__watch_150.jpg",
     "m": "thumbs/m/stages17_21__watch_150.jpg",
     "orig": "../development/checks/stages17_21/watch_150.png",
     "anim": false,
     "name": "watch_150.png"
    },
    {
     "s": "thumbs/s/stages17_21__watch_end.jpg",
     "m": "thumbs/m/stages17_21__watch_end.jpg",
     "orig": "../development/checks/stages17_21/watch_end.png",
     "anim": false,
     "name": "watch_end.png"
    }
   ]
  },
  {
   "id": "102",
   "title": "距離に反応する蝉",
   "done_when": "視点が近づくと鳴き止む／離れると再開する比較版。「近づき方を考えたくなるか」を見る",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "103",
   "title": "鳴き声を手がかりに探す",
   "done_when": "姿を常に指示せず、音と視点移動で蝉を見つける短い場面を作る",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "104",
   "title": "日陰を通じて関わる",
   "done_when": "限られた範囲の影を変え、設定した蝉の反応を比べる。反応はゲーム仮説として扱う",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "105",
   "title": "風を通じて関わる",
   "done_when": "風向き・強さだけを変え、草や葉と蝉の反応を見る。何が変わったか伝わるかを測る",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "106",
   "title": "仰向けの蝉を観察する",
   "done_when": "しぐさを見て判断する場面を作る。「クイズ」か「見守る体験」かは比較後に決める",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "107",
   "title": "戻る足場をそっと用意する",
   "done_when": "枝などの足場を置く行為を1つだけ試し、蝉が自ら移る演出を確認する。救済を本編の目的にはまだ決めない",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "108",
   "title": "一枚の写真を持ち帰る",
   "done_when": "点数なしで構図を選び、観察の終わりに選んだ写真を残す",
   "section": "K",
   "status": "review",
   "status_source": "PROGRESS.json の experiments（prototype_tested・採用は未決定）",
   "scope": "v025の1枚選択・再読込に加え、v030のタイトルと終了画面で同じ写真とメモを表示。点数・自動選定なし。",
   "remaining": null,
   "remaining_source": null,
   "adoption": "未決定",
   "stage": 25,
   "prerequisites": [
    "遊びの採否は持ち主が試してから決める"
   ],
   "records": [
    "OBSERVATION_STAGE25.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages22_26__ui_final__keepsake_ui.jpg",
     "m": "thumbs/m/stages22_26__ui_final__keepsake_ui.jpg",
     "orig": "../development/checks/stages22_26/ui_final/keepsake_ui.png",
     "anim": false,
     "name": "keepsake_ui.png"
    },
    {
     "s": "thumbs/s/stages27_30__native__memory.jpg",
     "m": "thumbs/m/stages27_30__native__memory.jpg",
     "orig": "../development/checks/stages27_30/native/memory.png",
     "anim": false,
     "name": "memory.png"
    }
   ]
  },
  {
   "id": "109",
   "title": "さっきとの違いを見つける",
   "done_when": "少し時間が進んだ同じ場所を比べ、鳴き声・姿勢・光の変化へ気づけるかを見る",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "110",
   "title": "短い一日の終わりを体験する",
   "done_when": "開始・小さな変化・終わりまでを数分でつなぎ、余韻の方向を比べる。結末は差し替え可能にする",
   "section": "K",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "111",
   "title": "地面の小物セット",
   "done_when": "枯れ葉・小枝・小石を少数作り、木の根元と道端へ偏りを付けて配置できる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v027で枯れ葉・小枝・小石を各2種類。根元と道端の6か所へ80個、seed固定、地面レイで配置。6MultiMesh、衝突追加なし。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE27.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages27_30__native__litter_on.jpg",
     "m": "thumbs/m/stages27_30__native__litter_on.jpg",
     "orig": "../development/checks/stages27_30/native/litter_on.png",
     "anim": false,
     "name": "litter_on.png"
    },
    {
     "s": "thumbs/s/stages27_30__native__litter_off.jpg",
     "m": "thumbs/m/stages27_30__native__litter_off.jpg",
     "orig": "../development/checks/stages27_30/native/litter_off.png",
     "anim": false,
     "name": "litter_off.png"
    }
   ]
  },
  {
   "id": "112",
   "title": "蝉の抜け殻",
   "done_when": "幹か葉の裏に1つ置き、生体との大きさ・色の違いが伝わる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v028で体長30mm・6脚・背中の開口・腹節の自作抜け殻を主木へ配置し、生体と比較。種の識別用の微細形状は省略。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE28.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages27_30__native__exuvia.jpg",
     "m": "thumbs/m/stages27_30__native__exuvia.jpg",
     "orig": "../development/checks/stages27_30/native/exuvia.png",
     "anim": false,
     "name": "exuvia.png"
    },
    {
     "s": "thumbs/s/stages27_30__native__shell_and_cicada.jpg",
     "m": "thumbs/m/stages27_30__native__shell_and_cicada.jpg",
     "orig": "../development/checks/stages27_30/native/shell_and_cicada.png",
     "anim": false,
     "name": "shell_and_cicada.png"
    }
   ]
  },
  {
   "id": "113",
   "title": "幹の接写区画を作り込む",
   "done_when": "蝉がとまる狭い範囲だけ樹皮・くぼみ・小さな苔を整え、全体を重くせず見応えを足せる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v042：実際の幹の足場周囲へ局所的な苔64片と暗い薄片。原本樹皮を彫らず、近距離だけ表示。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__02_moss.jpg",
     "m": "thumbs/m/stages42_51__02_moss.jpg",
     "orig": "../development/checks/stages42_51/02_moss.png",
     "anim": false,
     "name": "02_moss.png"
    }
   ]
  },
  {
   "id": "114",
   "title": "雨上がりの比較版",
   "done_when": "同じ場面で濡れた土・小さな水たまり・控えめな滴を試し、乾いた夏との印象を比較できる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v043：濡れ土4、水たまり3、滴6の雨上がり比較。停止時計を共有。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__02_rain.jpg",
     "m": "thumbs/m/stages42_51__02_rain.jpg",
     "orig": "../development/checks/stages42_51/02_rain.png",
     "anim": false,
     "name": "02_rain.png"
    }
   ]
  },
  {
   "id": "115",
   "title": "木漏れ日が移る時間の表現",
   "done_when": "数分で光の位置が緩やかに変わり、同じ場所にいる時間を感じられる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v029で既存の太陽光1灯を最大1.25/5度・12分周期で往復。Space/OFF/Rと昼夕の見守りに連動。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [
    "OBSERVATION_STAGE29.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages27_30__native__shade_000.jpg",
     "m": "thumbs/m/stages27_30__native__shade_000.jpg",
     "orig": "../development/checks/stages27_30/native/shade_000.png",
     "anim": false,
     "name": "shade_000.png"
    },
    {
     "s": "thumbs/s/stages27_30__native__shade_180.jpg",
     "m": "thumbs/m/stages27_30__native__shade_180.jpg",
     "orig": "../development/checks/stages27_30/native/shade_180.png",
     "anim": false,
     "name": "shade_180.png"
    }
   ]
  },
  {
   "id": "116",
   "title": "住宅地の縁の小区画",
   "done_when": "縁石・舗装の端・草のある根元を少量だけ作り、草原案と蝉の見え方を比べる",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v044：地形へ沿う舗装と縁石。舗装内の草・花を一時マスクして復元。景観用、専用足場は未追加。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__02_residential.jpg",
     "m": "thumbs/m/stages42_51__02_residential.jpg",
     "orig": "../development/checks/stages42_51/02_residential.png",
     "anim": false,
     "name": "02_residential.png"
    }
   ]
  },
  {
   "id": "117",
   "title": "公園の小区画",
   "done_when": "ベンチや低い柵を必要最小限置き、人を描かず人の暮らしの近さを表せるか比較する",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v045：自作ベンチ1脚と低い柵2本の比較区画。座面下の植物を一時マスク、元へ戻すと復元。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__02_park.jpg",
     "m": "thumbs/m/stages42_51__02_park.jpg",
     "orig": "../development/checks/stages42_51/02_park.png",
     "anim": false,
     "name": "02_park.png"
    }
   ]
  },
  {
   "id": "118",
   "title": "遠景の作り方を比較する",
   "done_when": "丘・木立・空の少数案を同一の前景で比べ、過去のコンセプト画像にあった海を必須にしない",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v046：同一前景のまま空・丘7個・木立44個を切替。衝突なし。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__03_vista_hills.jpg",
     "m": "thumbs/m/stages42_51__03_vista_hills.jpg",
     "orig": "../development/checks/stages42_51/03_vista_hills.png",
     "anim": false,
     "name": "03_vista_hills.png"
    }
   ]
  },
  {
   "id": "119",
   "title": "ローポリ感の強さを比較する",
   "done_when": "蝉と背景の面の細かさ・陰影を2案で揃え、蝉だけが浮いて見えない方向を探す",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v047：元の葉と陰影／実際の簡略葉メッシュ＋面方向5階調を同構図比較。蝉の形状・翅脈・Xを保つ。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__05_style_faceted.jpg",
     "m": "thumbs/m/stages42_51__05_style_faceted.jpg",
     "orig": "../development/checks/stages42_51/05_style_faceted.png",
     "anim": false,
     "name": "05_style_faceted.png"
    }
   ]
  },
  {
   "id": "120",
   "title": "タイトルと終わりの一枚を試す",
   "done_when": "選んだ風景に『蝉Final』を置いた画面と、静かな終了画面を作り、作品全体の印象を確認する",
   "section": "L",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v030でタイトル・前に選んだ一枚・終了画面・記録への復帰を比較できるMac版を作成。作品の結末や本編の採用決定は未実施。",
   "remaining": null,
   "remaining_source": null,
   "adoption": "未決定",
   "stage": 30,
   "prerequisites": [
    "作品の結末・本編の採用は未決定。持ち主の確認が必要"
   ],
   "records": [
    "OBSERVATION_STAGE30.md"
   ],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages27_30__native__title.jpg",
     "m": "thumbs/m/stages27_30__native__title.jpg",
     "orig": "../development/checks/stages27_30/native/title.png",
     "anim": false,
     "name": "title.png"
    },
    {
     "s": "thumbs/s/stages27_30__native__ending.jpg",
     "m": "thumbs/m/stages27_30__native__ending.jpg",
     "orig": "../development/checks/stages27_30/native/ending.png",
     "anim": false,
     "name": "ending.png"
    }
   ]
  },
  {
   "id": "121",
   "title": "幹を歩く・登る",
   "done_when": "三脚歩行の脚の動きで地面と幹を歩き、幹へ取り付く・回り込む・降りるができる。歩く速さと脚の動きが合う",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v036：三脚歩行のWalk・Climb・TurnL/R（v8）。地上は向きを変えてから歩く、幹はW上・S下・A/D回り込み、根元の張り出しは短い羽ばたきでつなぐ。速さは暫定。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage36_walk__climb_trunk_side_0.jpg",
     "m": "thumbs/m/stage36_walk__climb_trunk_side_0.jpg",
     "orig": "../development/checks/stage36_walk/climb_trunk_side_0.jpg",
     "anim": false,
     "name": "climb_trunk_side_0.jpg"
    },
    {
     "s": "thumbs/s/stage36_walk__walk_ground_0.jpg",
     "m": "thumbs/m/stage36_walk__walk_ground_0.jpg",
     "orig": "../development/checks/stage36_walk/walk_ground_0.jpg",
     "anim": false,
     "name": "walk_ground_0.jpg"
    },
    {
     "s": "thumbs/s/stage36_walk__climb_trunk_front.jpg",
     "m": "thumbs/m/stage36_walk__climb_trunk_front.jpg",
     "orig": "../development/checks/stage36_walk/climb_trunk_front.jpg",
     "anim": false,
     "name": "climb_trunk_front.jpg"
    }
   ]
  },
  {
   "id": "122",
   "title": "飛び方の型",
   "done_when": "型（数値の組）で速さ・曲がり方・傾き・ふらつき・体力が変わり、飛び立ち→飛行→着地がつながる。型を足すだけで飛び方を増やせる",
   "section": "M",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v037：FlightProfile と型4つ（ふつう・驚き・疲れ・仮の小型）、FlyFast・FlyTired・TakeOff・Land（v9）。残り：飛行中のカメラ(123)、驚きの自動きっかけ(124)、種類ごとのモデル(125)。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage37_flight__2_bank_left.jpg",
     "m": "thumbs/m/stage37_flight__2_bank_left.jpg",
     "orig": "../development/checks/stage37_flight/2_bank_left.jpg",
     "anim": false,
     "name": "2_bank_left.jpg"
    },
    {
     "s": "thumbs/s/stage37_flight__3_startled.jpg",
     "m": "thumbs/m/stage37_flight__3_startled.jpg",
     "orig": "../development/checks/stage37_flight/3_startled.jpg",
     "anim": false,
     "name": "3_startled.jpg"
    },
    {
     "s": "thumbs/s/stage37_flight__4_tired.jpg",
     "m": "thumbs/m/stage37_flight__4_tired.jpg",
     "orig": "../development/checks/stage37_flight/4_tired.jpg",
     "anim": false,
     "name": "4_tired.jpg"
    },
    {
     "s": "thumbs/s/stage37_flight__5_landing.jpg",
     "m": "thumbs/m/stage37_flight__5_landing.jpg",
     "orig": "../development/checks/stage37_flight/5_landing.jpg",
     "anim": false,
     "name": "5_landing.jpg"
    }
   ]
  },
  {
   "id": "123",
   "title": "飛行中のカメラ",
   "done_when": "飛んでいる蝉を後ろから追い、急な旋回でも見失わない。観察の視点へ戻せる",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v039：飛んでいる間だけ観察カメラを蝉の後ろへ寄せる（距離0.34m）。視点を動かすと1.6秒休む。ON/OFF。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage39_follow__2_follow_turning.jpg",
     "m": "thumbs/m/stage39_follow__2_follow_turning.jpg",
     "orig": "../development/checks/stage39_follow/2_follow_turning.jpg",
     "anim": false,
     "name": "2_follow_turning.jpg"
    },
    {
     "s": "thumbs/s/stage39_follow__1_follow_straight.jpg",
     "m": "thumbs/m/stage39_follow__1_follow_straight.jpg",
     "orig": "../development/checks/stage39_follow/1_follow_straight.jpg",
     "anim": false,
     "name": "1_follow_straight.jpg"
    },
    {
     "s": "thumbs/s/stage39_follow__3_follow_startled.jpg",
     "m": "thumbs/m/stage39_follow__3_follow_startled.jpg",
     "orig": "../development/checks/stage39_follow/3_follow_startled.jpg",
     "anim": false,
     "name": "3_follow_startled.jpg"
    }
   ]
  },
  {
   "id": "124",
   "title": "驚き・疲れへ切り替わるきっかけ",
   "done_when": "近づかれた・セミファイナルなどで自動的に「驚き」の型になり、体力で「疲れ」へ移る流れを確かめられる",
   "section": "M",
   "status": "partial",
   "status_source": "PROGRESS.json の partial",
   "scope": "v040：疲れて力尽きる→仰向け→Jでセミファイナル（Final）→最後の力（FlyFast・体力8秒）→また疲れる。仰向けのまま25秒で動かなくなる（仮・OFF可）。残り：近づかれたら驚くきっかけ。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage40_final__2_semi_final.jpg",
     "m": "thumbs/m/stage40_final__2_semi_final.jpg",
     "orig": "../development/checks/stage40_final/2_semi_final.jpg",
     "anim": false,
     "name": "2_semi_final.jpg"
    },
    {
     "s": "thumbs/s/stage40_final__1_on_back.jpg",
     "m": "thumbs/m/stage40_final__1_on_back.jpg",
     "orig": "../development/checks/stage40_final/1_on_back.jpg",
     "anim": false,
     "name": "1_on_back.jpg"
    },
    {
     "s": "thumbs/s/stage40_final__3_burst.jpg",
     "m": "thumbs/m/stage40_final__3_burst.jpg",
     "orig": "../development/checks/stage40_final/3_burst.jpg",
     "anim": false,
     "name": "3_burst.jpg"
    }
   ]
  },
  {
   "id": "125",
   "title": "種類ごとのモデルと飛び方",
   "done_when": "2種類目の蝉で、モデルと飛び方の型を1組足すだけで操作できる",
   "section": "M",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "126",
   "title": "夏の花を足す（作る道具方式）",
   "done_when": "花を作るスクリプト1本で、ひまわり等の数種類×つぼみ・満開・しおれを作り、草と同じしくみで並べて風で揺らせる",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v038：build_flowers.py（ひまわり・ヒメジョオン・ツユクサ×つぼみ・満開・しおれ）、flower_field.gd で配置（水の中・斜面・根元を避ける、ツユクサは水際）、草と同じ風。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stage38_flowers__1_sunflowers.jpg",
     "m": "thumbs/m/stage38_flowers__1_sunflowers.jpg",
     "orig": "../development/checks/stage38_flowers/1_sunflowers.jpg",
     "anim": false,
     "name": "1_sunflowers.jpg"
    },
    {
     "s": "thumbs/s/stage38_flowers__2_meadow_himejoon.jpg",
     "m": "thumbs/m/stage38_flowers__2_meadow_himejoon.jpg",
     "orig": "../development/checks/stage38_flowers/2_meadow_himejoon.jpg",
     "anim": false,
     "name": "2_meadow_himejoon.jpg"
    },
    {
     "s": "thumbs/s/stage38_flowers__3_bank_tsuyukusa.jpg",
     "m": "thumbs/m/stage38_flowers__3_bank_tsuyukusa.jpg",
     "orig": "../development/checks/stage38_flowers/3_bank_tsuyukusa.jpg",
     "anim": false,
     "name": "3_bank_tsuyukusa.jpg"
    },
    {
     "s": "thumbs/s/stage38_flowers__4_sunflowers_wilt.jpg",
     "m": "thumbs/m/stage38_flowers__4_sunflowers_wilt.jpg",
     "orig": "../development/checks/stage38_flowers/4_sunflowers_wilt.jpg",
     "anim": false,
     "name": "4_sunflowers_wilt.jpg"
    }
   ]
  },
  {
   "id": "127",
   "title": "素材の作り方を3つに分ける",
   "done_when": "主役は1から、植物・小物の仲間は作る道具で、どこにでもある物は素材集から、の分け方と手順が文書にある",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "ASSET_PIPELINE.md：主役は1から、植物・小物は作る道具、どこにでもある物は素材集。花で手順を実証。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/blender__renders__flowers_v001__flowers_sheet.jpg",
     "m": "thumbs/m/blender__renders__flowers_v001__flowers_sheet.jpg",
     "orig": "../../blender/renders/flowers_v001/flowers_sheet.png",
     "anim": false,
     "name": "flowers_sheet.png"
    }
   ]
  },
  {
   "id": "128",
   "title": "素材集から借りて色を合わせる",
   "done_when": "CC0 の素材を1つ借り、色合わせのスクリプトで今の見た目になじむか比べられる。出典と条件を台帳に記録する",
   "section": "M",
   "status": "unsorted",
   "status_source": "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認",
   "scope": null,
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": []
  },
  {
   "id": "129",
   "title": "季節の型",
   "done_when": "モデルを変えずに、葉や草の色・葉の量・雪・光を季節の数値で切り替えられる",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v048：春夏秋冬プロファイル。植物の色・葉の量・上向きの雪・光を比較。冬は夏の花を隠す。雪は表示のみ、生態や季節別ゲームルールは未実装。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__04_season_winter.jpg",
     "m": "thumbs/m/stages42_51__04_season_winter.jpg",
     "orig": "../development/checks/stages42_51/04_season_winter.png",
     "anim": false,
     "name": "04_season_winter.png"
    }
   ]
  },
  {
   "id": "130",
   "title": "広いステージの負荷試験",
   "done_when": "4倍の広さと蝉20匹の試験場面で、描画解像度・遠くの簡略化・かすみ等を入れたときの速さを測れる",
   "section": "M",
   "status": "done",
   "status_source": "PROGRESS.json の completed",
   "scope": "v051：独立した平面＋草の試験場面で36m四方/1匹と72m四方/20匹を実描画比較。解像度・遠景削減・かすみを4条件で計測。川辺全体の4複製は未実施。",
   "remaining": null,
   "remaining_source": null,
   "adoption": null,
   "stage": null,
   "prerequisites": [],
   "records": [],
   "records_auto": [],
   "media": [
    {
     "s": "thumbs/s/stages42_51__stress.jpg",
     "m": "thumbs/m/stages42_51__stress.jpg",
     "orig": "../development/checks/stages42_51/stress.png",
     "anim": false,
     "name": "stress.png"
    }
   ]
  }
 ],
 "records": [
  {
   "file": "../development/OBSERVATION_STAGE1.md",
   "name": "OBSERVATION_STAGE1.md",
   "title": "第1段階：地面・切り株・蝉の観察試作 v001",
   "label": "第1段階",
   "image": {
    "s": "thumbs/s/godot_observation_v001__closeup.jpg",
    "m": "thumbs/m/godot_observation_v001__closeup.jpg",
    "orig": "../development/checks/godot_observation_v001/closeup.png",
    "anim": false,
    "name": "closeup.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE2.md",
   "name": "OBSERVATION_STAGE2.md",
   "title": "第2段階：草原・大木・草区画 v002",
   "label": "第2段階",
   "image": {
    "s": "thumbs/s/stage2_godot__04_tree_and_grass.jpg",
    "m": "thumbs/m/stage2_godot__04_tree_and_grass.jpg",
    "orig": "../development/checks/stage2_godot/04_tree_and_grass.png",
    "anim": false,
    "name": "04_tree_and_grass.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE3.md",
   "name": "OBSERVATION_STAGE3.md",
   "title": "第3段階：足場と移動の観察試作 v003",
   "label": "第3段階",
   "image": {
    "s": "thumbs/s/stage3_godot__flight_midpoint.jpg",
    "m": "thumbs/m/stage3_godot__flight_midpoint.jpg",
    "orig": "../development/checks/stage3_godot/flight_midpoint.png",
    "anim": false,
    "name": "flight_midpoint.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE4.md",
   "name": "OBSERVATION_STAGE4.md",
   "title": "第4段階：止めて眺める・写真を残す観察試作 v004",
   "label": "第4段階",
   "image": {
    "s": "thumbs/s/stage4_godot__trunk_ui_free.jpg",
    "m": "thumbs/m/stage4_godot__trunk_ui_free.jpg",
    "orig": "../development/checks/stage4_godot/trunk_ui_free.png",
    "anim": false,
    "name": "trunk_ui_free.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE5.md",
   "name": "OBSERVATION_STAGE5.md",
   "title": "第5段階：視点のしおりと表示設定の保存 v005",
   "label": "第5段階",
   "image": {
    "s": "thumbs/s/stage5_godot__bookmarks_ui.jpg",
    "m": "thumbs/m/stage5_godot__bookmarks_ui.jpg",
    "orig": "../development/checks/stage5_godot/bookmarks_ui.png",
    "anim": false,
    "name": "bookmarks_ui.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE6.md",
   "name": "OBSERVATION_STAGE6.md",
   "title": "第6段階：同じ構図で昼と夕方を比べる v006",
   "label": "第6段階",
   "image": {
    "s": "thumbs/s/stage6_godot__light_comparison.jpg",
    "m": "thumbs/m/stage6_godot__light_comparison.jpg",
    "orig": "../development/checks/stage6_godot/light_comparison.png",
    "anim": false,
    "name": "light_comparison.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE7.md",
   "name": "OBSERVATION_STAGE7.md",
   "title": "第7段階：草3タイプと足元の配置を整える v007",
   "label": "第7段階",
   "image": {
    "s": "thumbs/s/stage7_godot__03_mixed_foot.jpg",
    "m": "thumbs/m/stage7_godot__03_mixed_foot.jpg",
    "orig": "../development/checks/stage7_godot/03_mixed_foot.png",
    "anim": false,
    "name": "03_mixed_foot.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE8.md",
   "name": "OBSERVATION_STAGE8.md",
   "title": "第8段階：木の部位と接写を比べる v008",
   "label": "第8段階",
   "image": {
    "s": "thumbs/s/stage8_godot__new_lighting_comparison.jpg",
    "m": "thumbs/m/stage8_godot__new_lighting_comparison.jpg",
    "orig": "../development/checks/stage8_godot/new_lighting_comparison.png",
    "anim": false,
    "name": "new_lighting_comparison.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE9.md",
   "name": "OBSERVATION_STAGE9.md",
   "title": "第9段階：地面と小道をなじませる v009",
   "label": "第9段階",
   "image": {
    "s": "thumbs/s/stage9_godot__new_ground_comparison.jpg",
    "m": "thumbs/m/stage9_godot__new_ground_comparison.jpg",
    "orig": "../development/checks/stage9_godot/new_ground_comparison.png",
    "anim": false,
    "name": "new_ground_comparison.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE10.md",
   "name": "OBSERVATION_STAGE10.md",
   "title": "第10段階：木の距離表示 v010",
   "label": "第10段階",
   "image": {
    "s": "thumbs/s/stage10_godot__overview_comparison.jpg",
    "m": "thumbs/m/stage10_godot__overview_comparison.jpg",
    "orig": "../development/checks/stage10_godot/overview_comparison.png",
    "anim": false,
    "name": "overview_comparison.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE11.md",
   "name": "OBSERVATION_STAGE11.md",
   "title": "第11段階：葉と細枝を風で揺らす v011",
   "label": "第11段階",
   "image": {
    "s": "thumbs/s/stage11_godot__wind_preview.jpg",
    "m": "thumbs/m/stage11_godot__wind_preview.jpg",
    "orig": "../development/checks/stage11_godot/wind_preview.gif",
    "anim": true,
    "name": "wind_preview.gif"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE12.md",
   "name": "OBSERVATION_STAGE12.md",
   "title": "第12段階：木を近くで見る（観察 v012）",
   "label": "第12段階",
   "image": {
    "s": "thumbs/s/stage12_godot__trunk_comparison.jpg",
    "m": "thumbs/m/stage12_godot__trunk_comparison.jpg",
    "orig": "../development/checks/stage12_godot/trunk_comparison.png",
    "anim": false,
    "name": "trunk_comparison.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE13.md",
   "name": "OBSERVATION_STAGE13.md",
   "title": "第13段階：接写の光と影（観察 v013）",
   "label": "第13段階",
   "image": {
    "s": "thumbs/s/stage13_godot__overview_noon_tuned.jpg",
    "m": "thumbs/m/stage13_godot__overview_noon_tuned.jpg",
    "orig": "../development/checks/stage13_godot/overview_noon_tuned.png",
    "anim": false,
    "name": "overview_noon_tuned.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE14.md",
   "name": "OBSERVATION_STAGE14.md",
   "title": "第14段階：時折、葉が落ちる（観察 v014）",
   "label": "第14段階",
   "image": {
    "s": "thumbs/s/stage14_godot__falling_leaf_preview.jpg",
    "m": "thumbs/m/stage14_godot__falling_leaf_preview.jpg",
    "orig": "../development/checks/stage14_godot/falling_leaf_preview.gif",
    "anim": true,
    "name": "falling_leaf_preview.gif"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE15.md",
   "name": "OBSERVATION_STAGE15.md",
   "title": "第15段階：風にゆらぎを加える（観察 v015）",
   "label": "第15段階",
   "image": {
    "s": "thumbs/s/stage15_godot__gust_preview.jpg",
    "m": "thumbs/m/stage15_godot__gust_preview.jpg",
    "orig": "../development/checks/stage15_godot/gust_preview.gif",
    "anim": true,
    "name": "gust_preview.gif"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE16.md",
   "name": "OBSERVATION_STAGE16.md",
   "title": "第16段階：木の部品化と複数配置（観察 v016）",
   "label": "第16段階",
   "image": {
    "s": "thumbs/s/stage16_godot__three_noon.jpg",
    "m": "thumbs/m/stage16_godot__three_noon.jpg",
    "orig": "../development/checks/stage16_godot/three_noon.png",
    "anim": false,
    "name": "three_noon.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE17.md",
   "name": "OBSERVATION_STAGE17.md",
   "title": "第17段階：観察画面を整理する（v017）",
   "label": "第17段階",
   "image": {
    "s": "thumbs/s/stages17_21__organized_ui.jpg",
    "m": "thumbs/m/stages17_21__organized_ui.jpg",
    "orig": "../development/checks/stages17_21/organized_ui.png",
    "anim": false,
    "name": "organized_ui.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE18.md",
   "name": "OBSERVATION_STAGE18.md",
   "title": "第18段階：木1本／3本と画質を比べる（v018）",
   "label": "第18段階",
   "image": {
    "s": "thumbs/s/stages17_21__quality_3_standard.jpg",
    "m": "thumbs/m/stages17_21__quality_3_standard.jpg",
    "orig": "../development/checks/stages17_21/quality_3_standard.png",
    "anim": false,
    "name": "quality_3_standard.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE19.md",
   "name": "OBSERVATION_STAGE19.md",
   "title": "第19段階：蝉の待機と足先を整える（v019）",
   "label": "第19段階",
   "image": {
    "s": "thumbs/s/stages17_21__contact_trunk.jpg",
    "m": "thumbs/m/stages17_21__contact_trunk.jpg",
    "orig": "../development/checks/stages17_21/contact_trunk.png",
    "anim": false,
    "name": "contact_trunk.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE20.md",
   "name": "OBSERVATION_STAGE20.md",
   "title": "第20段階：写真と観察メモ（v020）",
   "label": "第20段階",
   "image": {
    "s": "thumbs/s/stages17_21__journal_ui.jpg",
    "m": "thumbs/m/stages17_21__journal_ui.jpg",
    "orig": "../development/checks/stages17_21/journal_ui.png",
    "anim": false,
    "name": "journal_ui.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE21.md",
   "name": "OBSERVATION_STAGE21.md",
   "title": "第21段階：3分の見守り（v021）",
   "label": "第21段階",
   "image": {
    "s": "thumbs/s/stages17_21__watch_150.jpg",
    "m": "thumbs/m/stages17_21__watch_150.jpg",
    "orig": "../development/checks/stages17_21/watch_150.png",
    "anim": false,
    "name": "watch_150.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE22.md",
   "name": "OBSERVATION_STAGE22.md",
   "title": "第22段階：設定保存と小さな画面（v022）",
   "label": "第22段階",
   "image": {
    "s": "thumbs/s/stages22_26__ui_final__small_window.jpg",
    "m": "thumbs/m/stages22_26__ui_final__small_window.jpg",
    "orig": "../development/checks/stages22_26/ui_final/small_window.png",
    "anim": false,
    "name": "small_window.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE23.md",
   "name": "OBSERVATION_STAGE23.md",
   "title": "第23段階：翅のまだら模様（v023）",
   "label": "第23段階",
   "image": {
    "s": "thumbs/s/stages22_26__wing_pattern.jpg",
    "m": "thumbs/m/stages22_26__wing_pattern.jpg",
    "orig": "../development/checks/stages22_26/wing_pattern.png",
    "anim": false,
    "name": "wing_pattern.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE24.md",
   "name": "OBSERVATION_STAGE24.md",
   "title": "第24段階：遠景の草を段階的に減らす（v024）",
   "label": "第24段階",
   "image": {
    "s": "thumbs/s/stages22_26__grass_grass_lod.jpg",
    "m": "thumbs/m/stages22_26__grass_grass_lod.jpg",
    "orig": "../development/checks/stages22_26/grass_grass_lod.png",
    "anim": false,
    "name": "grass_grass_lod.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE25.md",
   "name": "OBSERVATION_STAGE25.md",
   "title": "第25段階：思い出の1枚を選ぶ（v025）",
   "label": "第25段階",
   "image": {
    "s": "thumbs/s/stages22_26__ui_final__keepsake_ui.jpg",
    "m": "thumbs/m/stages22_26__ui_final__keepsake_ui.jpg",
    "orig": "../development/checks/stages22_26/ui_final/keepsake_ui.png",
    "anim": false,
    "name": "keepsake_ui.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE26.md",
   "name": "OBSERVATION_STAGE26.md",
   "title": "第26段階：Mac用の観察試作アプリ（v026）",
   "label": "第26段階",
   "image": {
    "s": "thumbs/s/stages22_26__ui_final__watch_finished.jpg",
    "m": "thumbs/m/stages22_26__ui_final__watch_finished.jpg",
    "orig": "../development/checks/stages22_26/ui_final/watch_finished.png",
    "anim": false,
    "name": "watch_finished.png"
   }
  },
  {
   "file": "../development/RIVER_PROTOTYPE.md",
   "name": "RIVER_PROTOTYPE.md",
   "title": "小川の試作と、これからの作り方",
   "label": "小川の試作",
   "image": {
    "s": "thumbs/s/river_v001__godot_refined__river_bank.jpg",
    "m": "thumbs/m/river_v001__godot_refined__river_bank.jpg",
    "orig": "../development/checks/river_v001/godot_refined/river_bank.png",
    "anim": false,
    "name": "river_bank.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE27.md",
   "name": "OBSERVATION_STAGE27.md",
   "title": "第27段階：根元と道端の小物（v027）",
   "label": "第27段階",
   "image": {
    "s": "thumbs/s/stages27_30__native__litter_on.jpg",
    "m": "thumbs/m/stages27_30__native__litter_on.jpg",
    "orig": "../development/checks/stages27_30/native/litter_on.png",
    "anim": false,
    "name": "litter_on.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE28.md",
   "name": "OBSERVATION_STAGE28.md",
   "title": "第28段階：幹の抜け殻（v028）",
   "label": "第28段階",
   "image": {
    "s": "thumbs/s/stages27_30__native__exuvia.jpg",
    "m": "thumbs/m/stages27_30__native__exuvia.jpg",
    "orig": "../development/checks/stages27_30/native/exuvia.png",
    "anim": false,
    "name": "exuvia.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE29.md",
   "name": "OBSERVATION_STAGE29.md",
   "title": "第29段階：ゆっくり移る木漏れ日（v029）",
   "label": "第29段階",
   "image": {
    "s": "thumbs/s/stages27_30__native__shade_000.jpg",
    "m": "thumbs/m/stages27_30__native__shade_000.jpg",
    "orig": "../development/checks/stages27_30/native/shade_000.png",
    "anim": false,
    "name": "shade_000.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE30.md",
   "name": "OBSERVATION_STAGE30.md",
   "title": "第30段階：タイトルと終わりの一枚（v030）",
   "label": "第30段階",
   "image": {
    "s": "thumbs/s/stages27_30__native__title.jpg",
    "m": "thumbs/m/stages27_30__native__title.jpg",
    "orig": "../development/checks/stages27_30/native/title.png",
    "anim": false,
    "name": "title.png"
   }
  },
  {
   "file": "../development/CAMERA_PAN.md",
   "name": "CAMERA_PAN.md",
   "title": "v030：Shiftで視点を平行移動",
   "label": "平行移動",
   "image": {
    "s": "thumbs/s/camera_pan__native__title.jpg",
    "m": "thumbs/m/camera_pan__native__title.jpg",
    "orig": "../development/checks/camera_pan/native/title.png",
    "anim": false,
    "name": "title.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE35.md",
   "name": "OBSERVATION_STAGE35.md",
   "title": "第31〜35段階：川辺の観察 v035",
   "label": "第31〜35段階",
   "image": {
    "s": "thumbs/s/stages31_35__native_final__river_bank_v002.jpg",
    "m": "thumbs/m/stages31_35__native_final__river_bank_v002.jpg",
    "orig": "../development/checks/stages31_35/native_final/river_bank_v002.png",
    "anim": false,
    "name": "river_bank_v002.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE36.md",
   "name": "OBSERVATION_STAGE36.md",
   "title": "第36段階：歩く・登る（川辺の観察 v036）",
   "label": "第36段階",
   "image": {
    "s": "thumbs/s/stage36_walk__walk_ground_0.jpg",
    "m": "thumbs/m/stage36_walk__walk_ground_0.jpg",
    "orig": "../development/checks/stage36_walk/walk_ground_0.jpg",
    "anim": false,
    "name": "walk_ground_0.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE37.md",
   "name": "OBSERVATION_STAGE37.md",
   "title": "第37段階：飛び方の型（川辺の観察 v037）",
   "label": "第37段階",
   "image": {
    "s": "thumbs/s/stage37_flight__1_takeoff.jpg",
    "m": "thumbs/m/stage37_flight__1_takeoff.jpg",
    "orig": "../development/checks/stage37_flight/1_takeoff.jpg",
    "anim": false,
    "name": "1_takeoff.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE38.md",
   "name": "OBSERVATION_STAGE38.md",
   "title": "第38段階：夏の花（川辺の観察 v038）",
   "label": "第38段階",
   "image": {
    "s": "thumbs/s/stage38_flowers__1_sunflowers.jpg",
    "m": "thumbs/m/stage38_flowers__1_sunflowers.jpg",
    "orig": "../development/checks/stage38_flowers/1_sunflowers.jpg",
    "anim": false,
    "name": "1_sunflowers.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE39.md",
   "name": "OBSERVATION_STAGE39.md",
   "title": "第39段階：飛行中のカメラ（川辺の観察 v039）",
   "label": "第39段階",
   "image": {
    "s": "thumbs/s/stage39_follow__1_follow_straight.jpg",
    "m": "thumbs/m/stage39_follow__1_follow_straight.jpg",
    "orig": "../development/checks/stage39_follow/1_follow_straight.jpg",
    "anim": false,
    "name": "1_follow_straight.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE40.md",
   "name": "OBSERVATION_STAGE40.md",
   "title": "第40段階：驚きのきっかけ・セミファイナル（川辺の観察 v040）",
   "label": "第40段階",
   "image": {
    "s": "thumbs/s/stage40_final__1_on_back.jpg",
    "m": "thumbs/m/stage40_final__1_on_back.jpg",
    "orig": "../development/checks/stage40_final/1_on_back.jpg",
    "anim": false,
    "name": "1_on_back.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE41.md",
   "name": "OBSERVATION_STAGE41.md",
   "title": "第41段階：最期の見せ方（川辺の観察 v041）と Mac アプリ",
   "label": "第41段階",
   "image": {
    "s": "thumbs/s/stage41_ending__1_dead.jpg",
    "m": "thumbs/m/stage41_ending__1_dead.jpg",
    "orig": "../development/checks/stage41_ending/1_dead.jpg",
    "anim": false,
    "name": "1_dead.jpg"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE42.md",
   "name": "OBSERVATION_STAGE42.md",
   "title": "第42段階：幹の接写の苔（v042）",
   "label": "第42段階",
   "image": {
    "s": "thumbs/s/stages42_51__02_moss.jpg",
    "m": "thumbs/m/stages42_51__02_moss.jpg",
    "orig": "../development/checks/stages42_51/02_moss.png",
    "anim": false,
    "name": "02_moss.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE43.md",
   "name": "OBSERVATION_STAGE43.md",
   "title": "第43段階：雨上がり（v043）",
   "label": "第43段階",
   "image": {
    "s": "thumbs/s/stages42_51__02_rain.jpg",
    "m": "thumbs/m/stages42_51__02_rain.jpg",
    "orig": "../development/checks/stages42_51/02_rain.png",
    "anim": false,
    "name": "02_rain.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE44.md",
   "name": "OBSERVATION_STAGE44.md",
   "title": "第44段階：住宅地の縁（v044）",
   "label": "第44段階",
   "image": {
    "s": "thumbs/s/stages42_51__02_residential.jpg",
    "m": "thumbs/m/stages42_51__02_residential.jpg",
    "orig": "../development/checks/stages42_51/02_residential.png",
    "anim": false,
    "name": "02_residential.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE45.md",
   "name": "OBSERVATION_STAGE45.md",
   "title": "第45段階：公園の小区画（v045）",
   "label": "第45段階",
   "image": {
    "s": "thumbs/s/stages42_51__02_park.jpg",
    "m": "thumbs/m/stages42_51__02_park.jpg",
    "orig": "../development/checks/stages42_51/02_park.png",
    "anim": false,
    "name": "02_park.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE46.md",
   "name": "OBSERVATION_STAGE46.md",
   "title": "第46段階：遠景の比較（v046）",
   "label": "第46段階",
   "image": {
    "s": "thumbs/s/stages42_51__03_vista_hills.jpg",
    "m": "thumbs/m/stages42_51__03_vista_hills.jpg",
    "orig": "../development/checks/stages42_51/03_vista_hills.png",
    "anim": false,
    "name": "03_vista_hills.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE47.md",
   "name": "OBSERVATION_STAGE47.md",
   "title": "第47段階：ローポリの形と陰影の比較（v047）",
   "label": "第47段階",
   "image": {
    "s": "thumbs/s/stages42_51__05_style_faceted.jpg",
    "m": "thumbs/m/stages42_51__05_style_faceted.jpg",
    "orig": "../development/checks/stages42_51/05_style_faceted.png",
    "anim": false,
    "name": "05_style_faceted.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE48.md",
   "name": "OBSERVATION_STAGE48.md",
   "title": "第48段階：季節の型（v048）",
   "label": "第48段階",
   "image": {
    "s": "thumbs/s/stages42_51__04_season_winter.jpg",
    "m": "thumbs/m/stages42_51__04_season_winter.jpg",
    "orig": "../development/checks/stages42_51/04_season_winter.png",
    "anim": false,
    "name": "04_season_winter.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE49.md",
   "name": "OBSERVATION_STAGE49.md",
   "title": "第49段階：名前付きの目印（v049）",
   "label": "第49段階",
   "image": {
    "s": "thumbs/s/stages42_51__06_landmarks.jpg",
    "m": "thumbs/m/stages42_51__06_landmarks.jpg",
    "orig": "../development/checks/stages42_51/06_landmarks.png",
    "anim": false,
    "name": "06_landmarks.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE50.md",
   "name": "OBSERVATION_STAGE50.md",
   "title": "第50段階：読み込みと素材不足の案内（v050）",
   "label": "第50段階",
   "image": {
    "s": "thumbs/s/stages42_51__07_loading.jpg",
    "m": "thumbs/m/stages42_51__07_loading.jpg",
    "orig": "../development/checks/stages42_51/07_loading.png",
    "anim": false,
    "name": "07_loading.png"
   }
  },
  {
   "file": "../development/OBSERVATION_STAGE51.md",
   "name": "OBSERVATION_STAGE51.md",
   "title": "第42〜51段階：風景の比較・季節・目印・読み込み・広域試験（v051）",
   "label": "第42〜51段階",
   "image": {
    "s": "thumbs/s/stages42_51__02_moss.jpg",
    "m": "thumbs/m/stages42_51__02_moss.jpg",
    "orig": "../development/checks/stages42_51/02_moss.png",
    "anim": false,
    "name": "02_moss.png"
   }
  }
 ],
 "owner_turn": [
  {
   "key": "pilot",
   "title": "v041 のアプリを触って、歩く・飛ぶ・花・セミファイナル・最期の感触を確かめる",
   "how": "SemiFinal/builds/macOS/v041 のアプリ→詳細→観察「蝉を操作する」ON。WASDで歩く（幹で登る）、Jで飛ぶ（後ろから追うカメラ）、「疲れて飛ぶ」で力尽きると仰向け→Jでセミファイナル。詳細→「花」で時期を比べる。「動かなくなる（仮）」を入れるかも決める",
   "image": {
    "s": "thumbs/s/stages31_35__native_final__pilot_ui.jpg",
    "m": "thumbs/m/stages31_35__native_final__pilot_ui.jpg",
    "orig": "../development/checks/stages31_35/native_final/pilot_ui.png",
    "anim": false,
    "name": "pilot_ui.png"
   },
   "record": "OBSERVATION_STAGE35.md"
  },
  {
   "key": "101",
   "id": "101",
   "title": "3分ほど見守るだけの場面",
   "how": "詳細→観察→「3分の見守りを始める」。Spaceで停止・再開",
   "image": {
    "s": "thumbs/s/stages17_21__watch_150.jpg",
    "m": "thumbs/m/stages17_21__watch_150.jpg",
    "orig": "../development/checks/stages17_21/watch_150.png",
    "anim": false,
    "name": "watch_150.png"
   },
   "record": "OBSERVATION_STAGE21.md",
   "status": "review"
  },
  {
   "key": "108",
   "id": "108",
   "title": "一枚の写真を持ち帰る",
   "how": "記録タブで写真を一枚選び、観察→「今日はここまで」",
   "image": {
    "s": "thumbs/s/stages22_26__ui_final__keepsake_ui.jpg",
    "m": "thumbs/m/stages22_26__ui_final__keepsake_ui.jpg",
    "orig": "../development/checks/stages22_26/ui_final/keepsake_ui.png",
    "anim": false,
    "name": "keepsake_ui.png"
   },
   "record": "OBSERVATION_STAGE25.md",
   "status": "review"
  },
  {
   "key": "120",
   "id": "120",
   "title": "タイトルと終わりの一枚を試す",
   "how": "タイトル→観察をはじめる→観察→「今日はここまで」で終了画面へ",
   "image": {
    "s": "thumbs/s/stages27_30__native__title.jpg",
    "m": "thumbs/m/stages27_30__native__title.jpg",
    "orig": "../development/checks/stages27_30/native/title.png",
    "anim": false,
    "name": "title.png"
   },
   "record": "OBSERVATION_STAGE30.md",
   "status": "done"
  }
 ],
 "shared_decisions": null,
 "hero": [
  {
   "s": "thumbs/s/stages31_35__native_final__cicada_by_river.jpg",
   "m": "thumbs/m/stages31_35__native_final__cicada_by_river.jpg",
   "orig": "../development/checks/stages31_35/native_final/cicada_by_river.png",
   "anim": false,
   "name": "cicada_by_river.png"
  },
  {
   "s": "thumbs/s/stages31_35__native_final__river_bank_v002.jpg",
   "m": "thumbs/m/stages31_35__native_final__river_bank_v002.jpg",
   "orig": "../development/checks/stages31_35/native_final/river_bank_v002.png",
   "anim": false,
   "name": "river_bank_v002.png"
  },
  {
   "s": "thumbs/s/stages31_35__native_final__player_flight.jpg",
   "m": "thumbs/m/stages31_35__native_final__player_flight.jpg",
   "orig": "../development/checks/stages31_35/native_final/player_flight.png",
   "anim": false,
   "name": "player_flight.png"
  },
  {
   "s": "thumbs/s/stages31_35__native_final__river_along_v002.jpg",
   "m": "thumbs/m/stages31_35__native_final__river_along_v002.jpg",
   "orig": "../development/checks/stages31_35/native_final/river_along_v002.png",
   "anim": false,
   "name": "river_along_v002.png"
  },
  {
   "s": "thumbs/s/stages31_35__native_final__river_evening.jpg",
   "m": "thumbs/m/stages31_35__native_final__river_evening.jpg",
   "orig": "../development/checks/stages31_35/native_final/river_evening.png",
   "anim": false,
   "name": "river_evening.png"
  }
 ],
 "git": {
  "commit": "256c298",
  "branch": "codex/stages42-51",
  "recent": [
   {
    "date": "2026-11-02",
    "hash": "256c298",
    "subject": "Merge pull request #6 from mizumori-24522/claude/stage-41-ending"
   },
   {
    "date": "2026-11-02",
    "hash": "1b9ea6e",
    "subject": "第41段階：最期の見せ方（v041）と Mac アプリ v040・v041"
   },
   {
    "date": "2026-11-02",
    "hash": "0eefe21",
    "subject": "Merge pull request #5 from mizumori-24522/claude/owner-direction-dead"
   },
   {
    "date": "2026-11-02",
    "hash": "1dcd86a",
    "subject": "持ち主の方針を記録：蝉Final は蝉の最期、Dead は入れる方向"
   },
   {
    "date": "2026-11-02",
    "hash": "482b398",
    "subject": "Merge pull request #4 from mizumori-24522/claude/stages-38-40"
   },
   {
    "date": "2026-11-02",
    "hash": "ed5f340",
    "subject": "第40段階：セミファイナル（v040）と素材の作り方、進捗画面を第40段階まで更新"
   },
   {
    "date": "2026-11-01",
    "hash": "91195e9",
    "subject": "第39段階：飛行中に後ろから追うカメラ（川辺の観察v039）"
   },
   {
    "date": "2026-11-01",
    "hash": "9385a4a",
    "subject": "第38段階：夏の花（作る道具方式、川辺の観察v038）"
   }
  ]
 }
};
