(() => {
  const read = (key) => { try { return localStorage.getItem(key); } catch { return null; } };
  const root = document.documentElement;
  const theme = read('inso_theme');
  const locale = read('inso_locale');
  const ar = locale === 'ar' || (locale !== 'en' && /^ar/i.test(navigator.language));
  root.lang = ar ? 'ar' : 'en'; root.dir = ar ? 'rtl' : 'ltr';
  root.dataset.theme = ['light','dark'].includes(theme) ? theme : (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
  const messages = ar ? ['نُهيّئ محرك المحاكاة والمعادلات...','نُعدّ مختبرك النووي التفاعلي...','دقة التحليل تبدأ بعد لحظات...','خطوتك الأولى نحو القمة...'] : ['Calibrating the simulation engine...','Preparing formulas & virtual labs...','Precision training starts in a moment...','Almost ready for liftoff...'];
  const id = (name) => document.getElementById(name);
  let stage = 0, stopped = false, finished = false, index = 0, timer, slow, cutoff, fade;
  function clear() { clearInterval(timer); clearTimeout(slow); clearTimeout(cutoff); clearTimeout(fade); }
  function paint() { const bar = id('splash-progress'); if (bar) bar.style.width = `${stage * 100}%`; }
  function fail() {
    if (finished || stopped) return;
    stopped = true; clear();
    const status = id('splash-status');
    if (!status) { addEventListener('DOMContentLoaded', () => { stopped = false; fail(); }, {once:true}); return; }
    status.classList.remove('splash-dim');
    status.textContent = ar ? 'تعذّر تحميل المنصّة.' : 'The workspace could not load.';
    id('splash-hint').hidden = true;
    const button = id('splash-reload'); button.hidden = false;
    button.textContent = ar ? 'إعادة المحاولة' : 'Reload'; button.onclick = () => location.reload();
  }
  window.insoSplash = { setStage: (value) => { if (!finished && !stopped) { stage = Math.max(stage, value); paint(); } }, fail };
  addEventListener('DOMContentLoaded', () => {
    paint(); if (finished || stopped) return;
    const status = id('splash-status'); status.textContent = messages[0];
    timer = setInterval(() => {
      status.classList.add('splash-dim');
      fade = setTimeout(() => { status.textContent = messages[++index % messages.length]; status.classList.remove('splash-dim'); }, 220);
    }, 2600);
    slow = setTimeout(() => {
      const hint = id('splash-hint'); hint.textContent = ar ? 'يستغرق التحميل وقتاً أطول من المعتاد بسبب الشبكة...' : 'Taking slightly longer on your connection...'; hint.hidden = false;
    }, 10000);
    cutoff = setTimeout(fail, 30000);
  }, {once:true});
  addEventListener('error', (event) => { if (event.target?.src?.includes('flutter_bootstrap.js')) fail(); }, true);
  addEventListener('flutter-first-frame', () => {
    finished = true; clear(); stage = 1; paint();
    const splash = id('inso-splash'); if (!splash) return;
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { splash.remove(); return; }
    const remove = () => splash.remove();
    setTimeout(() => { splash.addEventListener('transitionend', remove, {once:true}); splash.classList.add('splash--exit'); setTimeout(remove, 500); }, 180);
  }, {once:true});
})();
