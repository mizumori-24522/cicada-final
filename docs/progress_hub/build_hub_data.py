#!/usr/bin/env python3
"""進捗画面（docs/progress_hub/index.html）用のデータを作る。

読むもの（どれも既存の記録。ここでは書き換えない）
  docs/development/PROGRESS.json          完了・一部完了・追加機能・試作・次の候補（唯一の正）
  docs/development/DEVELOPMENT_BACKLOG.md 120案の番号・内容・完成条件
  docs/development/*.md                   段階ごとの記録（見出し・画像・言及された番号・本文）
  docs/progress_hub/hub_settings.json     画面だけの補足（仮題・作業中・保留・前提・あなたの番）
  docs/progress_hub/item_media.json       案ごとの画像（図鑑のマスと詳細に出す）

書き出すもの
  docs/progress_hub/hub_data.js           画面のデータ
  docs/progress_hub/hub_records.js        段階記録を画面内で読むための本文
  docs/progress_hub/thumbs/               画像の縮小版（Pillow か、Macの sips で作る）

使い方（リポジトリのどこからでも）:
  python3 docs/progress_hub/build_hub_data.py           作り直す
  python3 docs/progress_hub/build_hub_data.py --check   元の記録とデータがずれていないか確かめるだけ
"""
from __future__ import annotations

import datetime as dt
import hashlib
import html
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HUB = Path(__file__).resolve().parent
ROOT = HUB.parent.parent
DEV = ROOT / "docs" / "development"
OUT = HUB / "hub_data.js"
OUT_RECORDS = HUB / "hub_records.js"
THUMBS = HUB / "thumbs"
SIZES = {"s": 560, "m": 1400}  # 図鑑のマス・フィルム用 / 詳細・記録用（横幅px）

ROW = re.compile(r"^\|\s*(\d{3})\s*\|\s*(.+?)\s*\|\s*(.+?)\s*\|\s*$")
SECTION = re.compile(r"^## ([A-Z])\. (.+?) — (\d{3})〜(\d{3})")
# 記録の中の案番号。0xx はそのまま、1xx は区切り記号に挟まれたものだけ拾う（「100項目」などを避ける）
MENTION_0 = re.compile(r"(?<![0-9A-Za-z.,_/\-])(0\d\d)(?![0-9A-Za-z_%.])")
MENTION_1 = re.compile(r"(?<=[・、（(])(1[0-9]\d)(?=[・、）)]|,(?!\d))")
IMG_EXT = (".png", ".jpg", ".jpeg", ".gif", ".webp")


def fail(msg: str) -> None:
    print(f"エラー: {msg}", file=sys.stderr)
    sys.exit(1)


def warn(msg: str) -> None:
    print(f"注意: {msg}", file=sys.stderr)


def rel_from_hub(path: Path) -> str:
    """index.html から見た相対パス。"""
    return Path(os.path.relpath(path, HUB)).as_posix()


# ---------------------------------------------------------------- 縮小画像

class Thumbnailer:
    """Pillow → sips（macOS標準）→ 縮小なし、の順で使えるものを使う。"""

    def __init__(self) -> None:
        self.mode = "none"
        try:
            from PIL import Image  # noqa: F401
            self.mode = "pillow"
        except Exception:
            if shutil.which("sips"):
                self.mode = "sips"
        self.made = 0
        self.used: set[Path] = set()

    def target(self, src: Path, size: str) -> Path:
        rel = src.relative_to(ROOT / "docs" / "development" / "checks") if "checks" in src.parts else src.relative_to(ROOT)
        name = rel.as_posix().replace("/", "__").rsplit(".", 1)[0] + ".jpg"
        return THUMBS / size / name

    def get(self, src: Path, size: str) -> str:
        """縮小版の相対パスを返す。作れないときは元画像。"""
        if self.mode == "none":
            return rel_from_hub(src)
        dst = self.target(src, size)
        self.used.add(dst)
        if not dst.exists() or dst.stat().st_mtime < src.stat().st_mtime:
            dst.parent.mkdir(parents=True, exist_ok=True)
            try:
                self._make(src, dst, SIZES[size])
                self.made += 1
            except Exception as e:  # 壊れた画像などは元画像で代用
                warn(f"縮小版を作れませんでした（{src.name}）：{e}")
                return rel_from_hub(src)
        return rel_from_hub(dst)

    def _make(self, src: Path, dst: Path, width: int) -> None:
        if self.mode == "pillow":
            from PIL import Image
            with Image.open(src) as im:
                im.seek(0)  # GIF は最初の1コマ
                im = im.convert("RGB")
                if im.width > width:
                    im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
                im.save(dst, "JPEG", quality=82, optimize=True, progressive=True)
        else:
            subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "82",
                            "--resampleWidth", str(width), str(src), "--out", str(dst)],
                           check=True, capture_output=True)

    def prune(self) -> int:
        """使われなくなった縮小版を消す（thumbs/ の中だけ）。"""
        removed = 0
        if self.mode == "none" or not THUMBS.exists():
            return 0
        for f in THUMBS.rglob("*.jpg"):
            if f not in self.used:
                f.unlink()
                removed += 1
        return removed


