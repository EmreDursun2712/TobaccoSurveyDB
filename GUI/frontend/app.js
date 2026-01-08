const out = document.getElementById("output");
const healthOut = document.getElementById("healthOut");
const factsOut = document.getElementById("factsOut");
const crudOut = document.getElementById("crudOut");
const buttonsDiv = document.getElementById("buttons");

function showJSON(el, obj) {
  el.textContent = JSON.stringify(obj, null, 2);
}

// If backend returns {columns:[...], rows:[{...},{...}]} or rows:[[...],[...]]
// render it as an HTML table.
function renderResult(containerEl, data) {
  if (!data) {
    containerEl.textContent = "";
    return;
  }

  // If it's an error object
  if (data.error || data.status) {
    containerEl.textContent = JSON.stringify(data, null, 2);
    return;
  }

  // Table-capable format
  if (Array.isArray(data.columns) && Array.isArray(data.rows)) {
    const rowsAsArrays = data.rows.map(r => {
      if (Array.isArray(r)) return r;           // already array row
      return data.columns.map(c => r?.[c]);     // object row -> array row
    });

    containerEl.innerHTML = buildTableHTML(data.columns, rowsAsArrays);
    return;
  }

  // fallback
  containerEl.textContent = JSON.stringify(data, null, 2);
}

function buildTableHTML(columns, rows) {
  const esc = (s) =>
    String(s ?? "")
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;");

  let html = `<table class="tbl"><thead><tr>`;
  for (const c of columns) html += `<th>${esc(c)}</th>`;
  html += `</tr></thead><tbody>`;

  for (const r of rows) {
    html += `<tr>`;
    for (const cell of r) html += `<td>${esc(cell)}</td>`;
    html += `</tr>`;
  }

  html += `</tbody></table>`;
  return html;
}

async function api(path, options = {}) {
  const res = await fetch(path, options);
  const text = await res.text();
  let data;
  try { data = JSON.parse(text); } catch { data = { raw: text }; }
  if (!res.ok) {
    throw { status: res.status, data };
  }
  return data;
}

async function loadHealth() {
  try {
    const data = await api("/api/health");
    showJSON(healthOut, data);
  } catch (e) {
    showJSON(healthOut, e);
  }
}

async function loadQueries() {
  const queries = await api("/api/queries");
  buttonsDiv.innerHTML = "";

  queries.forEach(q => {
    const btn = document.createElement("button");
    btn.textContent = q.title;
    btn.title = q.description;

    btn.onclick = async () => {
      try {
        let url = `/api/run?id=${encodeURIComponent(q.id)}`;

        // stored proc demo uses optional params from inputs
        if (q.id === "sp_demo_count_over_min") {
          const code = document.getElementById("sp_code").value.trim() || "col002";
          const min  = document.getElementById("sp_min").value.trim()  || "20";
          url += `&code=${encodeURIComponent(code)}&min=${encodeURIComponent(min)}`;
        }

        const data = await api(url);
        renderResult(out, data);
      } catch (e) {
        renderResult(out, e.data ? e.data : e);
      }
    };

    buttonsDiv.appendChild(btn);
  });
}

async function refreshFacts() {
  const limit = document.getElementById("limitFacts").value || "20";
  try {
    const data = await api(`/api/facts?limit=${encodeURIComponent(limit)}`);
    showJSON(factsOut, data);
  } catch (e) {
    showJSON(factsOut, e);
  }
}

async function fillSelect(selectEl, items) {
  selectEl.innerHTML = "";
  items.forEach(it => {
    const opt = document.createElement("option");
    opt.value = it.id;
    opt.textContent = `${it.id} — ${it.name}`;
    selectEl.appendChild(opt);
  });
}

async function loadDims() {
  const [states, areas, indicators] = await Promise.all([
    api("/api/states"),
    api("/api/areas"),
    api("/api/indicators?codes=col001,col002,col006,col010,col013,col028")
  ]);
  await fillSelect(document.getElementById("c_state"), states);
  await fillSelect(document.getElementById("c_area"), areas);
  await fillSelect(document.getElementById("c_ind"), indicators);
}

document.getElementById("btnHealth").onclick = loadHealth;
document.getElementById("refreshFacts").onclick = refreshFacts;

document.getElementById("createBtn").onclick = async () => {
  const body = {
    state_id: parseInt(document.getElementById("c_state").value, 10),
    area_id: parseInt(document.getElementById("c_area").value, 10),
    indicator_id: parseInt(document.getElementById("c_ind").value, 10),
    value: parseFloat(document.getElementById("c_val").value)
  };
  try {
    const data = await api("/api/facts", {
      method: "POST",
      headers: {"Content-Type":"application/json"},
      body: JSON.stringify(body)
    });
    showJSON(crudOut, data);
  } catch (e) {
    showJSON(crudOut, e);
  }
  await refreshFacts();
};

document.getElementById("updateBtn").onclick = async () => {
  const id = document.getElementById("u_id").value.trim();
  const body = { value: parseFloat(document.getElementById("u_val").value) };
  try {
    const data = await api(`/api/facts?id=${encodeURIComponent(id)}`, {
      method: "PUT",
      headers: {"Content-Type":"application/json"},
      body: JSON.stringify(body)
    });
    showJSON(crudOut, data);
  } catch (e) {
    showJSON(crudOut, e);
  }
  await refreshFacts();
};

document.getElementById("deleteBtn").onclick = async () => {
  const id = document.getElementById("d_id").value.trim();
  try {
    const data = await api(`/api/facts?id=${encodeURIComponent(id)}`, { method: "DELETE" });
    showJSON(crudOut, data);
  } catch (e) {
    showJSON(crudOut, e);
  }
  await refreshFacts();
};

// bootstrap
loadHealth();
loadQueries();
loadDims().then(refreshFacts);
