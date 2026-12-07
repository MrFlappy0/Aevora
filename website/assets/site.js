(() => {
  const demo = document.querySelector('[data-timer-demo]');
  if (!demo) return;

  const time = demo.querySelector('[data-time]');
  const phase = demo.querySelector('[data-phase]');
  const toggle = demo.querySelector('[data-toggle]');
  const reset = demo.querySelector('[data-reset]');
  const progress = demo.querySelector('.ring-progress');
  const note = document.querySelector('#demo-note');
  const noteCount = document.querySelector('[data-note-count]');
  const initialSeconds = 25 * 60;
  const ringLength = 2 * Math.PI * 106;
  let seconds = initialSeconds;
  let interval;

  const render = () => {
    const minutes = Math.floor(seconds / 60).toString().padStart(2, '0');
    const remainder = (seconds % 60).toString().padStart(2, '0');
    time.textContent = `${minutes}:${remainder}`;
    progress.style.strokeDasharray = ringLength;
    progress.style.strokeDashoffset = ringLength * (1 - seconds / initialSeconds);
  };

  toggle.addEventListener('click', () => {
    if (interval) {
      window.clearInterval(interval);
      interval = undefined;
      toggle.innerHTML = 'Resume focus <span aria-hidden="true">→</span>';
      phase.textContent = 'PAUSED · TAKE YOUR TIME';
      return;
    }
    if (seconds === 0) seconds = initialSeconds;
    toggle.innerHTML = 'Pause preview <span aria-hidden="true">Ⅱ</span>';
    phase.textContent = 'A LITTLE SPACE TO FOCUS';
    interval = window.setInterval(() => {
      seconds = Math.max(0, seconds - 1);
      render();
      if (seconds === 0) {
        window.clearInterval(interval);
        interval = undefined;
        toggle.textContent = 'Begin again';
        phase.textContent = 'PREVIEW COMPLETE';
      }
    }, 1000);
  });

  reset.addEventListener('click', () => {
    window.clearInterval(interval);
    interval = undefined;
    seconds = initialSeconds;
    toggle.innerHTML = 'Start focus <span aria-hidden="true">→</span>';
    phase.textContent = 'READY WHEN YOU ARE';
    render();
    toggle.focus();
  });

  if (note && noteCount) {
    const updateCount = () => { noteCount.textContent = `${note.value.length} / ${note.maxLength}`; };
    note.addEventListener('input', updateCount);
    updateCount();
  }

  render();

  const history = document.querySelector('[data-history-preview]');
  if (history) {
    const total = history.querySelector('[data-history-total]');
    const label = history.querySelector('[data-history-label]');
    const chart = history.querySelector('.history-bars');
    const bars = [...chart.children];
    const samples = {
      day: { total: '1h 45m', label: 'Today · illustrative', axis: ['8a', '9a', '10a', '11a', '12p', '1p', '2p'], values: [12, 42, 70, 50, 20, 82, 34] },
      week: { total: '8h 35m', label: 'This week · illustrative', axis: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], values: [38, 66, 48, 82, 60, 24, 16] },
      year: { total: '142h', label: 'This year · illustrative', axis: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'], values: [36, 48, 57, 43, 72, 60, 84] }
    };
    history.querySelectorAll('[data-period]').forEach(button => {
      button.addEventListener('click', () => {
        const sample = samples[button.dataset.period];
        if (!sample) return;
        history.querySelectorAll('[data-period]').forEach(option => option.setAttribute('aria-pressed', String(option === button)));
        total.textContent = sample.total;
        label.textContent = sample.label;
        chart.setAttribute('aria-label', `${sample.label}: illustrative focus time`);
        bars.forEach((bar, index) => {
          bar.style.setProperty('--bar', `${sample.values[index]}%`);
          bar.querySelector('i').textContent = sample.axis[index];
        });
      });
    });
  }
})();
