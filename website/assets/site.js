(() => {
  const initialize = (name, setup) => {
    try {
      setup();
    } catch (error) {
      console.warn(`Aevora ${name} preview could not initialize.`, error);
    }
  };

  initialize('timer', () => {
    const demo = document.querySelector('[data-timer-demo]');
    if (!demo) return;
    const time = demo.querySelector('[data-time]');
    const phase = demo.querySelector('[data-phase]');
    const toggle = demo.querySelector('[data-toggle]');
    const reset = demo.querySelector('[data-reset]');
    const progress = demo.querySelector('.ring-progress');
    const durationLabel = demo.querySelector('[data-duration-label]');
    if (!time || !phase || !toggle || !reset || !progress) return;

    let initialSeconds = 25 * 60;
    let selectedTask = 'Writing';
    const ringLength = 2 * Math.PI * 106;
    let seconds = initialSeconds;
    let interval;
    let deadline;
    const durationButtons = [...demo.querySelectorAll('[data-minutes]')];
    const taskButtons = [...demo.querySelectorAll('[data-task]')];

    const setSetupDisabled = disabled => {
      [...durationButtons, ...taskButtons].forEach(button => { button.disabled = disabled; });
    };

    const render = () => {
      const minutes = Math.floor(seconds / 60).toString().padStart(2, '0');
      const remainder = (seconds % 60).toString().padStart(2, '0');
      time.textContent = `${minutes}:${remainder}`;
      time.setAttribute('aria-label', `${minutes} minutes ${remainder} seconds remaining`);
      progress.style.strokeDasharray = `${ringLength}`;
      progress.style.strokeDashoffset = ringLength * (1 - seconds / initialSeconds);
    };

    durationButtons.forEach(button => button.addEventListener('click', () => {
      const minutes = Number(button.dataset.minutes);
      if (!Number.isFinite(minutes) || minutes < 1 || interval) return;
      initialSeconds = minutes * 60;
      seconds = initialSeconds;
      durationButtons.forEach(option => option.setAttribute('aria-pressed', String(option === button)));
      if (durationLabel) durationLabel.textContent = `${minutes} minutes`;
      toggle.textContent = 'Start focus';
      phase.textContent = `Ready for ${selectedTask.toLowerCase()}`;
      render();
    }));

    taskButtons.forEach(button => button.addEventListener('click', () => {
      if (!button.dataset.task || interval) return;
      selectedTask = button.dataset.task;
      taskButtons.forEach(option => option.setAttribute('aria-pressed', String(option === button)));
      phase.textContent = `Ready for ${selectedTask.toLowerCase()}`;
    }));

    toggle.addEventListener('click', () => {
      if (interval) {
        seconds = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        window.clearInterval(interval);
        interval = undefined;
        deadline = undefined;
        render();
        toggle.textContent = 'Resume focus';
        phase.textContent = 'Paused';
        setSetupDisabled(false);
        return;
      }
      if (seconds === 0) seconds = initialSeconds;
      deadline = Date.now() + seconds * 1000;
      toggle.textContent = 'Pause preview';
      phase.textContent = `Focusing · ${selectedTask}`;
      setSetupDisabled(true);
      interval = window.setInterval(() => {
        seconds = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        render();
        if (seconds === 0) {
          window.clearInterval(interval);
          interval = undefined;
          deadline = undefined;
          toggle.textContent = 'Begin again';
          phase.textContent = 'Preview complete';
          setSetupDisabled(false);
        }
      }, 1000);
    });

    reset.addEventListener('click', () => {
      window.clearInterval(interval);
      interval = undefined;
      deadline = undefined;
      seconds = initialSeconds;
      toggle.textContent = 'Start focus';
      phase.textContent = `Ready for ${selectedTask.toLowerCase()}`;
      setSetupDisabled(false);
      render();
      toggle.focus();
    });
    render();
  });

  initialize('note', () => {
    const note = document.querySelector('#demo-note');
    const noteCount = document.querySelector('[data-note-count]');
    if (!note || !noteCount) return;
    const updateCount = () => { noteCount.textContent = `${note.value.length} / ${note.maxLength}`; };
    note.addEventListener('input', updateCount);
    updateCount();
  });

  initialize('support search', () => {
    const input = document.querySelector('#faq-search-input');
    const status = document.querySelector('[data-faq-status]');
    const faq = document.querySelector('.faq');
    if (!input || !status || !faq) return;
    const entries = [...faq.querySelectorAll('details')];
    const update = () => {
      const query = input.value.trim().toLocaleLowerCase();
      let visible = 0;
      entries.forEach(entry => {
        const matches = !query || entry.textContent.toLocaleLowerCase().includes(query);
        entry.hidden = !matches;
        if (matches) visible += 1;
      });
      status.textContent = query ? `${visible} ${visible === 1 ? 'answer' : 'answers'} found` : `${visible} answers`;
      status.dataset.empty = String(visible === 0);
    };
    input.addEventListener('input', update);
    update();
  });

  initialize('sync', () => {
    const syncButton = document.querySelector('[data-sync]');
    const syncStatus = document.querySelector('[data-sync-status]');
    const devices = [...document.querySelectorAll('[data-sync-device]')];
    if (!syncButton || !syncStatus || devices.length === 0 || devices.some(device => !device.querySelector('small'))) return;

    let timeouts = [];
    syncButton.addEventListener('click', () => {
      timeouts.forEach(window.clearTimeout);
      timeouts = [];
      devices.forEach(device => {
        device.classList.remove('is-receiving', 'is-received');
        device.querySelector('small').textContent = 'Waiting';
      });
      syncStatus.textContent = 'Showing an illustrative update in this page only.';
      syncButton.disabled = true;
      devices.forEach((device, index) => {
        timeouts.push(window.setTimeout(() => {
          device.classList.add('is-receiving');
          device.querySelector('small').textContent = 'Receiving';
        }, index * 260));
        timeouts.push(window.setTimeout(() => {
          device.classList.remove('is-receiving');
          device.classList.add('is-received');
          device.querySelector('small').textContent = 'Updated';
          if (index === devices.length - 1) syncStatus.textContent = 'Preview complete. No CloudKit data was sent.';
        }, index * 260 + 180));
      });
      timeouts.push(window.setTimeout(() => { syncButton.disabled = false; }, devices.length * 260 + 500));
    });
  });

  initialize('history', () => {
    const history = document.querySelector('[data-history-preview]');
    if (!history) return;
    const total = history.querySelector('[data-history-total]');
    const label = history.querySelector('[data-history-label]');
    const heading = document.querySelector('#history-title');
    const chart = history.querySelector('.history-bars');
    if (!total || !label || !chart || !heading) return;
    const bars = [...chart.children];
    if (bars.length !== 12 || bars.some(bar => !bar.querySelector('i'))) return;

    const samples = {
      day: { heading: 'See a day take shape.', total: '1h 45m', label: 'Day view · illustrative', axis: ['8a', '9a', '10a', '11a', '12p', '1p', '2p'], values: [12, 42, 70, 50, 20, 82, 34] },
      week: { heading: 'See the week take shape.', total: '8h 35m', label: 'This week · illustrative', axis: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], values: [38, 66, 48, 82, 60, 24, 16] },
      year: { heading: 'See the year take shape.', total: '142h', label: 'This year · illustrative', axis: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'], values: [36, 48, 57, 43, 72, 60, 84, 55, 67, 45, 76, 63] }
    };
    const controls = [...history.querySelectorAll('[data-period]')];
    controls.forEach(button => button.addEventListener('click', () => {
      const sample = samples[button.dataset.period];
      if (!sample) return;
      controls.forEach(option => option.setAttribute('aria-pressed', String(option === button)));
      heading.textContent = sample.heading;
      total.textContent = sample.total;
      label.textContent = sample.label;
      chart.style.setProperty('--bar-count', sample.axis.length);
      chart.dataset.period = button.dataset.period;
      const levels = sample.axis.map((period, index) => `${period}: level ${sample.values[index]} of 100`).join('; ');
      chart.setAttribute('aria-label', `${sample.label}. Relative illustrative focus-time levels on a 0 to 100 scale: ${levels}. Total sample: ${sample.total}.`);
      const peak = Math.max(...sample.values);
      bars.forEach((bar, index) => {
        bar.hidden = index >= sample.axis.length;
        if (bar.hidden) return;
        bar.classList.toggle('is-peak', sample.values[index] === peak);
        bar.style.setProperty('--bar', `${sample.values[index]}%`);
        bar.querySelector('i').textContent = sample.axis[index];
      });
    }));
  });
})();
