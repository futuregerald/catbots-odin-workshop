(function () {
  try {
    var raw = localStorage.getItem('odin_lab_state_v1');
    if (!raw) return;
    var saved = JSON.parse(raw);
    if (saved && typeof saved.splitPct === 'number' && isFinite(saved.splitPct)) {
      var clamped = Math.max(38, Math.min(60, saved.splitPct));
      document.documentElement.style.setProperty('--split', String(clamped));
    }
  } catch (e) {}
})();
