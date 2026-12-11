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
    if (!time || !phase || !toggle || !reset || !progress) return;

    const initialSeconds = 25 * 60;
    const ringLength = 2 * Math.PI * 106;
    let seconds = initialSeconds;
    let interval;
    let deadline;

    const render = () => {
      const minutes = Math.floor(seconds / 60).toString().padStart(2, '0');
      const remainder = (seconds % 60).toString().padStart(2, '0');
      time.textContent = `${minutes}:${remainder}`;
      time.setAttribute('aria-label', `${minutes} minutes ${remainder} seconds remaining`);
      progress.style.strokeDasharray = ringLength;
      progress.style.strokeDashoffset = ringLength * (1 - seconds / initialSeconds);
    };

    toggle.addEventListener('click', () => {
      if (interval) {
        seconds = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        window.clearInterval(interval);
        interval = undefined;
        deadline = undefined;
        render();
        toggle.innerHTML = 'Resume focus <span aria-hidden="true">→</span>';
        phase.textContent = 'PAUSED · TAKE YOUR TIME';
        return;
      }
      if (seconds === 0) seconds = initialSeconds;
      deadline = Date.now() + seconds * 1000;
      toggle.innerHTML = 'Pause preview <span aria-hidden="true">Ⅱ</span>';
      phase.textContent = 'A LITTLE SPACE TO FOCUS';
      interval = window.setInterval(() => {
        seconds = Math.max(0, Math.ceil((deadline - Date.now()) / 1000));
        render();
        if (seconds === 0) {
          window.clearInterval(interval);
          interval = undefined;
          deadline = undefined;
          toggle.textContent = 'Begin again';
          phase.textContent = 'PREVIEW COMPLETE';
        }
      }, 1000);
    });

    reset.addEventListener('click', () => {
      window.clearInterval(interval);
      interval = undefined;
      deadline = undefined;
      seconds = initialSeconds;
      toggle.innerHTML = 'Start focus <span aria-hidden="true">→</span>';
      phase.textContent = 'READY WHEN YOU ARE';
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

  initialize('sync', () => {
    const syncButton = document.querySelector('[data-sync]');
    const syncStatus = document.querySelector('[data-sync-status]');
    const card = syncButton?.closest('.demo-sync');
    const devices = [...document.querySelectorAll('[data-sync-device]')];
    if (!syncButton || !syncStatus || !card || devices.length === 0 || devices.some(device => !device.querySelector('small'))) return;

    let syncTimeout;
    let receiptTimeouts = [];
    syncButton.addEventListener('click', () => {
      window.clearTimeout(syncTimeout);
      receiptTimeouts.forEach(timeout => window.clearTimeout(timeout));
      receiptTimeouts = [];
      devices.forEach(device => {
        device.classList.remove('is-receiving', 'is-received');
        device.querySelector('small').textContent = 'Waiting';
      });
      card.classList.remove('sync-is-active');
      window.requestAnimationFrame(() => card.classList.add('sync-is-active'));
      syncStatus.textContent = 'Simulating an update in this page preview.';
      syncButton.disabled = true;
      devices.forEach((device, index) => {
        const receiving = window.setTimeout(() => {
          device.classList.add('is-receiving');
          device.querySelector('small').textContent = 'Receiving';
        }, index * 260);
        receiptTimeouts.push(receiving);
        const received = window.setTimeout(() => {
          device.classList.remove('is-receiving');
          device.classList.add('is-received');
          device.querySelector('small').textContent = 'Updated';
          if (index === devices.length - 1) {
            syncStatus.textContent = 'Preview complete: Mac, iPad and iPhone show the illustrative update. No CloudKit data was sent.';
          }
        }, index * 260 + 180);
        receiptTimeouts.push(received);
      });
      syncTimeout = window.setTimeout(() => {
        card.classList.remove('sync-is-active');
        syncButton.disabled = false;
      }, Math.max(1100, devices.length * 260 + 500));
    });
  });

  initialize('history', () => {
    const history = document.querySelector('[data-history-preview]');
    if (!history) return;
    const total = history.querySelector('[data-history-total]');
    const label = history.querySelector('[data-history-label]');
    const chart = history.querySelector('.history-bars');
    if (!total || !label || !chart) return;
    const bars = [...chart.children];
    if (bars.length !== 12 || bars.some(bar => !bar.querySelector('i'))) return;

    const samples = {
      day: { total: '1h 45m', label: 'Day view · illustrative', axis: ['8a', '9a', '10a', '11a', '12p', '1p', '2p'], values: [12, 42, 70, 50, 20, 82, 34] },
      week: { total: '8h 35m', label: 'This week · illustrative', axis: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], values: [38, 66, 48, 82, 60, 24, 16] },
      year: { total: '142h', label: 'This year · illustrative', axis: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'], values: [36, 48, 57, 43, 72, 60, 84, 55, 67, 45, 76, 63] }
    };
    const controls = [...history.querySelectorAll('[data-period]')];
    controls.forEach(button => {
      button.addEventListener('click', () => {
        const sample = samples[button.dataset.period];
        if (!sample) return;
        controls.forEach(option => option.setAttribute('aria-pressed', String(option === button)));
        total.textContent = sample.total;
        label.textContent = sample.label;
        chart.style.setProperty('--bar-count', sample.axis.length);
        chart.dataset.period = button.dataset.period;
        const accessibleValues = sample.axis.map((period, index) => period + ': level ' + sample.values[index] + ' of 100').join('; ');
        chart.setAttribute('aria-label', sample.label + '. Relative illustrative focus-time levels on a 0 to 100 scale: ' + accessibleValues + '. Total sample: ' + sample.total + '.');
        bars.forEach((bar, index) => {
          bar.hidden = index >= sample.axis.length;
          if (bar.hidden) return;
          bar.style.setProperty('--bar', `${sample.values[index]}%`);
          bar.querySelector('i').textContent = sample.axis[index];
        });
      });
    });
  });

  initialize('motion', () => {
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const header = document.querySelector('.site-header');
    if (header) {
      let scheduled = false;
      const updateHeader = () => {
        header.classList.toggle('is-scrolled', window.scrollY > 24);
        const art = document.querySelector('.hero-art');
        if (art && !reducedMotion) art.style.setProperty('--hero-shift', `${Math.min(window.scrollY * 0.045, 32)}px`);
        scheduled = false;
      };
      window.addEventListener('scroll', () => {
        if (scheduled) return;
        scheduled = true;
        window.requestAnimationFrame(updateHeader);
      }, { passive: true });
      updateHeader();
    }

    if (reducedMotion || !('IntersectionObserver' in window)) return;
    const revealItems = [...document.querySelectorAll('[data-reveal]')];
    if (revealItems.length) {
      const revealObserver = new IntersectionObserver(entries => {
        entries.forEach(entry => {
          if (!entry.isIntersecting) return;
          entry.target.classList.add('is-visible');
          revealObserver.unobserve(entry.target);
        });
      }, { threshold: 0.12, rootMargin: '0px 0px -7% 0px' });
      document.documentElement.classList.add('motion-ready');
      revealItems.forEach(item => revealObserver.observe(item));
    }

    const steps = [...document.querySelectorAll('[data-journey-step]')];
    const slides = [...document.querySelectorAll('[data-journey-slide]')];
    if (!steps.length || !slides.length) return;
    const journeyObserver = new IntersectionObserver(entries => {
      const visible = entries.filter(entry => entry.isIntersecting).sort((a, b) => b.intersectionRatio - a.intersectionRatio)[0];
      if (!visible) return;
      const activeKey = visible.target.dataset.journeyStep;
      steps.forEach(step => step.classList.toggle('is-current', step === visible.target));
      slides.forEach(slide => {
        const isCurrent = slide.dataset.journeySlide === activeKey;
        slide.classList.toggle('is-current', isCurrent);
        slide.setAttribute('aria-hidden', String(!isCurrent));
      });
    }, { threshold: [0.2, 0.48, 0.72], rootMargin: '-34% 0px -34% 0px' });
    steps.forEach(step => journeyObserver.observe(step));
  });
})();
