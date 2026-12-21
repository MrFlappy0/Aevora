(() => {
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Reveal on scroll
  const reveals = document.querySelectorAll('.reveal');
  if (!reduce && 'IntersectionObserver' in window) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } });
    }, { threshold: 0.12 });
    reveals.forEach((el) => io.observe(el));
  } else {
    reveals.forEach((el) => el.classList.add('in'));
  }

  // Focus timer demo (illustrative, not connected to the app)
  const ring = document.querySelector('[data-ring]');
  const readout = document.querySelector('[data-readout]');
  const label = document.querySelector('[data-label]');
  const toggle = document.querySelector('[data-toggle]');
  const reset = document.querySelector('[data-reset]');
  if (ring && readout && toggle && reset) {
    const C = 2 * Math.PI * 120;
    ring.style.strokeDasharray = C;
    let total = 25 * 60, left = total, timer = null;
    const fmt = (s) => `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
    const draw = () => {
      readout.textContent = fmt(left);
      ring.style.strokeDashoffset = C * (1 - left / total);
    };
    const stop = () => { clearInterval(timer); timer = null; toggle.textContent = 'Start focus'; };
    document.querySelectorAll('[data-minutes]').forEach((b) => b.addEventListener('click', () => {
      document.querySelectorAll('[data-minutes]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
      stop(); total = left = Number(b.dataset.minutes) * 60; draw();
    }));
    document.querySelectorAll('[data-task]').forEach((b) => b.addEventListener('click', () => {
      document.querySelectorAll('[data-task]').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
      label.textContent = `Focus on ${b.dataset.task}`;
    }));
    toggle.addEventListener('click', () => {
      if (timer) { stop(); return; }
      if (left === 0) left = total;
      toggle.textContent = 'Pause';
      timer = setInterval(() => {
        left = Math.max(0, left - 1); draw();
        if (left === 0) { stop(); label.textContent = 'Session complete'; }
      }, 1000);
    });
    reset.addEventListener('click', () => { stop(); left = total; label.textContent = 'Ready when you are'; draw(); });
    draw();
  }

  // History demo (illustrative data)
  const hist = document.querySelector('[data-history]');
  if (hist) {
    const data = {
      week: { total: '8h 35m', bars: [['Mon', 38], ['Tue', 66], ['Wed', 48], ['Thu', 82], ['Fri', 60], ['Sat', 24], ['Sun', 16]] },
      month: { total: '34h 10m', bars: [['W1', 52], ['W2', 74], ['W3', 61], ['W4', 88]] },
      year: { total: '312h', bars: [['Jan', 44], ['Feb', 52], ['Mar', 70], ['Apr', 58], ['May', 66], ['Jun', 80], ['Jul', 40], ['Aug', 36], ['Sep', 72], ['Oct', 84], ['Nov', 62], ['Dec', 48]] },
    };
    const bars = hist.querySelector('[data-bars]');
    const total = hist.querySelector('[data-total]');
    const draw = (period) => {
      const d = data[period];
      total.textContent = d.total;
      bars.innerHTML = '';
      d.bars.forEach(([name, v]) => {
        const col = document.createElement('div');
        const bar = document.createElement('span');
        bar.style.setProperty('--h', v + '%');
        bar.setAttribute('aria-hidden', 'true');
        const small = document.createElement('small');
        small.textContent = name;
        col.append(bar, small);
        bars.append(col);
      });
      hist.querySelectorAll('[data-period]').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.period === period)));
    };
    hist.querySelectorAll('[data-period]').forEach((b) => b.addEventListener('click', () => draw(b.dataset.period)));
    draw('week');
  }

  // Platform tabs
  const tabs = document.querySelectorAll('[role="tab"]');
  tabs.forEach((tab) => {
    tab.addEventListener('click', () => select(tab));
    tab.addEventListener('keydown', (e) => {
      const i = [...tabs].indexOf(tab);
      if (e.key === 'ArrowRight') { e.preventDefault(); select(tabs[(i + 1) % tabs.length], true); }
      if (e.key === 'ArrowLeft') { e.preventDefault(); select(tabs[(i - 1 + tabs.length) % tabs.length], true); }
    });
  });
  function select(tab, focus) {
    tabs.forEach((t) => {
      const on = t === tab;
      t.setAttribute('aria-selected', String(on));
      t.tabIndex = on ? 0 : -1;
      document.getElementById(t.getAttribute('aria-controls')).hidden = !on;
    });
    if (focus) tab.focus();
  }

  // Active section in nav
  const links = [...document.querySelectorAll('.site-nav a[href^="#"]')];
  const sections = links.map((a) => document.querySelector(a.getAttribute('href'))).filter(Boolean);
  if (sections.length && 'IntersectionObserver' in window) {
    const nav = new IntersectionObserver((entries) => {
      entries.forEach((e) => {
        if (e.isIntersecting) links.forEach((a) => a.setAttribute('aria-current', String(a.getAttribute('href') === '#' + e.target.id)));
      });
    }, { rootMargin: '-45% 0px -50% 0px' });
    sections.forEach((s) => nav.observe(s));
  }
})();