def media_entry(tn: Thumbnailer, rel_root_path: str) -> dict | None:
    src = ROOT / rel_root_path
    if not src.exists():
        warn(f"画像が見つかりません：{rel_root_path}")
        return None
    return {
        "s": tn.get(src, "s"),
        "m": tn.get(src, "m"),
        "orig": rel_from_hub(src),
        "anim": src.suffix.lower() == ".gif",
        "name": src.name,
    }


# ---------------------------------------------------------------- 案（120案＋追加の区分）
MAX_ITEM = 130   # DEVELOPMENT_BACKLOG.md の最後の番号。区分を足したらここも増やす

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
    # 区分は10案ずつ。001から欠けずに続いていればよい（2026-11-01 に区分M・121〜130を追加）
    if len(ids) < 120 or len(ids) % 10 or ids != [f"{n:03d}" for n in range(1, len(ids) + 1)]:
        fail(f"DEVELOPMENT_BACKLOG.md から001〜{len(ids):03d}を順に読めませんでした。表の形が変わっていないか確認してください。")
    return sections, items


# ---------------------------------------------------------------- 段階記録

# 段階番号の無い記録を、時系列で差し込む位置（この段階の記録のすぐ後ろ）
EXTRA_RECORDS = {"RIVER_PROTOTYPE.md": 26, "CAMERA_PAN.md": 30}


def record_files() -> list[Path]:
    """段階記録を時系列に並べる。"""
    def order(p: Path) -> float:
        if p.name in EXTRA_RECORDS:
            return EXTRA_RECORDS[p.name] + 0.5
        return int(re.sub(r"\D", "", p.stem))
    files = list(DEV.glob("OBSERVATION_STAGE*.md")) + [DEV / n for n in EXTRA_RECORDS if (DEV / n).exists()]
    return sorted(files, key=order)


def stage_label(path: Path, title: str) -> str:
    m = re.match(r"(第[0-9〜]+段階)", title)
    if m:
        return m.group(1)
    if path.name == "RIVER_PROTOTYPE.md":
        return "小川の試作"
    if path.name == "CAMERA_PAN.md":
        return "平行移動"
    return path.stem


def inline_md(text: str, base: Path, names: set[str]) -> str:
    """1行分のMarkdownをHTMLへ（リンク・画像・太字・コード）。"""
    out = []
    pos = 0
    token = re.compile(r"(!?)\[([^\]]*)\]\(([^)\s]+)\)|`([^`]+)`|\*\*([^*]+)\*\*")
    for m in token.finditer(text):
        out.append(html.escape(text[pos:m.start()]))
        pos = m.end()
        if m.group(4) is not None:
            out.append(f"<code>{html.escape(m.group(4))}</code>")
        elif m.group(5) is not None:
            out.append(f"<b>{html.escape(m.group(5))}</b>")
        else:
            is_img, label, href = m.group(1), m.group(2), m.group(3)
            if re.match(r"^[a-z]+:", href):
                out.append(f'<a href="{html.escape(href)}" target="_blank" rel="noopener">{html.escape(label)}</a>')
                continue
            path_part, _, frag = href.partition("#")
            target = (base / path_part.replace("%20", " ")).resolve()
            if is_img:
                out.append(f'<img data-src="{html.escape(rel_from_hub(target))}" alt="{html.escape(label)}">')
            elif target.name in names and target.parent == DEV:
                out.append(f'<a href="#" data-rec="{html.escape(target.name)}">{html.escape(label)}</a>')
            else:
                out.append(f'<a href="{html.escape(rel_from_hub(target))}" target="_blank" rel="noopener">{html.escape(label)}</a>')
    out.append(html.escape(text[pos:]))
    return "".join(out)


