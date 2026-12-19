pub const css =
    \\:root {
    \\  --bg: #0b0e14;
    \\  --surface: #111622;
    \\  --surface-2: #171e2e;
    \\  --border: #252f44;
    \\  --text: #e6edf7;
    \\  --muted: #8b9bb4;
    \\  --accent: #38bdf8;
    \\  --accent-soft: rgba(56,189,248,0.14);
    \\  --green: #34d399;
    \\  --purple: #a78bfa;
    \\  --amber: #fbbf24;
    \\  --mono: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
    \\  --sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Inter, Roboto, sans-serif;
    \\}
    \\html[data-theme="paper"] {
    \\  --bg: #f8fafc;
    \\  --surface: #ffffff;
    \\  --surface-2: #f1f5f9;
    \\  --border: #cbd5e1;
    \\  --text: #0f172a;
    \\  --muted: #475569;
    \\  --accent: #0284c7;
    \\  --accent-soft: rgba(2,132,199,0.1);
    \\}
    \\html[data-theme="terminal"] {
    \\  --bg: #050a07;
    \\  --surface: #0a140d;
    \\  --surface-2: #0f1f14;
    \\  --border: #1e3a27;
    \\  --text: #d1fae5;
    \\  --muted: #6ee7b7;
    \\  --accent: #34d399;
    \\  --accent-soft: rgba(52,211,153,0.12);
    \\}
    \\* { box-sizing: border-box; }
    \\body { margin: 0; font-family: var(--sans); background: var(--bg); color: var(--text); line-height: 1.6; }
    \\a { color: var(--accent); text-decoration: none; }
    \\a:hover { text-decoration: underline; }
    \\.ff-topbar {
    \\  position: sticky; top: 0; z-index: 40; height: 56px;
    \\  display: flex; align-items: center; justify-content: space-between;
    \\  padding: 0 20px; background: var(--surface); border-bottom: 1px solid var(--border);
    \\}
    \\.ff-brand { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 16px; color: var(--text); }
    \\.ff-brand-dot { width: 10px; height: 10px; border-radius: 999px; background: var(--accent); box-shadow: 0 0 12px var(--accent); }
    \\.ff-top-actions { display: flex; align-items: center; gap: 10px; }
    \\.ff-search {
    \\  background: var(--surface-2); border: 1px solid var(--border); color: var(--text);
    \\  padding: 6px 12px; border-radius: 8px; width: 220px; font-size: 13px;
    \\}
    \\.ff-search:focus { outline: none; border-color: var(--accent); }
    \\.ff-btn {
    \\  background: var(--surface-2); border: 1px solid var(--border); color: var(--text);
    \\  padding: 6px 10px; border-radius: 8px; font-size: 12px; cursor: pointer; font-weight: 500;
    \\}
    \\.ff-btn:hover { border-color: var(--accent); color: var(--accent); }
    \\.ff-live-pill {
    \\  display: inline-flex; align-items: center; gap: 6px; font-size: 12px;
    \\  color: var(--green); background: rgba(52,211,153,0.1); border: 1px solid rgba(52,211,153,0.28);
    \\  padding: 4px 10px; border-radius: 999px;
    \\}
    \\.ff-live-dot { width: 7px; height: 7px; border-radius: 999px; background: var(--green); }
    \\.ff-layout { display: grid; grid-template-columns: 250px minmax(0, 1fr) 210px; max-width: 1440px; margin: 0 auto; min-height: calc(100vh - 56px); }
    \\.ff-sidebar { border-right: 1px solid var(--border); padding: 20px 16px; position: sticky; top: 56px; height: calc(100vh - 56px); overflow-y: auto; }
    \\.ff-nav-group { margin-bottom: 18px; }
    \\.ff-nav-label { font-size: 11px; text-transform: uppercase; letter-spacing: 0.08em; color: var(--muted); margin-bottom: 6px; font-weight: 600; }
    \\.ff-nav-link { display: block; padding: 6px 10px; border-radius: 7px; color: var(--text); font-size: 14px; margin-bottom: 2px; }
    \\.ff-nav-link:hover { background: var(--surface-2); text-decoration: none; }
    \\.ff-nav-link.active { background: var(--accent-soft); color: var(--accent); font-weight: 600; }
    \\.ff-main { padding: 36px 48px 80px; max-width: 900px; width: 100%; }
    \\.ff-doc-title { font-size: 32px; line-height: 1.2; margin: 0 0 8px; letter-spacing: -0.02em; }
    \\.ff-doc-desc { color: var(--muted); font-size: 16px; margin: 0 0 28px; }
    \\.ff-main h2 { margin-top: 34px; font-size: 22px; border-bottom: 1px solid var(--border); padding-bottom: 6px; }
    \\.ff-main h3 { margin-top: 24px; font-size: 17px; }
    \\.ff-anchor { color: var(--muted); opacity: 0; margin-right: 6px; font-weight: 400; }
    \\h2:hover .ff-anchor, h3:hover .ff-anchor { opacity: 1; }
    \\code { font-family: var(--mono); background: var(--surface-2); padding: 2px 6px; border-radius: 5px; font-size: 0.9em; }
    \\pre.ff-code { background: var(--surface); border: 1px solid var(--border); border-radius: 10px; padding: 14px 16px; overflow-x: auto; }
    \\pre.ff-code code { background: transparent; padding: 0; font-size: 13px; }
    \\blockquote { border-left: 3px solid var(--accent); margin: 16px 0; padding: 8px 16px; background: var(--accent-soft); border-radius: 0 8px 8px 0; }
    \\.ff-toc { padding: 24px 16px; position: sticky; top: 56px; height: calc(100vh - 56px); overflow-y: auto; font-size: 13px; }
    \\.ff-toc-link { display: block; color: var(--muted); padding: 4px 0; }
    \\.ff-toc-link.lvl-3 { padding-left: 12px; font-size: 12px; }
    \\.ff-widget { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; margin: 20px 0; overflow: hidden; }
    \\.ff-widget-header { display: flex; align-items: center; gap: 10px; padding: 10px 14px; background: var(--surface-2); border-bottom: 1px solid var(--border); font-size: 13px; }
    \\.ff-meta { margin-left: auto; color: var(--muted); font-family: var(--mono); font-size: 11px; }
    \\.ff-badge { font-family: var(--mono); font-size: 10px; font-weight: 700; padding: 2px 6px; border-radius: 5px; letter-spacing: 0.05em; }
    \\.ff-badge-struct { background: rgba(167,139,250,0.2); color: var(--purple); }
    \\.ff-badge-hex { background: rgba(56,189,248,0.2); color: var(--accent); }
    \\.ff-badge-packet { background: rgba(52,211,153,0.2); color: var(--green); }
    \\.ff-byte-map { display: flex; gap: 4px; padding: 12px 14px; overflow-x: auto; }
    \\.ff-byte-cell { background: var(--surface-2); border: 1px solid var(--border); border-radius: 6px; padding: 8px 10px; min-width: 64px; display: flex; flex-direction: column; justify-content: space-between; font-size: 12px; }
    \\.ff-pad { border-style: dashed; opacity: 0.7; font-family: var(--mono); font-size: 11px; color: var(--amber); justify-content: center; align-items: center; }
    \\.ff-cell-name { font-weight: 600; white-space: nowrap; }
    \\.ff-cell-off { font-family: var(--mono); font-size: 10px; color: var(--muted); }
    \\.ff-table-wrap { overflow-x: auto; }
    \\.ff-table { width: 100%; border-collapse: collapse; font-size: 13px; }
    \\.ff-table th, .ff-table td { text-align: left; padding: 8px 14px; border-top: 1px solid var(--border); }
    \\.ff-table th { color: var(--muted); font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; font-weight: 600; }
    \\.ff-row-pad { background: rgba(251,191,36,0.06); color: var(--amber); }
    \\.ff-hex-grid { padding: 12px 14px; font-family: var(--mono); font-size: 12.5px; overflow-x: auto; }
    \\.ff-hex-row { display: flex; align-items: center; gap: 14px; padding: 2px 0; }
    \\.ff-hex-off { color: var(--muted); min-width: 54px; }
    \\.ff-hex-bytes { display: flex; gap: 4px; align-items: center; }
    \\.ff-hex-gap { width: 8px; }
    \\.ff-byte { background: transparent; border: 1px solid transparent; color: var(--text); font-family: var(--mono); font-size: 12.5px; padding: 1px 4px; border-radius: 4px; cursor: pointer; }
    \\.ff-byte:hover { background: var(--accent-soft); border-color: var(--accent); }
    \\.ff-byte.selected { background: var(--accent); color: #041018; font-weight: 700; }
    \\.ff-byte-empty { display: inline-block; width: 25px; }
    \\.ff-hex-ascii { color: var(--muted); letter-spacing: 1px; border-left: 1px solid var(--border); padding-left: 12px; }
    \\.ff-inspector-bar { padding: 9px 14px; background: var(--surface-2); border-top: 1px solid var(--border); font-family: var(--mono); font-size: 12px; color: var(--muted); }
    \\.ff-modal-backdrop { position: fixed; inset: 0; background: rgba(0,0,0,0.65); display: none; align-items: center; justify-content: center; z-index: 100; }
    \\.ff-modal-backdrop.open { display: flex; }
    \\.ff-modal { background: var(--surface); border: 1px solid var(--border); border-radius: 14px; padding: 22px; width: 420px; max-width: 92vw; }
    \\.ff-modal h3 { margin: 0 0 12px; }
    \\.ff-kbd { background: var(--surface-2); border: 1px solid var(--border); border-radius: 5px; padding: 2px 6px; font-family: var(--mono); font-size: 11px; }
    \\.ff-search-results { position: fixed; top: 58px; right: 20px; width: 340px; max-height: 360px; overflow-y: auto; background: var(--surface); border: 1px solid var(--border); border-radius: 10px; display: none; z-index: 90; box-shadow: 0 16px 40px rgba(0,0,0,0.4); }
    \\.ff-search-results.open { display: block; }
    \\.ff-search-item { display: block; padding: 10px 14px; border-bottom: 1px solid var(--border); color: var(--text); }
    \\.ff-search-item:hover { background: var(--surface-2); text-decoration: none; }
    \\@media (max-width: 980px) { .ff-layout { grid-template-columns: 1fr; } .ff-sidebar, .ff-toc { display: none; } .ff-main { padding: 24px 20px; } }
;

pub const js =
    \\(function(){
    \\  const html = document.documentElement;
    \\  const saved = localStorage.getItem('ff-theme');
    \\  if (saved) html.setAttribute('data-theme', saved);
    \\  const themes = ['midnight', 'paper', 'terminal'];
    \\  window.cycleTheme = function() {
    \\    const cur = html.getAttribute('data-theme') || 'midnight';
    \\    const next = themes[(themes.indexOf(cur) + 1) % themes.length];
    \\    html.setAttribute('data-theme', next);
    \\    localStorage.setItem('ff-theme', next);
    \\  };
    \\  const helpModal = document.getElementById('ff-help-modal');
    \\  window.toggleHelp = function() { helpModal.classList.toggle('open'); };
    \\  const searchInput = document.getElementById('ff-search-input');
    \\  const searchBox = document.getElementById('ff-search-results');
    \\  let indexData = null;
    \\  async function ensureIndex() {
    \\    if (indexData) return indexData;
    \\    try { const r = await fetch('search-index.json'); indexData = await r.json(); } catch(_) { indexData = []; }
    \\    return indexData;
    \\  }
    \\  searchInput?.addEventListener('input', async (e) => {
    \\    const q = e.target.value.trim().toLowerCase();
    \\    if (!q) { searchBox.classList.remove('open'); return; }
    \\    const data = await ensureIndex();
    \\    const hits = data.filter(p => (p.title + ' ' + p.body).toLowerCase().includes(q)).slice(0, 8);
    \\    searchBox.innerHTML = hits.length
    \\      ? hits.map(h => `<a class="ff-search-item" href="${h.url}"><strong>${h.title}</strong><div style="font-size:12px;color:var(--muted)">${h.section}</div></a>`).join('')
    \\      : '<div class="ff-search-item" style="color:var(--muted)">No matching pages</div>';
    \\    searchBox.classList.add('open');
    \\  });
    \\  document.addEventListener('keydown', (e) => {
    \\    if (e.target.tagName === 'INPUT') {
    \\      if (e.key === 'Escape') { e.target.blur(); searchBox.classList.remove('open'); }
    \\      return;
    \\    }
    \\    if (e.key === '?') { e.preventDefault(); toggleHelp(); }
    \\    if (e.key === 't' || e.key === 'T') { cycleTheme(); }
    \\    if (e.key === '/') { e.preventDefault(); searchInput?.focus(); }
    \\    if (e.key === 'Escape') { helpModal.classList.remove('open'); searchBox.classList.remove('open'); }
    \\  });
    \\  // Interactive hex inspector
    \\  document.querySelectorAll('.ff-hex').forEach(widget => {
    \\    const raw = (widget.getAttribute('data-bytes') || '').split(',').filter(Boolean).map(Number);
    \\    const bar = widget.querySelector('.ff-inspector-bar');
    \\    widget.querySelectorAll('.ff-byte').forEach(btn => {
    \\      btn.addEventListener('click', () => {
    \\        widget.querySelectorAll('.ff-byte.selected').forEach(b => b.classList.remove('selected'));
    \\        btn.classList.add('selected');
    \\        const off = Number(btn.getAttribute('data-off'));
    \\        const v = Number(btn.getAttribute('data-val'));
    \\        const bin = v.toString(2).padStart(8, '0');
    \\        let extra = '';
    \\        if (off + 1 < raw.length) {
    \\          const u16le = raw[off] | (raw[off+1] << 8);
    \\          const u16be = (raw[off] << 8) | raw[off+1];
    \\          extra += ` · u16le=${u16le} · u16be=${u16be}`;
    \\        }
    \\        if (off + 3 < raw.length) {
    \\          const u32be = ((raw[off]<<24)|(raw[off+1]<<16)|(raw[off+2]<<8)|raw[off+3]) >>> 0;
    \\          extra += ` · u32be=0x${u32be.toString(16).padStart(8,'0')}`;
    \\        }
    \\        bar.textContent = `offset 0x${off.toString(16).padStart(4,'0')} (${off}) · u8=${v} · 0x${v.toString(16).padStart(2,'0')} · 0b${bin}${extra}`;
    \\      });
    \\    });
    \\  });
    \\  // Live hot-reload via SSE (when served by framefolio serve)
    \\  if (location.protocol.startsWith('http')) {
    \\    try {
    \\      const es = new EventSource('/__framefolio/events');
    \\      es.addEventListener('reload', () => location.reload());
    \\      es.onopen = () => {
    \\        const pill = document.getElementById('ff-live-pill');
    \\        if (pill) pill.style.display = 'inline-flex';
    \\      };
    \\      es.onerror = () => es.close();
    \\    } catch(_) {}
    \\  }
    \\})();
;
