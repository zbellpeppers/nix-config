// Frontend B: downloads a static per-index JSON once, filters in JS.
// The backend only serves /data/<index>.json and /api/preview.
const q = document.getElementById("q");
const resultsEl = document.getElementById("results");
const detailEl = document.getElementById("detail");
const statusEl = document.getElementById("status");
const tabsEl = document.getElementById("tabs");
let currentIndex = "all";
let cache = {}; // index -> [names]
let current = []; // [{index, name}]
let selected = -1;
let timer = null;
// true once the user picks a result by hand (click / arrow keys);
// cleared on the next keystroke or tab switch, which re-arms auto-select.
let manual = false;

function score(query, name) {
  const sQuery = query.toLowerCase();
  const n = name.toLowerCase();
  if (sQuery === n) return 1000;
  if (n.startsWith(sQuery)) return 600 + sQuery.length;
  const idx = n.indexOf(sQuery);
  if (idx !== -1) return 300 + (idx > 0 && ".-/".includes(n[idx - 1]) ? 100 : 0) - Math.floor(idx / 10);
  let pos = 0, total = 0, prev = -2;
  for (const ch of sQuery) {
    const nxt = n.indexOf(ch, pos);
    if (nxt === -1) return -1;
    total += 10 + (nxt === prev + 1 ? 5 : 0) - (nxt - pos);
    pos = nxt + 1;
    prev = nxt;
  }
  return total;
}

async function loadIndex(index) {
  if (!cache[index]) {
    const r = await fetch(`/data/${encodeURIComponent(index)}.json`);
    cache[index] = await r.json();
  }
  return cache[index];
}

async function init() {
  const r = await fetch("/api/indexes");
  const { indexes } = await r.json();
  const tabs = [
    { name: "all", count: indexes.reduce((n, t) => n + t.count, 0) },
    ...indexes,
  ];
  for (const t of tabs) {
    const b = document.createElement("button");
    b.textContent = `${t.name} (${t.count.toLocaleString()})`;
    b.className = t.name === currentIndex ? "active" : "";
    b.addEventListener("click", async () => {
      currentIndex = t.name;
      manual = false;
      tabsEl.querySelectorAll("button").forEach((x) => x.classList.remove("active"));
      b.classList.add("active");
      if (currentIndex === "all") {
        await Promise.all(indexes.map((t) => loadIndex(t.name)));
      } else {
        await loadIndex(currentIndex);
      }
      run();
    });
    tabsEl.appendChild(b);
  }
  statusEl.textContent =
    "data loaded on demand per index · indexed " +
    indexes.map((i) => `${i.name}: ${i.last_indexed_at || "?"}`).join(" · ");
  if (currentIndex === "all") {
    await Promise.all(indexes.map((t) => loadIndex(t.name)));
  } else {
    await loadIndex(currentIndex);
  }
}

function run() {
  const query = q.value.trim();
  if (!query) {
    current = [];
    selected = -1;
    resultsEl.innerHTML = "";
    detailEl.innerHTML = "<p>Pick a result to see its preview.</p>";
    return;
  }
  const scored = [];
  const sources =
    currentIndex === "all" ? Object.entries(cache) : [[currentIndex, cache[currentIndex] || []]];
  for (const [index, names] of sources) {
    for (const name of names) {
      const s = score(query, name);
      if (s >= 0) scored.push({ index, name, s });
    }
  }
  scored.sort((a, b) => b.s - a.s || a.name.length - b.name.length || a.name.localeCompare(b.name));
  current = scored.slice(0, 200);
  selected = current.length ? 0 : -1;
  resultsEl.innerHTML = current
    .map(
      (hit, i) =>
        `<li data-i="${i}" class="${i === selected ? "selected" : ""}">` +
        `<span class="idx">${esc(hit.index)}/</span> ${esc(hit.name)}</li>`
    )
    .join("");
  resultsEl.querySelectorAll("li").forEach((li) =>
    li.addEventListener("click", () => show(+li.dataset.i))
  );
  // Auto-select the top match while typing; manual picks (arrows/clicks)
  // keep control until the next keystroke.
  if (current.length && !manual) show(0, true);
}

async function fetchSource(index, name) {
  try {
    const r = await fetch(
      `/api/source?index=${encodeURIComponent(index)}&name=${encodeURIComponent(name)}`
    );
    if (!r.ok) return "";
    return (await r.json()).url || "";
  } catch {
    return ""; // source is a bonus row; never block the preview
  }
}

async function show(i, auto = false) {
  if (!auto) manual = true;
  selected = i;
  resultsEl.querySelectorAll("li").forEach((li, j) =>
    li.classList.toggle("selected", j === i)
  );
  const hit = current[i];
  if (!hit) return;
  detailEl.innerHTML = "<p>loading preview…</p>";
  try {
    const [data, sourceUrl] = await Promise.all([
      fetchPreview(hit.index, hit.name),
      fetchSource(hit.index, hit.name),
    ]);
    renderPreview(detailEl, hit.index, hit.name, data, sourceUrl);
  } catch (e) {
    detailEl.innerHTML = `<p>preview failed: ${esc(e.message)}</p>`;
  }
}

q.addEventListener("input", () => {
  manual = false;
  clearTimeout(timer);
  timer = setTimeout(run, 60);
});
q.addEventListener("keydown", (e) => {
  if (e.key === "ArrowDown") { e.preventDefault(); if (selected < current.length - 1) show(selected + 1); }
  if (e.key === "ArrowUp") { e.preventDefault(); if (selected > 0) show(selected - 1); }
  if (e.key === "Enter" && selected >= 0) show(selected);
});

init();