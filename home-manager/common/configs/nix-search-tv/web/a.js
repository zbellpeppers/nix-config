// Frontend A: every keystroke hits /api/search; the server filters.
const q = document.getElementById("q");
const resultsEl = document.getElementById("results");
const detailEl = document.getElementById("detail");
const statusEl = document.getElementById("status");
const tabsEl = document.getElementById("tabs");
let currentIndex = "all";
let current = [];
let selected = -1;
let timer = null;

async function init() {
  const r = await fetch("/api/status");
  const status = await r.json();
  const tabs = [{ name: "all", count: status.total }, ...status.indexes];
  for (const t of tabs) {
    const b = document.createElement("button");
    b.textContent = `${t.name} (${t.count.toLocaleString()})`;
    b.className = t.name === currentIndex ? "active" : "";
    b.addEventListener("click", () => {
      currentIndex = t.name;
      tabsEl.querySelectorAll("button").forEach((x) => x.classList.remove("active"));
      b.classList.add("active");
      run();
    });
    tabsEl.appendChild(b);
  }
  statusEl.textContent =
    `${status.total.toLocaleString()} entries · indexed ` +
    status.indexes.map((i) => `${i.name}: ${i.last_indexed_at || "?"}`).join(" · ");
}

async function run() {
  const query = q.value.trim();
  if (!query) {
    current = [];
    resultsEl.innerHTML = "";
    return;
  }
  const r = await fetch(
    `/api/search?q=${encodeURIComponent(query)}&index=${encodeURIComponent(currentIndex)}`
  );
  const data = await r.json();
  current = data.results;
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
}

async function show(i) {
  selected = i;
  resultsEl.querySelectorAll("li").forEach((li, j) =>
    li.classList.toggle("selected", j === i)
  );
  const hit = current[i];
  if (!hit) return;
  detailEl.innerHTML = "<p>loading preview…</p>";
  try {
    renderPreview(detailEl, hit.index, hit.name, await fetchPreview(hit.index, hit.name));
  } catch (e) {
    detailEl.innerHTML = `<p>preview failed: ${esc(e.message)}</p>`;
  }
}

q.addEventListener("input", () => {
  clearTimeout(timer);
  timer = setTimeout(run, 120);
});
q.addEventListener("keydown", (e) => {
  if (e.key === "ArrowDown") { e.preventDefault(); if (selected < current.length - 1) show(selected + 1); }
  if (e.key === "ArrowUp") { e.preventDefault(); if (selected > 0) show(selected - 1); }
  if (e.key === "Enter" && selected >= 0) show(selected);
});

init();