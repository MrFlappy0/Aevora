(() => {
  const ring = document.querySelector('[data-ring]');
  const readout = document.querySelector('[data-readout]');
  const label = document.querySelector('[data-label]');
  const toggle = document.querySelector('[data-toggle]');
  const lengths = document.querySelectorAll('[data-minutes]');
  const circumference = 240 * Math.PI;
  ring.style.strokeDasharray = circumference;
  let duration = 25 * 60000;
  let remaining = duration;
  let deadline = 0;
  let interval;
  let task = '';

  function draw() {
    const seconds = Math.ceil(remaining / 1000);
    const format = n => String(n).padStart(2, '0');
    readout.textContent = format(Math.floor(seconds / 60)) + ':' + format(seconds % 60);
    ring.style.strokeDashoffset = circumference * (1 - remaining / duration);
  }

  function stop() {
    clearInterval(interval);
    deadline = 0;
    lengths.forEach(button => button.disabled = false);
  }

  function tick() {
    if (!deadline) return;
    remaining = Math.max(0, Math.min(duration, deadline - Date.now()));
    draw();
    if (remaining === 0) {
      stop();
      label.textContent = 'Session complete';
      toggle.textContent = 'Start again';
    }
  }

  function prepare(minutes, title = '') {
    stop();
    task = title;
    duration = remaining = minutes * 60000;
    lengths.forEach(button => button.setAttribute('aria-pressed', String(Number(button.dataset.minutes) === minutes)));
    label.textContent = task || 'Ready to focus';
    toggle.textContent = 'Start focus';
    draw();
  }

  lengths.forEach(button => button.addEventListener('click', () => prepare(Number(button.dataset.minutes), task)));
  document.querySelectorAll('[data-task]').forEach(link => link.addEventListener('click', event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    if (remaining < duration && remaining > 0 && !confirm('Reset the timer and prepare this task?')) {
      event.preventDefault();
      return;
    }
    prepare(Number(link.dataset.length), link.dataset.task);
    toggle.focus({ preventScroll: true });
  }));
  toggle.addEventListener('click', () => {
    if (deadline) {
      tick();
      if (!remaining) return;
      stop();
      label.textContent = 'Paused';
      toggle.textContent = 'Resume';
      return;
    }
    if (!remaining) remaining = duration;
    deadline = Date.now() + remaining;
    lengths.forEach(button => button.disabled = true);
    toggle.textContent = 'Pause';
    label.textContent = task || 'Focusing';
    tick();
    interval = setInterval(tick, 250);
  });
  document.querySelector('[data-reset]').addEventListener('click', () => prepare(duration / 60000));
  document.addEventListener('visibilitychange', tick);
  draw();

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

})();