def markdown_to_html(text: str, base: Path, names: set[str]) -> str:
    """記録で使っている範囲のMarkdown（見出し・段落・箇条・表・引用・コード・画像）だけを扱う小さな変換。"""
    lines = text.splitlines()
    out: list[str] = []
    i = 0
    para: list[str] = []

    def flush() -> None:
        if para:
            out.append("<p>" + "<br>".join(inline_md(p, base, names) for p in para) + "</p>")
            para.clear()

    while i < len(lines):
        line = lines[i]
        s = line.strip()
        if s.startswith("```"):
            flush()
            block = []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                block.append(lines[i])
                i += 1
            out.append("<pre><code>" + html.escape("\n".join(block)) + "</code></pre>")
            i += 1
            continue
        if not s:
            flush()
            i += 1
            continue
        m = re.match(r"^(#{1,4})\s+(.*)", s)
        if m:
            flush()
            lv = min(len(m.group(1)) + 1, 5)  # 記録の # は画面の見出しの下に入れる
            out.append(f"<h{lv}>{inline_md(m.group(2), base, names)}</h{lv}>")
            i += 1
            continue
        if s.startswith("|") and i + 1 < len(lines) and re.match(r"^\s*\|?\s*:?-{2,}", lines[i + 1]):
            flush()
            head = [c.strip() for c in s.strip("|").split("|")]
            i += 2
            rows = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            t = ["<div class=\"tbl\"><table><thead><tr>"]
            t += [f"<th>{inline_md(c, base, names)}</th>" for c in head]
            t.append("</tr></thead><tbody>")
            for r in rows:
                t.append("<tr>" + "".join(f"<td>{inline_md(c, base, names)}</td>" for c in r) + "</tr>")
            t.append("</tbody></table></div>")
            out.append("".join(t))
            continue
        if re.match(r"^([-*]|\d+\.)\s+", s):
            flush()
            ordered = bool(re.match(r"^\d+\.", s))
            tag = "ol" if ordered else "ul"
            items = []
            while i < len(lines) and re.match(r"^\s*([-*]|\d+\.)\s+", lines[i]):
                items.append(re.sub(r"^\s*([-*]|\d+\.)\s+", "", lines[i]))
                i += 1
            out.append(f"<{tag}>" + "".join(f"<li>{inline_md(x, base, names)}</li>" for x in items) + f"</{tag}>")
            continue
        if s.startswith(">"):
            flush()
            quote = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                quote.append(lines[i].strip()[1:].strip())
                i += 1
            out.append("<blockquote>" + "<br>".join(inline_md(q, base, names) for q in quote if q) + "</blockquote>")
            continue
        para.append(s)
        i += 1
    flush()
    return "\n".join(out)


def parse_records(tn: Thumbnailer, media: dict) -> tuple[list[dict], dict]:
    files = record_files()
    names = {p.name for p in files}
    records, bodies = [], {}
    for path in files:
        text = path.read_text(encoding="utf-8")
        title = next((l[2:].strip() for l in text.splitlines() if l.startswith("# ")), path.stem)
        body_text = "\n".join(l for l in text.splitlines() if not l.startswith("# "))
        img_rel = None
        m = re.search(r"!\[[^\]]*\]\(([^)\s]+\.(?:png|jpg|jpeg|gif|webp))\)", text, re.I)
        if m and (path.parent / m.group(1)).exists():
            img_rel = (path.parent / m.group(1)).resolve().relative_to(ROOT).as_posix()
        if not img_rel and path.name in media.get("records", {}):
            img_rel = media["records"][path.name]
        mentions = sorted(set(MENTION_0.findall(text)) | set(MENTION_1.findall(text)))
        body = markdown_to_html(body_text, path.parent, names)
        # 本文の画像は縮小版（m）へ差し替え、元画像へのリンクを残す
        def swap(mm: re.Match) -> str:
            src = (HUB / mm.group(1)).resolve()
            if src.exists() and src.suffix.lower() in IMG_EXT:
                e = media_entry(tn, src.relative_to(ROOT).as_posix())
                if e:
                    return f'<a href="{html.escape(e["orig"])}" target="_blank" rel="noopener"><img data-src="{html.escape(e["m"])}" alt="{mm.group(2)}"></a>'
            return mm.group(0)
        body = re.sub(r'<img data-src="([^"]+)" alt="([^"]*)">', swap, body)
        bodies[path.name] = body
        records.append({
            "file": rel_from_hub(path),
            "name": path.name,
            "title": title,
            "label": stage_label(path, title),
            "image": media_entry(tn, img_rel) if img_rel else None,
            "mentions": [x for x in mentions if 1 <= int(x) <= MAX_ITEM],
        })
    return records, bodies


