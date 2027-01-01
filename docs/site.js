const menu = document.querySelector('.menu');
const links = document.getElementById('links');
menu.hidden = false;
function toggleMenu(open) {
  menu.setAttribute('aria-expanded', String(open));
  links.classList.toggle('expanded', open);
}
menu.addEventListener('click', () => toggleMenu(!links.classList.contains('expanded')));
document.addEventListener('click', event => {
  if (!menu.contains(event.target)) toggleMenu(false);
});
document.addEventListener('focusin', event => {
  if (!links.contains(event.target) && event.target !== menu) toggleMenu(false);
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape' && links.classList.contains('expanded')) {
    toggleMenu(false);
    menu.focus();
  }
});

const demo = document.getElementById('demo');
const video = demo.querySelector('video');
document.querySelector('.watch').addEventListener('click', event => {
  if (!demo.showModal || event.ctrlKey || event.metaKey || event.shiftKey) return;
  event.preventDefault();
  demo.showModal();
  video.play().catch(() => {}); // Browser playback controls are still available.
});
demo.addEventListener('click', event => {
  if (event.target === demo) demo.close();
});
demo.addEventListener('close', () => video.pause());

// Step through an example without touching the visitor's connection.
const outage = document.querySelector('.outage');
const simulate = outage.querySelector('button');
const signal = outage.querySelector('.signal span');
const caption = outage.querySelector('figcaption');
const stages = [
  { label: signal.textContent, caption: caption.textContent, action: simulate.textContent },
  { label: 'Wi-Fi lost', caption: 'The café loses Wi-Fi. Your view freezes while your office computer keeps working.', delay: 4000 },
  { label: 'Reconnecting…', caption: 'Wi-Fi returns 20 seconds later. AIHerd reconnects both sessions automatically.', delay: 3000 },
  { label: 'Reconnected', caption: 'You’re back in the same desktop and shell. The export and tests are complete.', action: 'Reset demo' },
];
let stage = 0;
let advance;
function showStage(index) {
  stage = index;
  const step = stages[stage];
  signal.textContent = step.label;
  caption.textContent = step.caption;
  simulate.textContent = step.action || 'Pause demo';
  outage.classList.toggle('offline', stage === 1);
  const finished = stage === stages.length - 1;
  outage.classList.toggle('restored', finished);
  outage.querySelector('.percent').textContent = finished ? '100%' : '42%';
  outage.querySelector('.test-count').textContent = finished ? '48 of 48 tests passed' : '18 of 48 tests passed';
  advance = step.delay ? setTimeout(() => showStage(stage + 1), step.delay) : null;
}
simulate.hidden = false;
simulate.addEventListener('click', () => {
  if (advance) {
    clearTimeout(advance);
    advance = null;
    simulate.textContent = 'Resume demo';
  } else if (stages[stage].delay) {
    showStage(stage);
  } else {
    showStage((stage + 1) % stages.length);
  }
});

// All instructions and screenshots remain visible without JavaScript.
function tabs(selector) {
  const list = document.querySelector(selector);
  const items = [...list.querySelectorAll('button')];
  const panels = items.map(item => document.getElementById(item.getAttribute('aria-controls')));
  list.setAttribute('role', 'tablist');
  list.setAttribute('aria-label', list.dataset.tabs);
  function select(index, focus = false) {
    items.forEach((item, i) => {
      item.setAttribute('aria-selected', String(i === index));
      item.tabIndex = i === index ? 0 : -1;
      panels[i].hidden = i !== index;
    });
    if (focus) items[index].focus();
  }
  items.forEach((item, i) => {
    item.setAttribute('role', 'tab');
    panels[i].setAttribute('role', 'tabpanel');
    panels[i].setAttribute('aria-labelledby', item.id);
    panels[i].tabIndex = 0;
    item.addEventListener('click', () => select(i));
    item.addEventListener('keydown', event => {
      const vertical = list.getAttribute('aria-orientation') === 'vertical';
      let target;
      if (event.key === 'Home') target = 0;
      if (event.key === 'End') target = items.length - 1;
      if (event.key === (vertical ? 'ArrowUp' : 'ArrowLeft')) target = (i + items.length - 1) % items.length;
      if (event.key === (vertical ? 'ArrowDown' : 'ArrowRight')) target = (i + 1) % items.length;
      if (target !== undefined) {
        event.preventDefault();
        select(target, true);
      }
    });
  });
  select(0);
  return id => {
    const index = panels.findIndex(panel => panel.id === id);
    if (index === -1) return false;
    select(index);
    return true;
  };
}

const showFeature = tabs('.choices');
document.querySelector('.choices').setAttribute('aria-orientation', 'vertical');
const showInstall = tabs('.install-tabs');
const device = navigator.userAgent;
const platform = /Windows|Win32|Win64/i.test(device) ? 'windows'
  : /Linux/i.test(device) && !/Android/i.test(device) ? 'linux' : 'mac';
if (/iPhone|iPad|Android/i.test(device) || (/Macintosh/.test(device) && navigator.maxTouchPoints > 1)) {
  document.querySelector('.actions .solid').href = '#mobile';
}

function selectPlatform() {
  const requested = new URLSearchParams(location.search).get('platform');
  if (!showInstall(requested + '-install')) showInstall(platform + '-install');
}
function followHash() {
  const id = location.hash.slice(1);
  // Old app and email links should land directly on the store buttons.
  if (id === 'beta') document.getElementById('mobile').scrollIntoView();
  if (id === 'client-only') {
    showInstall('cli-install');
    document.getElementById(id).open = true;
    document.getElementById(id).scrollIntoView();
  } else if (showFeature(id) || showInstall(id)) {
    // The panel might have been hidden when the browser followed the link.
    document.getElementById(id).scrollIntoView({block: 'center'});
  }
}
selectPlatform();
followHash();
window.addEventListener('hashchange', followHash);
window.addEventListener('popstate', () => {
  if (location.hash === '#install') selectPlatform();
});
for (const link of document.querySelectorAll('[data-install]')) {
  link.addEventListener('click', event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey || location.protocol === 'file:') return;
    event.preventDefault();
    if (link.href !== location.href) history.pushState(null, '', link.href);
    showInstall(link.dataset.install + '-install');
    document.getElementById('install').scrollIntoView();
    document.getElementById(link.dataset.install + '-tab').focus({preventScroll: true});
  });
}

const status = document.querySelector('[role=status]');
for (const button of document.querySelectorAll('button[data-target]')) {
  button.addEventListener('click', async () => {
    const code = document.getElementById(button.dataset.target);
    let copied = false;
    try {
      await navigator.clipboard.writeText(code.textContent);
      copied = true;
    } catch {
      const range = new Range();
      range.selectNodeContents(code);
      const selection = window.getSelection();
      selection.removeAllRanges();
      selection.addRange(range);
      try { copied = document.execCommand('copy'); } catch { /* Keep the command selected. */ }
    }
    button.textContent = copied ? 'Copied' : 'Selected';
    status.textContent = copied ? 'Command copied.' : 'Command selected. Use your device’s copy command.';
    setTimeout(() => {
      button.textContent = 'Copy';
      status.textContent = '';
    }, 1800);
  });
}
