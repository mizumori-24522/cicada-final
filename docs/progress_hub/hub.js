/* 蝉Final 制作の地図（仮題）：画面の動き
   データ：hub_data.js（window.HUB_DATA）・hub_records.js（window.HUB_RECORDS）・icons.js
   Finderで開く file:// でも動くよう、fetch や type="module" は使わない。 */
"use strict";
(() => {
  const D = window.HUB_DATA;
  const R = window.HUB_RECORDS || {};
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({"&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"}[c]));
  const md = s => esc(s).replace(/`([^`]+)`/g, "<code>$1</code>").replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>");
  const icon = (n, c) => window.svgIcon(n, c);

  if (!D) {
    document.body.innerHTML = '<p style="padding:24px">hub_data.js が読めません。<code>python3 docs/progress_hub/build_hub_data.py</code> を実行してから開き直してください。</p>';
    return;
  }

  /* ---------- このブラウザだけの保存 ---------- */
  const store = {
    get(k, d) { try { const v = localStorage.getItem("cicadaHub." + k); return v === null ? d : JSON.parse(v); } catch { return d; } },
    set(k, v) { try { localStorage.setItem("cicadaHub." + k, JSON.stringify(v)); } catch { /* 保存できない環境では何もしない */ } },
  };

  /* ---------- 状態の定義 ---------- */
  const ST = {
    done:     {name: "完了",       mark: "✓", stamp: "済"},
    partial:  {name: "一部できた", mark: "½", stamp: "½ 一部"},
    wip:      {name: "作業中",     mark: "▶", stamp: "作業中"},
    review:   {name: "確認待ち",   mark: "◆", stamp: "あなたの番"},
    hold:     {name: "保留",       mark: "Ⅱ", stamp: "休止"},
    todo:     {name: "未着手",     mark: "○", stamp: "未着手"},
    unsorted: {name: "未分類",     mark: "？", stamp: "？ 未分類"},
  };
  const ORDER = ["done", "partial", "wip", "review", "hold", "todo", "unsorted"];
  const REMAIN = {
    done: "完成条件までの記録があります。さらに良くする余地は記録を参照。",
    partial: "「今できている範囲」に書かれていない完成条件が残りです。詳しくは記録へ。",
    wip: "作業中です。終わると PROGRESS.json に記録されます。",
    review: "試作はあります。採用するかどうかは、あなたの判断待ちです。",
    hold: "保留中です。再開の依頼があるまで進めません。",
    todo: "完成条件のすべてがこれからです。",
    unsorted: "採用するか未定です。まず採否を決める必要があります。",
  };
  const DECIDE = {
    item: [["yes", "採用"], ["no", "見送り"], ["later", "あとで"]],
    pilot: [["yes", "試した・良い"], ["no", "気になる点あり"], ["later", "あとで"]],
  };
  const byId = Object.fromEntries(D.items.map(i => [i.id, i]));
  const secName = Object.fromEntries(D.sections.map(s => [s.key, s.name]));
  const recByName = Object.fromEntries(D.records.map(r => [r.name, r]));
  const META = window.SECTION_META;
  const glyphOf = i => window.ITEM_GLYPH[i.id] || META[i.section].glyph;

  /* ---------- 画面の状態 ---------- */
  let picks = store.get("picks", []).filter(id => byId[id]);
  let decisions = store.get("decisions", {});
  // decisions/ に置いた共有ファイルが新しければ、それを読み込んでブラウザ内の状態を置き換える
  const SH = D.shared_decisions;
  if (SH && store.get("sharedApplied", "") !== SH.file + "@" + SH.saved_at) {
    picks = SH.picks.filter(id => byId[id]);
    decisions = { ...SH.decisions };
    store.set("picks", picks); store.set("decisions", decisions);
    store.set("sharedApplied", SH.file + "@" + SH.saved_at);
  }
  let current = store.get("current", "065");
  if (!byId[current]) current = "065";
  const fromHash = location.hash.match(/item-(\d{3})/);
  if (fromHash && byId[fromHash[1]]) current = fromHash[1];
  let lens = "all";
  let query = "";
  let mediaIdx = 0;
  const savePicks = () => store.set("picks", picks);

  /* ---------- 名前（仮題）とテーマ ---------- */
  const titleTry = store.get("titleTry", null);
  let TITLE = titleTry || D.settings.title;
  function applyTitle() {
    $("#title").textContent = TITLE;
    document.title = TITLE + (D.settings.title_is_provisional ? "（仮題）" : "");
    $("#provBadge").hidden = !D.settings.title_is_provisional;
  }
  document.documentElement.dataset.theme = store.get("theme", "dark");
  function toggleTheme() {
    const t = document.documentElement.dataset.theme === "light" ? "dark" : "light";
    document.documentElement.dataset.theme = t;
    store.set("theme", t);
    $("#themeBtn").innerHTML = icon(t === "light" ? "moon" : "sun") + `<span>${t === "light" ? "暗く" : "明るく"}</span>`;
  }

  /* ---------- 上の帯 ---------- */
  function counts() {
    const c = Object.fromEntries(ORDER.map(s => [s, 0]));
    D.items.forEach(i => c[i.status]++);
    return c;
  }
  function renderLens() {
    const c = counts();
    const chips = [["all", "すべて", "", D.items.length, "var(--muted)"]]
      .concat(ORDER.filter(s => c[s] || s === "wip").map(s => [s, ST[s].name, ST[s].mark, c[s], `var(--${s})`]))
      .concat([["picked", "選んだ案", "★", picks.length, "var(--partial)"]]);
    $("#lens").innerHTML = chips.map(([k, name, mark, n, col]) =>
      `<button type="button" data-lens="${k}" class="${lens === k ? "on" : ""}" style="--c:${col}" title="${esc(name)}だけを明るく表示">${mark ? `<i>${mark}</i>` : ""}${esc(name)} <b>${n}</b></button>`).join("");
  }

  /* ---------- 左：いまの状態・あなたの番 ---------- */
  let heroTimer = null;
  let heroIdx = 0;
  let heroPaused = store.get("heroPaused", false) || matchMedia("(prefers-reduced-motion: reduce)").matches;
  function renderNow() {
    const P = D.progress, gd = P.game_direction || {};
    const hero = D.hero || [];
    $("#hero").innerHTML = hero.map((h, k) => `<img src="${esc(h.m)}" alt="" class="${k === 0 ? "on" : ""}" ${k ? 'loading="lazy"' : ""}>`).join("") +
      `<div class="dots">${hero.map((_, k) => `<i class="${k === 0 ? "on" : ""}"></i>`).join("")}</div>
       <div class="heroctl"><button type="button" id="heroToggle" title="画像の切り替えを止める／動かす">${icon(heroPaused ? "play" : "pause")}</button></div>
       <div class="cap"><b>${esc(P.milestone)}</b>${P.status === "verified" ? "実装・確認済み" : esc(P.status)}・${esc(P.date)}</div>`;
    const control = {limited_prototype_verified: "限定範囲の仮操作（移動・離陸・飛行・着地）は実装・確認済み。キーと速度は仮"}[gd.direct_control_status] || esc(gd.direct_control_status || "");
    $("#facts").innerHTML = `
      <dt>段階</dt><dd>第${Math.max(0, ...D.records.map(r => Number((r.name.match(/STAGE(\d+)/) || [0, 0])[1])))}段階まで</dd>
      <dt>方向性</dt><dd>${esc(gd.owner_intent || "")}</dd>
      <dt>操作</dt><dd>${control}</dd>
      <dt>音</dt><dd>${P.audio_status ? "持ち主の依頼で保留中" : "—"}</dd>
      <dt>次の候補</dt><dd>${esc(gd.next_candidate || P.next || "")}</dd>`;
    $("#undecided").innerHTML = (gd.undecided || []).map(u => `<span>未決：${esc(u)}</span>`).join("");
    $("#heroToggle").onclick = () => { heroPaused = !heroPaused; store.set("heroPaused", heroPaused); $("#heroToggle").innerHTML = icon(heroPaused ? "play" : "pause"); startHero(); };
    startHero();
  }
  function startHero() {
    clearInterval(heroTimer);
    const imgs = $$("#hero img"), dots = $$("#hero .dots i");
    if (heroPaused || imgs.length < 2) return;
    heroTimer = setInterval(() => {
      imgs[heroIdx].classList.remove("on"); dots[heroIdx].classList.remove("on");
      heroIdx = (heroIdx + 1) % imgs.length;
      imgs[heroIdx].classList.add("on"); dots[heroIdx].classList.add("on");
    }, 8000);
  }

  function renderTurn() {
    const T = D.owner_turn || [];
    $("#turnCount").textContent = T.filter(t => !decisions[t.key] || decisions[t.key] === "later").length;
    $("#turnList").innerHTML = T.map(t => {
      const opts = t.id ? DECIDE.item : DECIDE.pilot;
      const d = decisions[t.key];
      const pic = t.image ? `<img src="${esc(t.image.s)}" alt="" loading="lazy">` : icon(t.id ? glyphOf(byId[t.id]) : "gamepad");
      return `<div class="tcard ${d && d !== "later" ? "decided" : ""}">
        <button type="button" class="pic" ${t.id ? `data-open="${t.id}"` : `data-rec="${esc(t.record || "")}"`} title="${t.id ? "詳細を見る" : "記録を読む"}">${pic}</button>
        <div>
          <h3>${t.id ? `<span class="idtag">${t.id}</span>` : ""}${esc(t.title)}</h3>
          ${t.how ? `<div class="how"><b>試し方：</b>${esc(t.how)}</div>` : ""}
          ${t.id && byId[t.id].status === "done" ? `<div class="how">実装は完了・採用は未決定</div>` : ""}
          <div class="decide">${opts.map(([v, label]) => `<button type="button" data-decide="${esc(t.key)}" data-v="${v}" class="${d === v ? "on " + v : ""}">${label}</button>`).join("")}</div>
        </div></div>`;
    }).join("") || `<p class="empty">いま、あなたの確認を待っているものはありません。</p>`;
  }

  /* ---------- 中央：120案の図鑑 ---------- */
  function tilePic(i) {
    const showImg = ["done", "partial", "review", "wip"].includes(i.status) && i.media.length;
    return showImg ? `<img src="${esc(i.media[0].s)}" alt="" loading="lazy" decoding="async">` : icon(glyphOf(i));
  }
  function renderBook() {
    $("#sections").innerHTML = D.sections.map(s => {
      const its = D.items.filter(i => i.section === s.key);
      const n = st => its.filter(i => i.status === st).length;
      const mini = [["done", "✓"], ["partial", "½"], ["review", "◆"], ["hold", "Ⅱ"]].filter(([k]) => n(k)).map(([k, m]) => `<i style="color:var(--${k})">${m}${n(k)}</i>`).join("");
      return `<section class="sec" style="--c:var(--sec-${s.key})" aria-label="${esc(s.name)}">
        <header title="${esc(s.key)}. ${esc(s.name)}（${s.from}〜${s.to}）">${icon(META[s.key].glyph)}<span class="key">${s.key}</span><b>${esc(s.name)}</b><span class="mini">${mini}</span></header>
        <div class="tiles">${its.map(i => `
          <button type="button" class="tile ${i.status}" data-id="${i.id}" style="--c:var(--sec-${s.key})" aria-label="${i.id} ${esc(i.title)}（${ST[i.status].name}）">
            <span class="pic">${tilePic(i)}</span>
            <span class="no">${i.id}</span><span class="stamp"><b>${ST[i.status].stamp}</b><i>${ST[i.status].mark}</i></span>
            <span class="star">${icon("star")}</span>
            <span class="ttl">${md(i.title)}</span>
          </button>`).join("")}</div></section>`;
    }).join("");
    applyTileState();
  }
  function matches(i) {
    if (lens === "picked" && !picks.includes(i.id)) return false;
    if (lens !== "all" && lens !== "picked" && i.status !== lens) return false;
    const q = query.trim();
    if (q) {
      const hay = `${i.id} ${i.title} ${i.done_when} ${i.scope || ""} ${secName[i.section]} ${META[i.section].short}`;
      return q.split(/\s+/).every(w => hay.includes(w));
    }
    return true;
  }
  function applyTileState() {
    let shown = 0;
    $$(".tile").forEach(t => {
      const i = byId[t.dataset.id];
      const m = matches(i);
      if (m) shown++;
      t.classList.toggle("dim", !m);
      t.classList.toggle("sel", i.id === current);
      t.classList.toggle("picked", picks.includes(i.id));
    });
    const filtered = lens !== "all" || query.trim();
    $("#bookInfo").innerHTML = filtered
      ? `<b>${shown}</b>件を明るく表示中 <button type="button" class="chipbtn" id="clearFilter">解除</button>`
      : `できた案は写真、これからの案は線画。押すと右に詳細`;
    const cf = $("#clearFilter");
    if (cf) cf.onclick = () => { lens = "all"; query = ""; $("#q").value = ""; renderLens(); applyTileState(); };
  }

  /* 矢印キーで動かすための並び（3列×区分の数に応じた段、それぞれ5×2マス） */
  function gridPos(id) {
    const i = byId[id];
    const k = D.sections.findIndex(s => s.key === i.section);
    const t = Number(id) - Number(D.sections[k].from);
    return {x: (k % 3) * 5 + (t % 5), y: Math.floor(k / 3) * 2 + Math.floor(t / 5)};
  }
  function idAt(x, y) {
    if (x < 0 || x > 14 || y < 0 || y > Math.ceil(D.sections.length / 3) * 2 - 1) return null;
    const k = Math.floor(y / 2) * 3 + Math.floor(x / 5);
    const t = (y % 2) * 5 + (x % 5);
    const s = D.sections[k];
    return s ? String(Number(s.from) + t).padStart(3, "0") : null;
  }

  /* ---------- 右：詳細 ---------- */
  function select(id, opts = {}) {
    if (!byId[id]) return;
    current = id;
    mediaIdx = 0;
    store.set("current", id);
    history.replaceState(null, "", "#item-" + id);
    applyTileState();
    renderDetail();
    if (opts.scroll) $(`.tile[data-id="${id}"]`)?.scrollIntoView({block: "nearest"});
  }
  function viewerHTML(i) {
    const m = i.media;
    if (!m.length) {
      const fog = i.status === "unsorted";
      const msg = {hold: "保留中。線画は内容のイメージです", unsorted: "採用が未定。線画は内容のイメージです", todo: "まだ画像はありません。線画は内容のイメージです"}[i.status] || "この案に合う画像はまだ選んでいません。線画は内容のイメージです";
      return `<div class="ill ${fog ? "fog" : ""}">${icon(glyphOf(i))}</div><div class="vcap"><span>${msg}</span></div>`;
    }
    const e = m[Math.min(mediaIdx, m.length - 1)];
    return `<img src="${esc(e.m)}" alt="${esc(i.title)}の画像" data-zoom="${esc(e.anim ? e.m : e.orig)}">
      ${m.length > 1 ? `<button type="button" class="vnav l" data-media="-1" title="前の画像">${icon("chevL")}</button><button type="button" class="vnav r" data-media="1" title="次の画像">${icon("chevR")}</button>` : ""}
      <div class="vcap"><span>${esc(e.name)}${m.length > 1 ? `（${mediaIdx + 1}/${m.length}）` : ""}</span>
      ${e.anim ? `<a class="anim" href="${esc(e.orig)}" target="_blank" rel="noopener">${icon("play")}動く版（重め）</a>` : ""}</div>`;
  }
  function renderDetail() {
    const i = byId[current];
    const picked = picks.includes(i.id);
    const recs = i.records.map(n => recByName[n]).filter(Boolean);
    $("#detailBody").innerHTML = `
      <div class="dhead" style="--c:var(--sec-${i.section})">
        <span class="idtag">${i.id}</span>
        <span class="sectag">${icon(META[i.section].glyph)}${i.section}. ${esc(META[i.section].short)}</span>
        <span class="st s-${i.status}"><i>${ST[i.status].mark}</i>${ST[i.status].name}</span>
        ${i.adoption ? `<span class="st s-review"><i>◆</i>採用：${esc(i.adoption)}</span>` : ""}
      </div>
      <h3 class="dtitle">${md(i.title)}</h3>
      <div class="viewer" style="--c:var(--sec-${i.section})">${viewerHTML(i)}</div>
      <div><button type="button" class="pickbig ${picked ? "on" : ""}" data-pick="${i.id}">${icon("star")}${picked ? "依頼トレイに入っています（外す）" : "依頼トレイに入れる"}</button> <span class="kbd">Space</span></div>
      <div class="dsec"><h4>何を作るか（完成条件）</h4><p>${md(i.done_when)}</p></div>
      <div class="dsec"><h4>今できている範囲</h4><p>${i.scope ? md(i.scope) : `<span class="none">${["done", "partial"].includes(i.status) ? "範囲のメモはありません。記録を確認してください。" : "まだありません。"}</span>`}</p></div>
      <div class="dsec"><h4>残り</h4><p>${i.remaining ? `${md(i.remaining)}<small class="rsrc">根拠：${esc(i.remaining_source || "")}</small>` : esc(REMAIN[i.status])}</p></div>
      <div class="dsec"><h4>必要な前提</h4>${i.prerequisites.length ? `<ul>${i.prerequisites.map(p => `<li>${md(p)}</li>`).join("")}</ul>` : `<p class="none">記録なし（要確認）</p>`}</div>
      <div class="dsec"><h4>記録</h4>${recs.length ? `<div class="recs">${recs.map(r => `<button type="button" data-rec="${esc(r.name)}" title="${esc(r.title)}">${icon("book")}${esc(r.label)}${i.records_auto.includes(r.name) ? "<small>自動</small>" : ""}</button>`).join("")}</div>` : `<p class="none">関連する記録は見つかりませんでした。</p>`}</div>
      <p class="dsrc">状態の根拠：${esc(i.status_source)}。「自動」の記録は本文の番号から拾ったもので、取りこぼしや誤りがあり得ます。</p>`;
    $$(".frame").forEach(f => f.classList.toggle("hl", i.records.includes(f.dataset.rec)));
  }

  /* ---------- 右：依頼トレイ ---------- */
  function decisionLines() {
    return (D.owner_turn || []).filter(t => decisions[t.key] && decisions[t.key] !== "later").map(t => {
      const opts = t.id ? DECIDE.item : DECIDE.pilot;
      const label = opts.find(([v]) => v === decisions[t.key])?.[1];
      return {key: t.key, text: `${t.id ? t.id + " " : ""}${t.title}：${label}`};
    });
  }
  function renderTray() {
    $("#trayCount").textContent = picks.length;
    $("#trayList").innerHTML = picks.map((id, n) => `
      <li draggable="true" data-idx="${n}">
        <span class="grip" title="ドラッグで並べ替え">${icon("drag")}</span>
        <button type="button" class="t" data-open="${id}" style="all:unset;cursor:pointer;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap"><span class="idtag">${id}</span> ${md(byId[id].title)}</button>
        <span class="ops"><button type="button" data-mv="${n}:-1" title="上へ">${icon("up")}</button><button type="button" data-mv="${n}:1" title="下へ">${icon("down")}</button><button type="button" data-pick="${id}" title="外す">${icon("close")}</button></span>
      </li>`).join("");
    const dl = decisionLines();
    $("#trayEmpty").hidden = picks.length > 0 || dl.length > 0;
    $("#decisions").innerHTML = dl.length ? `<b>決めたこと：</b>${dl.map(d => esc(d.text)).join("／")}` : "";
    $("#copyBtn").disabled = !(picks.length || dl.length);
    $("#viewReqBtn").disabled = !(picks.length || dl.length);
    $("#saveDecBtn").disabled = !(picks.length || Object.keys(decisions).length);
    $("#sharedInfo").textContent = SH ? `共有ファイル：${SH.file.split("/").pop()}（${new Date(SH.saved_at).toLocaleString("ja-JP", { month: "numeric", day: "numeric", hour: "2-digit", minute: "2-digit" })}）を読み込み済み` : "共有ファイルはまだありません";
    renderLens();
  }
  function requestText() {
    const dl = decisionLines();
    if (!picks.length && !dl.length) return "";
    const L = ["蝉Finalの開発について、次のとおりお願いします。", "",
      "始める前に AGENTS.md・HANDOFF.md 冒頭・docs/development/PROGRESS.json を読み、最新の状態と下の内容が合っているか確かめてください。",
      "番号は案の番号（001〜" + D.items[D.items.length - 1].id + "）で、段階の番号ではありません。前提が足りない案や、すでにできている範囲があれば、着手前に教えてください。", ""];
    if (dl.length) {
      L.push("■ 持ち主が決めたこと");
      dl.forEach(d => L.push(`- ${d.text}`));
      L.push("");
    }
    if (picks.length) {
      L.push(`■ 進めてほしい案（${picks.length}件、この順で）`);
      picks.forEach((id, n) => {
        const i = byId[id];
        L.push(`${n + 1}. 【${id}】${i.title}（いまの状態：${ST[i.status].name}）`);
        L.push(`   完成条件：${i.done_when}`);
        if (i.scope) L.push(`   今できている範囲：${i.scope}`);
        if (i.prerequisites.length) L.push(`   前提：${i.prerequisites.join("／")}`);
      });
      L.push("");
    }
    L.push("終わったら、完了・一部完了を PROGRESS.json に記録し、HANDOFF.md を更新してください。決めたことも記録へ反映してください。");
    L.push(`（「${TITLE}」の画面で ${new Date().toLocaleDateString("ja-JP")} に作成。${SH ? `共有ファイル ${SH.file} を読み込んだ後の選択` : "選択と決定はブラウザ内の印で、共有ファイルはまだありません"}）`);
    return L.join("\n");
  }
  async function copyRequest() {
    const text = requestText();
    try { await navigator.clipboard.writeText(text); }
    catch {
      const ta = document.createElement("textarea");
      ta.value = text; document.body.appendChild(ta); ta.select();
      try { document.execCommand("copy"); } catch { /* 手でコピーしてもらう */ }
      ta.remove();
    }
    toast("依頼文をコピーしました。CodexやClaudeへの依頼欄に貼り付けてください。");
  }
  function saveDecisionsFile() {
    const now = new Date();
    const pad = n => String(n).padStart(2, "0");
    const stamp = `${now.getFullYear()}${pad(now.getMonth() + 1)}${pad(now.getDate())}-${pad(now.getHours())}${pad(now.getMinutes())}`;
    const body = {
      format: "cicada-hub-decisions", version: 1,
      saved_at: now.toISOString(),
      note: "進捗画面の「決めたことを保存」で書き出したもの。docs/progress_hub/decisions/ に置き、build_hub_data.py で作り直すと画面と依頼文に反映される。",
      picks: [...picks],
      decisions: Object.fromEntries(Object.entries(decisions).filter(([, v]) => v)),
      labels: {
        picks: picks.map(id => `${id} ${byId[id].title.replace(/\*\*/g, "")}`),
        decisions: decisionLines().map(d => d.text),
      },
    };
    const blob = new Blob([JSON.stringify(body, null, 2) + "\n"], { type: "application/json" });
    const a = document.createElement("a");
    a.href = URL.createObjectURL(blob);
    a.download = `hub_decisions_${stamp}.json`;
    document.body.appendChild(a); a.click(); a.remove();
    setTimeout(() => URL.revokeObjectURL(a.href), 1000);
    toast("書き出しました。ダウンロードしたファイルを docs/progress_hub/decisions/ に置き、build_hub_data.py で作り直すと共有されます。");
  }
  function togglePick(id) {
    picks = picks.includes(id) ? picks.filter(x => x !== id) : [...picks, id];
    savePicks(); renderTray(); applyTileState();
    if (id === current) renderDetail();
  }

  /* ---------- 下の帯：歩み ---------- */
  function renderFilm() {
    const nowName = D.progress_details;
    const lastStage = Math.max(0, ...D.records.map(r => Number((r.name.match(/STAGE(\d+)/) || [0, 0])[1])));
    if ($("#filmRange")) $("#filmRange").textContent = `第1〜${lastStage}段階`;
    $("#strip").innerHTML = D.records.map(r => `
      <button type="button" class="frame ${r.name === nowName ? "now" : ""}" data-rec="${esc(r.name)}" title="${esc(r.title)}">
        ${r.image ? `<img src="${esc(r.image.s)}" alt="" loading="lazy">` : ""}
        <span><b>${esc(r.label)}</b>${esc(r.title.replace(/^第[0-9〜]+段階[：:]\s*/, ""))}</span>
      </button>`).join("");
    const strip = $("#strip");
    requestAnimationFrame(() => { strip.style.scrollBehavior = "auto"; strip.scrollLeft = strip.scrollWidth; strip.style.scrollBehavior = ""; });
    strip.addEventListener("wheel", e => {
      if (Math.abs(e.deltaY) > Math.abs(e.deltaX)) { strip.scrollLeft += e.deltaY; e.preventDefault(); }
    }, {passive: false});
    $("#filmMeta").textContent = `データ作成 ${D.generated_at.slice(5, 16).replace("T", " ")}`;
  }

  /* ---------- 重ねて開く窓 ---------- */
  let lastFocus = null;
  function openModal(html, cls = "") {
    lastFocus = document.activeElement;
    const ov = $("#overlay");
    ov.className = "overlay " + cls;
    ov.innerHTML = `<div class="modal" role="dialog" aria-modal="true">${html}</div>`;
    ov.hidden = false;
    ov.querySelector("[data-close]")?.focus();
  }
  function closeModal() {
    const ov = $("#overlay");
    if (ov.hidden) return false;
    ov.hidden = true; ov.innerHTML = "";
    lastFocus?.focus?.();
    return true;
  }
  function openRecord(name) {
    const r = recByName[name];
    if (!r) return;
    const k = D.records.indexOf(r);
    const prev = D.records[k - 1], next = D.records[k + 1];
    openModal(`<header>${icon("book")}<h2>${esc(r.title)}</h2>
        ${prev ? `<button type="button" class="iconbtn" data-rec="${esc(prev.name)}" title="${esc(prev.title)}">${icon("chevL")}${esc(prev.label)}</button>` : ""}
        ${next ? `<button type="button" class="iconbtn" data-rec="${esc(next.name)}" title="${esc(next.title)}">${esc(next.label)}${icon("chevR")}</button>` : ""}
        <a class="iconbtn" href="${esc(r.file)}" target="_blank" rel="noopener" title="元のMarkdownを開く">${icon("ext")}元のファイル</a>
        <button type="button" class="iconbtn" data-close title="閉じる（Esc）">${icon("close")}</button></header>
      <div class="mbody reader">${R[name] || "<p>本文を読み込めませんでした。hub_records.js を作り直してください。</p>"}</div>`, "readerbox");
    $$("#overlay img[data-src]").forEach(img => { img.src = img.dataset.src; img.loading = "lazy"; });
  }
  function openLightbox(src, caption) {
    openModal(`<header>${icon("photo")}<h2>${esc(caption)}</h2><a class="iconbtn" href="${esc(src)}" target="_blank" rel="noopener">${icon("ext")}別に開く</a><button type="button" class="iconbtn" data-close>${icon("close")}</button></header>
      <div class="mbody" style="padding:0"><img src="${esc(src)}" alt=""></div>`, "lightbox");
  }
  function openRequestModal() {
    openModal(`<header>${icon("copy")}<h2>AIへの依頼文</h2><button type="button" class="btn" id="copyBtn2">${icon("copy")}コピー</button><button type="button" class="iconbtn" data-close>${icon("close")}</button></header>
      <div class="mbody"><textarea readonly style="width:100%;min-height:52vh;background:var(--panel-2);color:var(--ink);border:1px solid var(--line-2);border-radius:.5em;padding:.8em;font:13px/1.65 var(--mono)">${esc(requestText())}</textarea>
      <p class="note">${storageNote()}</p></div>`);
    $("#copyBtn2").onclick = copyRequest;
  }
  const storageNote = () => "☆の選択・順番・決定ボタンは、このブラウザの中（localStorage）だけに残ります。再読込しても消えませんが、別のブラウザやMac、GitHub、PROGRESS.json には反映されません。AIへ伝えるときは依頼文をコピーして送るか、「決めたことを保存」で書き出したファイルを docs/progress_hub/decisions/ に置いて作り直してください（一番新しいファイルを読み込み、画面と依頼文に反映します）。";
  function openHelp() {
    openModal(`<header>${icon("info")}<h2>使い方と、番号の見分け方</h2><button type="button" class="iconbtn" data-close>${icon("close")}</button></header>
      <div class="mbody help">
        <h3 style="margin-bottom:.5em">番号の見分け方</h3>
        <dl>
          <dt><span class="idtag">001〜${D.items[D.items.length - 1].id}</span></dt><dd>案（実装候補の番号）。001〜120 が最初の120案、121 から追加の区分。順番にこなす段階ではありません</dd>
          <dt><b>第1〜${Math.max(0, ...D.records.map(r => Number((r.name.match(/STAGE(\d+)/) || [0, 0])[1])))}段階</b></dt><dd>実際に進めた作業のまとまり（下の「歩み」）。案の番号とは別</dd>
          <dt><code>v7</code></dt><dd>蝉モデルの版（Blender）</dd>
          <dt><code>v037</code></dt><dd>観察の版（Godot）。v036・v037 は .command から起動</dd>
        </dl>
        <h3 style="margin:1.2em 0 .5em">マスの見方</h3>
        <dl>
          <dt>写真</dt><dd>完了・一部できた案の、実際の確認画像（Claudeが記録から選んだもの）</dd>
          <dt>線画</dt><dd>これからの案。中身のイメージを表した絵で、実物ではありません</dd>
          <dt>斜線・霧</dt><dd>保留（休止）・未分類（採用が未定）</dd>
          <dt>青く光る枠</dt><dd>あなたの確認待ち</dd>
        </dl>
        <h3 style="margin:1.2em 0 .5em">キーボード</h3>
        <dl>
          <dt><span class="kbd">← ↑ → ↓</span></dt><dd>図鑑のマスを移動</dd>
          <dt><span class="kbd">Space</span></dt><dd>選んだ案を依頼トレイに入れる／外す</dd>
          <dt><span class="kbd">Enter</span></dt><dd>選んだ案の記録を読む</dd>
          <dt><span class="kbd">/</span></dt><dd>検索へ</dd>
          <dt><span class="kbd">Esc</span></dt><dd>窓を閉じる・検索を解除</dd>
          <dt><span class="kbd">?</span></dt><dd>この案内</dd>
        </dl>
        <h3 style="margin:1.2em 0 .5em">保存と更新</h3>
        <p>${storageNote()}</p>
        <p>完了・一部完了は <code>docs/development/PROGRESS.json</code> だけが正です。更新したら <code>python3 docs/progress_hub/build_hub_data.py</code> を実行し、この画面を再読込します。</p>
      </div>`);
  }
  function openNames() {
    openModal(`<header>${icon("star")}<h2>画面の名前は未決定です</h2><button type="button" class="iconbtn" data-close>${icon("close")}</button></header>
      <div class="mbody names"><p style="margin-top:0">持ち主が選ぶまで「${esc(D.settings.title)}」を仮題として使っています。「試しに表示」は、このブラウザでの見え方を変えるだけです。</p>
      <ul>${D.settings.title_candidates.map((c, n) => `<li><span class="idtag" style="--x:0">${n + 1}</span><div><b>${esc(c.name)}</b>${c.name === D.settings.title ? '　<span class="prov" style="margin:0">いまの仮題</span>' : ""}<br><small>${esc(c.note)}</small></div>
        <button type="button" class="${TITLE === c.name ? "btn" : "btn ghost"}" data-title="${esc(c.name)}">${TITLE === c.name ? "表示中" : "試しに表示"}</button></li>`).join("")}</ul>
      <p class="note">決まったら <code>hub_settings.json</code> の <code>title</code> を書き換え、<code>title_is_provisional</code> を <code>false</code> にして、<code>build_hub_data.py</code> を実行します。</p></div>`);
  }
  let toastTimer;
  function toast(msg) {
    const t = $("#toast");
    t.textContent = msg; t.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => { t.hidden = true; }, 2600);
  }

  /* ---------- ふきだし（マスに乗せたとき） ---------- */
  function bindTip() {
    const tip = $("#tip");
    $("#sections").addEventListener("mouseover", e => {
      const t = e.target.closest(".tile");
      if (!t) return;
      const i = byId[t.dataset.id];
      tip.innerHTML = `<b>${i.id} ${md(i.title)}</b>${ST[i.status].mark} ${ST[i.status].name}・${esc(META[i.section].short)}`;
      tip.hidden = false;
      const r = t.getBoundingClientRect();
      const tw = tip.offsetWidth, th = tip.offsetHeight;
      let x = r.left + r.width / 2 - tw / 2, y = r.top - th - 8;
      if (y < 6) y = r.bottom + 8;
      x = Math.max(6, Math.min(x, innerWidth - tw - 6));
      tip.style.left = x + "px"; tip.style.top = y + "px";
    });
    $("#sections").addEventListener("mouseout", e => { if (!e.relatedTarget?.closest?.(".tile")) tip.hidden = true; });
  }

  /* ---------- 並べ替え（ドラッグ） ---------- */
  function bindDrag() {
    const list = $("#trayList");
    let from = null;
    list.addEventListener("dragstart", e => { const li = e.target.closest("li"); if (!li) return; from = +li.dataset.idx; li.classList.add("dragging"); e.dataTransfer.effectAllowed = "move"; e.dataTransfer.setData("text/plain", String(from)); });
    list.addEventListener("dragover", e => { const li = e.target.closest("li"); if (!li) return; e.preventDefault(); $$("li", list).forEach(x => x.classList.toggle("over", x === li)); });
    list.addEventListener("dragleave", e => { if (!list.contains(e.relatedTarget)) $$("li", list).forEach(x => x.classList.remove("over")); });
    list.addEventListener("drop", e => {
      const li = e.target.closest("li"); if (!li || from === null) return;
      e.preventDefault();
      const to = +li.dataset.idx;
      const [m] = picks.splice(from, 1); picks.splice(to, 0, m);
      from = null; savePicks(); renderTray();
    });
    list.addEventListener("dragend", () => { from = null; $$("li", list).forEach(x => x.classList.remove("dragging", "over")); });
  }

  /* ---------- 操作のまとめ ---------- */
  document.addEventListener("click", e => {
    const el = e.target;
    if (el.closest("[data-close]") || el.id === "overlay") { closeModal(); return; }
    const pk = el.closest("[data-pick]");
    if (pk) { togglePick(pk.dataset.pick); return; }
    const mv = el.closest("[data-mv]");
    if (mv) { const [n, d] = mv.dataset.mv.split(":").map(Number); const m = n + d; if (m >= 0 && m < picks.length) { [picks[n], picks[m]] = [picks[m], picks[n]]; savePicks(); renderTray(); } return; }
    const dc = el.closest("[data-decide]");
    if (dc) { const k = dc.dataset.decide, v = dc.dataset.v; decisions[k] = decisions[k] === v ? undefined : v; if (!decisions[k]) delete decisions[k]; store.set("decisions", decisions); renderTurn(); renderTray(); return; }
    const ln = el.closest("[data-lens]");
    if (ln) { lens = lens === ln.dataset.lens ? "all" : ln.dataset.lens; renderLens(); applyTileState(); return; }
    const md_ = el.closest("[data-media]");
    if (md_) { const n = byId[current].media.length; mediaIdx = (mediaIdx + Number(md_.dataset.media) + n) % n; $(".viewer").innerHTML = viewerHTML(byId[current]); return; }
    const zm = el.closest("[data-zoom]");
    if (zm) { openLightbox(zm.dataset.zoom, `${current} ${byId[current].title}`); return; }
    const rec = el.closest("[data-rec]");
    if (rec && rec.dataset.rec) { e.preventDefault(); openRecord(rec.dataset.rec); return; }
    const tt = el.closest("[data-title]");
    if (tt) { TITLE = tt.dataset.title; store.set("titleTry", TITLE === D.settings.title ? null : TITLE); applyTitle(); openNames(); return; }
    const tile = el.closest(".tile");
    if (tile) { select(tile.dataset.id); return; }
    const op = el.closest("[data-open]");
    if (op) { closeModal(); select(op.dataset.open, {scroll: true}); return; }
  });
  document.addEventListener("keydown", e => {
    const typing = e.target.matches("input, textarea");
    if (e.key === "Escape") {
      if (closeModal()) return;
      if (typing) { e.target.blur(); }
      if (query || lens !== "all") { query = ""; lens = "all"; $("#q").value = ""; renderLens(); applyTileState(); }
      return;
    }
    if (typing || e.metaKey || e.ctrlKey || e.altKey) return;
    if (!$("#overlay").hidden) return;
    if (e.key === "/") { e.preventDefault(); $("#q").focus(); return; }
    if (e.key === "?") { openHelp(); return; }
    if (e.key === " ") { e.preventDefault(); togglePick(current); return; }
    if (e.key === "Enter") { e.preventDefault(); const r = byId[current].records[0]; if (r) openRecord(r); else toast("この案には、まだ関連する記録がありません。"); return; }
    const mv = {ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1]}[e.key];
    if (mv) {
      e.preventDefault();
      const p = gridPos(current);
      const id = idAt(p.x + mv[0], p.y + mv[1]);
      if (id) select(id);
    }
  });
  $("#q").addEventListener("input", e => { query = e.target.value; applyTileState(); });
  $("#themeBtn").onclick = toggleTheme;
  $("#helpBtn").onclick = openHelp;
  $("#provBadge").onclick = openNames;
  $("#copyBtn").onclick = copyRequest;
  $("#saveDecBtn").onclick = saveDecisionsFile;
  $("#viewReqBtn").onclick = openRequestModal;
  $("#readNow").onclick = () => openRecord(D.progress_details);
  $("#storageInfo").title = storageNote();

  /* ---------- はじめの描画 ---------- */
  applyTitle();
  document.documentElement.dataset.theme === "light" ? ($("#themeBtn").innerHTML = icon("moon") + "<span>暗く</span>") : ($("#themeBtn").innerHTML = icon("sun") + "<span>明るく</span>");
  renderLens();
  renderNow();
  renderTurn();
  renderBook();
  renderFilm();
  renderDetail();
  renderTray();
  bindTip();
  bindDrag();
})();