# ---------------------------------------------------------------- そのほか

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


DECISIONS_DIR = HUB / "decisions"
DECISION_FORMAT = "cicada-hub-decisions"


def decision_files() -> list[Path]:
    return sorted(DECISIONS_DIR.glob("*.json")) if DECISIONS_DIR.exists() else []


def load_decisions(ids: set[str]) -> dict | None:
    """decisions/ の中で一番新しい（saved_at が最後の）書き出しを読む。無ければ None。"""
    best = None
    for p in decision_files():
        try:
            d = json.loads(p.read_text(encoding="utf-8"))
        except json.JSONDecodeError as e:
            fail(f"{p.relative_to(ROOT)} がJSONとして読めません: {e}")
        if d.get("format") != DECISION_FORMAT:
            fail(f"{p.relative_to(ROOT)} は進捗画面の「決めたことを保存」の形式ではありません（format が {DECISION_FORMAT} でない）")
        if best is None or (d.get("saved_at", ""), p.name) > (best[1].get("saved_at", ""), best[0].name):
            best = (p, d)
    if best is None:
        return None
    p, d = best
    picks = [str(x) for x in d.get("picks", [])]
    unknown = [x for x in picks if x not in ids]
    if unknown:
        fail(f"{p.relative_to(ROOT)} に120案に無い番号があります: {unknown}")
    decisions = {str(k): str(v) for k, v in (d.get("decisions") or {}).items() if v in ("yes", "no", "later")}
    return {"file": p.relative_to(ROOT).as_posix(), "saved_at": d.get("saved_at", ""),
            "picks": list(dict.fromkeys(picks)), "decisions": decisions, "note": d.get("note", "")}


def fingerprint() -> str:
    """元の記録の指紋。--check で、データの作り直し忘れを見つけるのに使う。"""
    h = hashlib.sha1()
    for p in [DEV / "PROGRESS.json", DEV / "DEVELOPMENT_BACKLOG.md", HUB / "hub_settings.json",
              HUB / "item_media.json", Path(__file__)] + record_files() + decision_files():
        h.update(p.name.encode())
        h.update(p.read_bytes())
    return h.hexdigest()[:16]


def check() -> None:
    if not OUT.exists():
        fail("hub_data.js がありません。build_hub_data.py を実行してください。")
    m = re.search(r'"fingerprint": "([0-9a-f]+)"', OUT.read_text(encoding="utf-8"))
    now = fingerprint()
    if not m or m.group(1) != now:
        print("データが古くなっています。python3 docs/progress_hub/build_hub_data.py を実行してください。", file=sys.stderr)
        sys.exit(1)
    print("hub_data.js は最新の記録と一致しています。")


