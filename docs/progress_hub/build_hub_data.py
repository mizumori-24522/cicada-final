#!/usr/bin/env python3
"""進捗画面（docs/progress_hub/index.html）用のデータ hub_data.js を作る。

読むもの（どれも既存の記録。ここでは書き換えない）
  docs/development/PROGRESS.json        完了・一部完了・追加機能・試作・次の候補
  docs/development/DEVELOPMENT_BACKLOG.md 120案の番号・内容・完成条件
  docs/development/*.md                  段階ごとの記録（見出し・最初の画像・言及された番号）
  docs/progress_hub/hub_settings.json    画面だけの補足（仮題・作業中・保留・前提・追加リンク）

使い方（リポジトリのどこからでも）:
  python3 docs/progress_hub/build_hub_data.py
"""
from __future__ import annotations

import datetime as dt
import json
import os
import re
import subprocess
import sys
from pathlib import Path

HUB = Path(__file__).resolve().parent
ROOT = HUB.parent.parent
DEV = ROOT / "docs" / "development"
OUT = HUB / "hub_data.js"

ROW = re.compile(r"^\|\s*(\d{3})\s*\|\s*(.+?)\s*\|\s*(.+?)\s*\|\s*$")
SECTION = re.compile(r"^## ([A-L])\. (.+?) — (\d{3})〜(\d{3})")
# 記録の中の案番号。0xx はそのまま、1xx は区切り記号に挟まれたものだけ拾う（「100項目」などを避ける）
MENTION_0 = re.compile(r"(?<![0-9A-Za-z.,_/\-])(0\d\d)(?![0-9A-Za-z_%.])")
MENTION_1 = re.compile(r"(?<=[・、（(])(1[01]\d|120)(?=[・、）)]|,(?!\d))")


def fail(msg: str) -> None:
    print(f"エラー: {msg}", file=sys.stderr)
    sys.exit(1)


def rel_from_hub(path: Path) -> str:
    """index.html から見た相対パス。"""
    return Path(os.path.relpath(path, HUB)).as_posix()


def parse_backlog() -> tuple[list[dict], list[dict]]:
    sections: list[dict] = []
    items: list[dict] = []
    current = None
    text = (DEV / "DEVELOPMENT_BACKLOG.md").read_text(encoding="utf-8")
    for line in text.splitlines():
        m = SECTION.match(line)
        if m:
            current = {"key": m.group(1), "name": m.group(2), "from": m.group(3), "to": m.group(4)}
            sections.append(current)
            continue
        m = ROW.match(line)
        if m and current:
            items.append({"id": m.group(1), "title": m.group(2), "done_when": m.group(3), "section": current["key"]})
    ids = [i["id"] for i in items]
    if ids != [f"{n:03d}" for n in range(1, 121)]:
        fail("DEVELOPMENT_BACKLOG.md から001〜120を順に読めませんでした。表の形が変わっていないか確認してください。")
    return sections, items


def parse_records() -> list[dict]:
    """段階の記録・試作の記録。見出しと最初の画像、言及された番号を集める。"""
    records = []
    stage_files = sorted(DEV.glob("OBSERVATION_STAGE*.md"), key=lambda p: int(re.sub(r"\D", "", p.stem)))
    extra = [DEV / "RIVER_PROTOTYPE.md", DEV / "CAMERA_PAN.md"]
    for path in stage_files + [p for p in extra if p.exists()]:
        text = path.read_text(encoding="utf-8")
        title = next((l[2:].strip() for l in text.splitlines() if l.startswith("# ")), path.stem)
        img = None
        m = re.search(r"!\[[^\]]*\]\(([^)\s]+\.(?:png|jpg|jpeg|gif|webp))\)", text, re.I)
        if m:
            candidate = (path.parent / m.group(1)).resolve()
            if candidate.exists():
                img = rel_from_hub(candidate)
        mentions = sorted(set(MENTION_0.findall(text)) | set(MENTION_1.findall(text)))
        records.append({
            "file": rel_from_hub(path),
            "name": path.name,
            "title": title,
            "image": img,
            "mentions": [x for x in mentions if 1 <= int(x) <= 120],
        })
    return records


