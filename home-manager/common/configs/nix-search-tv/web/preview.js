// Shared detail-pane rendering for both frontends. Handles package
// previews (data.meta.*) and option previews (top-level fields).

function esc(s) {
  return String(s ?? "").replace(/[&<>"']/g, (c) =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

function field(label, value, asLink) {
  if (value === undefined || value === null || value === "") return "";
  if (Array.isArray(value) && !value.length) return "";
  let rendered;
  if (asLink) {
    rendered = `<a href="${esc(value)}" target="_blank" rel="noopener">${esc(value)}</a>`;
  } else if (Array.isArray(value)) {
    rendered = value
      .map((v) =>
        v && typeof v === "object" && v.url
          ? `<a href="${esc(v.url)}" target="_blank" rel="noopener">${esc(v.url)}</a>`
          : esc(v)
      )
      .join(", ");
  } else if (typeof value === "object") {
    rendered = `<code>${esc(JSON.stringify(value))}</code>`;
  } else {
    rendered = esc(value);
  }
  return `<dt>${esc(label)}</dt><dd>${rendered}</dd>`;
}

function renderPreview(el, index, name, data, sourceUrl) {
  const meta = data.meta || {};
  // noogle entries carry meta.title / signature / aliases / lambda_expr
  // and content.content (markdown docs) instead of name/description.
  const isNoogle = index === "noogle";
  const title = meta.title || meta.name || data._key || name;
  const desc = meta.description || meta.signature || data.description || "";
  const homepage =
    meta.homepage ||
    data.homepage ||
    (isNoogle && meta.title ? `https://noogle.dev/f/${meta.title.replaceAll(".", "/")}` : "");
  const rows = [
    field("version", meta.name && meta.name !== title ? "" : "", false),
    field("homepage", homepage, true),
    field("source", sourceUrl, true),
    field("license", meta.license?.fullName || meta.license?.shortName, false),
    field("main program", meta.mainProgram, false),
    field("platforms", meta.platforms, false),
    field("maintainers", (meta.maintainers || []).map((m) => m.name || m.github), false),
    field("aliases", (meta.aliases || []).map((a) => a.join(".")), false),
    field("type", data.type, false),
    field("default", data.default, false),
    field("example", data.example, false),
    field("declarations", data.declarations, false),
  ].join("");
  const impl = meta.lambda_expr
    ? `<h3>implementation</h3><pre><code>${esc(meta.lambda_expr)}</code></pre>`
    : "";
  const docs = data.content?.content
    ? `<h3>docs</h3><pre>${esc(data.content.content)}</pre>`
    : "";
  el.innerHTML = `
    <h2>${esc(title)}</h2>
    <p class="desc">${esc(desc)}</p>
    <dl>${rows}</dl>
    ${impl}
    ${docs}
    <button id="copy-attr" type="button">Copy <code>${esc(index)}/ ${esc(name)}</code></button>
    <details><summary>raw JSON</summary><pre>${esc(JSON.stringify(data, null, 2))}</pre></details>`;
  document.getElementById("copy-attr").addEventListener("click", (e) => {
    navigator.clipboard.writeText(`${index}/ ${name}`);
    e.target.textContent = "Copied!";
    setTimeout(() => (e.target.textContent = "Copy"), 1200);
  });
}

async function fetchPreview(index, name) {
  const r = await fetch(
    `/api/preview?index=${encodeURIComponent(index)}&name=${encodeURIComponent(name)}`
  );
  if (!r.ok) throw new Error(`preview ${r.status}`);
  return r.json();
}