def main() -> None:
    if "--check" in sys.argv:
        check()
        return
    progress = json.loads((DEV / "PROGRESS.json").read_text(encoding="utf-8"))
    settings = json.loads((HUB / "hub_settings.json").read_text(encoding="utf-8"))
    media = json.loads((HUB / "item_media.json").read_text(encoding="utf-8"))
    tn = Thumbnailer()
    sections, items = parse_backlog()
    records, bodies = parse_records(tn, media)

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
    remaining = settings.get("remaining", {}).get("items", {})
    stray = set(remaining) - partial
    if stray:
        fail(f"hub_settings.json の remaining に、PROGRESS.json で一部完了でない番号があります: {sorted(stray)}")
    extra_links = settings["links"]["items"]
    unlinks = settings.get("unlinks", {}).get("items", {})
    item_media = media.get("items", {})
    by_name = {r["name"]: r for r in records}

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
        rem = remaining.get(i, {})
        it["scope"] = scope.get(i) or (exp or {}).get("scope") or rem.get("now")
        it["remaining"] = rem.get("left")
        it["remaining_source"] = rem.get("source")
        it["adoption"] = (exp or {}).get("adoption")
        it["stage"] = (exp or {}).get("stage")
        it["prerequisites"] = prereq.get(i, [])
        linked = [Path(p).name for p in extra_links.get(i, []) if p.endswith(".md") and (ROOT / p).exists()]
        drop = set(unlinks.get(i, []))
        auto = [r["name"] for r in records if i in r["mentions"] and r["name"] not in drop]
        it["records"] = list(dict.fromkeys(linked + auto))  # 手で足した記録を先に
        it["records_auto"] = [n for n in it["records"] if n not in linked]
        pics = item_media.get(i, []) + [p for p in extra_links.get(i, []) if p.lower().endswith(IMG_EXT)]
        it["media"] = [e for e in (media_entry(tn, p) for p in dict.fromkeys(pics)) if e]

    # あなたの番：採用が未決定の試作（自動）＋ 設定の追加分
    turn_cfg = settings.get("owner_turn", {})
    turn = []
    for e in turn_cfg.get("extra", []):
        turn.append({"key": e["key"], "title": e["title"], "how": e.get("how", ""),
                     "image": media_entry(tn, e["image"]) if e.get("image") else None,
                     "record": e.get("record")})
    for it in items:
        if it["adoption"] == "未決定":
            turn.append({"key": it["id"], "id": it["id"], "title": it["title"],
                         "how": turn_cfg.get("how", {}).get(it["id"], ""),
                         "image": it["media"][0] if it["media"] else None,
                         "record": it["records"][0] if it["records"] else None,
                         "status": it["status"]})

    hero = [e for e in (media_entry(tn, p) for p in media.get("hero", [])) if e]
    data = {
        "fingerprint": fingerprint(),
        "generated_at": dt.datetime.now().astimezone().isoformat(timespec="minutes"),
        "thumbnail_mode": tn.mode,
        "settings": {k: settings[k] for k in ("title", "title_is_provisional", "title_candidates")},
        "progress": {k: progress.get(k) for k in (
            "date", "milestone", "status", "details", "next", "other_items", "audio_status",
            "additional_features", "experiments", "game_direction", "verification", "main_integrated")},
        "progress_details": progress.get("details"),
        "sections": sections,
        "items": items,
        "records": [{k: r[k] for k in ("file", "name", "title", "label", "image")} for r in records],
        "owner_turn": turn,
        "shared_decisions": load_decisions({it["id"] for it in items}),
        "hero": hero,
        "git": git_info(),
    }
    header = ("// 自動生成ファイル。手で編集しない。\n"
              "// 作り直し: python3 docs/progress_hub/build_hub_data.py\n")
    OUT.write_text(header + f"window.HUB_DATA = {json.dumps(data, ensure_ascii=False, indent=1)};\n", encoding="utf-8")
    OUT_RECORDS.write_text(header + f"window.HUB_RECORDS = {json.dumps(bodies, ensure_ascii=False)};\n", encoding="utf-8")
    removed = tn.prune()

    counts: dict[str, int] = {}
    for it in items:
        counts[it["status"]] = counts.get(it["status"], 0) + 1
    with_pic = sum(1 for it in items if it["media"])
    print(f"{OUT.relative_to(ROOT)} と {OUT_RECORDS.name} を書き出しました：{counts}")
    print(f"画像のある案 {with_pic}件・記録 {len(records)}件・縮小版の作成 {tn.made}枚（方式：{tn.mode}）"
          + (f"・不要な縮小版の削除 {removed}枚" if removed else ""))
    if tn.mode == "none":
        warn("Pillow も sips も無いので、元の大きな画像をそのまま使います（表示が重くなります）。")
    _ = by_name


if __name__ == "__main__":
    main()