def git_info() -> dict:
    def run(*args: str) -> str:
        try:
            return subprocess.check_output(["git", *args], cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
        except Exception:
            return ""
    log = run("log", "-8", "--date=short", "--pretty=format:%ad\t%h\t%s")
    return {
        "commit": run("rev-parse", "--short", "HEAD"),
        "branch": run("rev-parse", "--abbrev-ref", "HEAD"),
        "recent": [dict(zip(("date", "hash", "subject"), l.split("\t", 2))) for l in log.splitlines() if l],
    }


def main() -> None:
    progress = json.loads((DEV / "PROGRESS.json").read_text(encoding="utf-8"))
    settings = json.loads((HUB / "hub_settings.json").read_text(encoding="utf-8"))
    sections, items = parse_backlog()
    records = parse_records()

    completed = set(progress.get("completed", []))
    partial = set(progress.get("partial", []))
    if completed & partial:
        fail(f"PROGRESS.json で完了と一部の両方にある番号: {sorted(completed & partial)}")
    wip = settings["in_progress"]["items"]
    hold = settings["on_hold"]["items"]
    for label, group in (("作業中", wip), ("保留", hold)):
        clash = set(group) & (completed | partial)
        if clash:
            fail(f"hub_settings.json の{label}に、PROGRESS.json で完了・一部の番号があります: {sorted(clash)}。"
                 "終わった案は hub_settings.json から消してください。")
    experiments = {e["id"]: e for e in progress.get("experiments", [])}
    scope = progress.get("scope_notes", {})
    prereq = settings["prerequisites"]["items"]
    extra_links = settings["links"]["items"]

    for it in items:
        i = it["id"]
        exp = experiments.get(i)
        if i in completed:
            st, src = "done", "PROGRESS.json の completed"
        elif i in partial:
            st, src = "partial", "PROGRESS.json の partial"
        elif i in wip:
            st, src = "wip", f"hub_settings.json の作業中：{wip[i]}"
        elif i in hold:
            st, src = "hold", f"hub_settings.json の保留：{hold[i]}"
        elif exp and exp.get("adoption") == "未決定":
            st, src = "review", f"PROGRESS.json の experiments（{exp.get('status')}・採用は未決定）"
        elif int(i) <= 100:
            st, src = "todo", "PROGRESS.json の completed・partial に無い（other_items：未着手または今回の対象外）"
        else:
            st, src = "unsorted", "PROGRESS.json：101以降は採用未定。根拠となる記録が無いので要確認"
        it["status"] = st
        it["status_source"] = src
        it["scope"] = scope.get(i) or (exp or {}).get("scope")
        it["adoption"] = (exp or {}).get("adoption")
        it["stage"] = (exp or {}).get("stage")
        it["prerequisites"] = prereq.get(i, [])
        it["records"] = [r["file"] for r in records if i in r["mentions"]]
        it["extra_links"] = [rel_from_hub(ROOT / p) for p in extra_links.get(i, []) if (ROOT / p).exists()]

    data = {
        "generated_at": dt.datetime.now().astimezone().isoformat(timespec="minutes"),
        "settings": {k: settings[k] for k in ("title", "title_is_provisional", "title_candidates")},
        "progress": {k: progress.get(k) for k in (
            "date", "milestone", "status", "details", "next", "other_items", "audio_status",
            "additional_features", "experiments", "game_direction", "verification", "main_integrated")},
        "progress_details_file": rel_from_hub(DEV / progress.get("details", "PROGRESS.json")),
        "sections": sections,
        "items": items,
        "records": [{k: r[k] for k in ("file", "name", "title", "image")} for r in records],
        "git": git_info(),
    }
    body = json.dumps(data, ensure_ascii=False, indent=1)
    OUT.write_text(
        "// 自動生成ファイル。手で編集しない。\n"
        "// 作り直し: python3 docs/progress_hub/build_hub_data.py\n"
        f"window.HUB_DATA = {body};\n",
        encoding="utf-8",
    )
    counts: dict[str, int] = {}
    for it in items:
        counts[it["status"]] = counts.get(it["status"], 0) + 1
    print(f"{OUT.relative_to(ROOT)} を書き出しました：{counts}")


if __name__ == "__main__":
    main()
