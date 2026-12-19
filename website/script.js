const menuButton = document.querySelector('.menu-toggle');
const nav = document.querySelector('.main-nav');

function setMenu(open) {
  if (!menuButton || !nav) return;
  nav.classList.toggle('open', open);
  menuButton.setAttribute('aria-expanded', String(open));
  menuButton.setAttribute('aria-label', open ? 'Close navigation' : 'Open navigation');
}

menuButton?.addEventListener('click', () => {
  setMenu(menuButton.getAttribute('aria-expanded') !== 'true');
});

nav?.querySelectorAll('a').forEach((link) => {
  link.addEventListener('click', () => setMenu(false));
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape') {
    setMenu(false);
    menuButton?.focus();
  }
});

const year = document.querySelector('#year');
if (year) year.textContent = String(new Date().getFullYear());

const demos = {
  inventory: {
    symbol: '⬡',
    caption: 'ILLUSTRATIVE WORKFLOW / 01',
    title: 'A clearer view of work.',
    description: 'A team member records an item or task. A tool can help organize the information and suggest a next step—then a person reviews it before records change.',
    steps: ['Capture information', 'Review the suggestion', 'Confirm before action']
  },
  learning: {
    symbol: '✳',
    caption: 'ILLUSTRATIVE WORKFLOW / 02',
    title: 'Make a hard idea easier to explore.',
    description: 'A learner starts with a question. A guided tool can break a topic into understandable pieces and help them explore the next question at their own pace.',
    steps: ['Start with a question', 'Explore an explanation', 'Check understanding and go deeper']
  },
  access: {
    symbol: '◎',
    caption: 'ILLUSTRATIVE WORKFLOW / 03',
    title: 'Make information easier to access.',
    description: 'A person chooses the format that works for them. Supportive tools can transform information while keeping the person in control of the result.',
    steps: ['Choose an input or format', 'Transform information into a useful form', 'Review and adjust the result']
  }
};

const tabs = [...document.querySelectorAll('.demo-tab')];
const panel = document.querySelector('#demo-panel');

function selectDemo(tab, moveFocus = false) {
  const demo = demos[tab?.dataset.demo];
  if (!demo) return;

  tabs.forEach((item) => {
    const selected = item === tab;
    item.classList.toggle('active', selected);
    item.setAttribute('aria-selected', String(selected));
    item.tabIndex = selected ? 0 : -1;
  });

  panel?.setAttribute('aria-labelledby', tab.id);
  const setText = (selector, value) => {
    const element = document.querySelector(selector);
    if (element) element.textContent = value;
  };
  setText('#demo-symbol', demo.symbol);
  setText('#demo-caption', demo.caption);
  setText('#demo-title', demo.title);
  setText('#demo-description', demo.description);

  const steps = document.querySelector('#demo-steps');
  if (steps) {
    steps.replaceChildren(...demo.steps.map((label, index) => {
      const item = document.createElement('li');
      const number = document.createElement('span');
      number.textContent = String(index + 1).padStart(2, '0');
      item.append(number, document.createTextNode(label));
      return item;
    }));
  }
  if (moveFocus) tab.focus();
}

tabs.forEach((tab, index) => {
  tab.addEventListener('click', () => selectDemo(tab));
  tab.addEventListener('keydown', (event) => {
    if (!['ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(event.key)) return;
    event.preventDefault();
    let next = index;
    if (event.key === 'ArrowRight') next = (index + 1) % tabs.length;
    if (event.key === 'ArrowLeft') next = (index - 1 + tabs.length) % tabs.length;
    if (event.key === 'Home') next = 0;
    if (event.key === 'End') next = tabs.length - 1;
    selectDemo(tabs[next], true);
  });
});


// Canonical Ember artwork is attached to GitHub Issue #182 and reused unchanged across the guide, launcher, and chat header.
const emberGuide = document.querySelector('.ember-guide');
const emberDismiss = document.querySelector('.ember-dismiss');
emberDismiss?.addEventListener('click', () => {
  emberGuide?.classList.add('is-hidden');
});


// Ember live website assistant. The API URL is supplied separately after deployment.
const emberCss = document.createElement('link');
emberCss.rel = 'stylesheet';
emberCss.href = 'ember-chat.css';
document.head.appendChild(emberCss);

const emberConfig = document.createElement('script');
emberConfig.src = 'ember-chat-config.js';
emberConfig.onload = initializeEmberChat;
emberConfig.onerror = initializeEmberChat;
document.head.appendChild(emberConfig);

function initializeEmberChat() {
  if (document.querySelector('.ember-chat-launcher')) return;
  const apiBase = String(window.EMBER_API_URL || '').replace(/\/$/, '');
  const history = [];

  const launcher = document.createElement('button');
  launcher.className = 'ember-chat-launcher';
  launcher.type = 'button';
  launcher.setAttribute('aria-expanded', 'false');
  launcher.setAttribute('aria-controls', 'ember-chat-panel');
  const disconnected = !apiBase;
  launcher.innerHTML = '<span class="ember-launcher-orb"><img src="https://github.com/user-attachments/assets/aa24f8ff-8d66-47e5-8c80-b6a6427277f1" alt=""></span><span>Talk with Ember</span>' +
    (disconnected ? '<span class="ember-launcher-note">AI · not connected</span>' : '') +
    '<span class="ember-launcher-pulse" aria-hidden="true"></span>';
  launcher.setAttribute('aria-label', disconnected
    ? 'Talk with Ember, an AI guide. The chat service is not connected, so a message is not sent.'
    : 'Talk with Ember, an AI guide');

  const panel = document.createElement('section');
  panel.className = 'ember-chat-panel';
  panel.id = 'ember-chat-panel';
  panel.setAttribute('aria-label', 'Chat with Ember');
  panel.hidden = true;
  panel.innerHTML = `
    <header class="ember-chat-header">
      <div class="ember-chat-avatar"><img src="https://github.com/user-attachments/assets/aa24f8ff-8d66-47e5-8c80-b6a6427277f1" alt="Ember, the approved full-body AI character guide for The Collective"></div>
      <div class="ember-chat-heading"><strong>Ember</strong><span><i></i> THE COLLECTIVE AI GUIDE</span></div><button class="ember-voice-toggle" type="button" aria-pressed="false">Voice off</button>
      <button class="ember-chat-close" type="button" aria-label="Close chat">×</button>
    </header>
    <div class="ember-chat-messages" role="log" aria-live="polite" aria-relevant="additions">
      <div class="ember-message ember-message-assistant"></div>
    </div>
    <div class="ember-chat-status" aria-live="polite"></div>
    <form class="ember-chat-form">
      <label class="ember-chat-sr" for="ember-chat-input">Your message</label>
      <textarea id="ember-chat-input" rows="1" maxlength="2000" placeholder="Ask Ember something..." required></textarea><button class="ember-mic" type="button" aria-label="Speak a message" aria-pressed="false">🎙</button><button type="submit" aria-label="Send message">↑</button>
    </form>
    <p class="ember-chat-disclaimer">AI can make mistakes. Optional voice input may be processed by your browser's speech service. Do not share passwords or sensitive personal information.</p>
  `;

  const intro = panel.querySelector('.ember-message-assistant');
  if (intro) {
    intro.textContent = apiBase
      ? "Hi, I'm Ember, an AI guide for The Collective — not a person. I can introduce the public mission and the ideas being built. I can be wrong. Please don't share passwords or private records. What would you like to know?"
      : "Hi, I'm Ember, an AI guide for The Collective — not a person. The live chat service is not connected on this page yet, so a message you type is not sent anywhere. What would you like to know?";
  }
  document.body.append(launcher, panel);
  const close = panel.querySelector('.ember-chat-close');
  const form = panel.querySelector('form');
  const input = panel.querySelector('textarea');
  const messages = panel.querySelector('.ember-chat-messages');
  const status = panel.querySelector('.ember-chat-status');
  const sendButton = form.querySelector('button[type="submit"]');
  const voiceToggle = panel.querySelector('.ember-voice-toggle');
  if (!speechAvailable) { voiceToggle?.setAttribute('disabled', 'disabled'); voiceToggle?.setAttribute('title', 'Speech output is not supported in this browser.'); }
  const micButton = panel.querySelector('.ember-mic');
  const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
  if (!SpeechRecognition) { micButton?.setAttribute('disabled', 'disabled'); micButton?.setAttribute('title', 'Voice input is not supported in this browser.'); }
  else { const recognition = new SpeechRecognition(); recognition.lang = 'en-US'; recognition.interimResults = false; recognition.maxAlternatives = 1; micButton?.addEventListener('click', () => { try { recognition.start(); micButton.setAttribute('aria-pressed', 'true'); status.textContent = 'Listening…'; } catch { status.textContent = 'Voice input is already active.'; } }); recognition.addEventListener('result', (event) => { input.value = event.results?.[0]?.[0]?.transcript || ''; input.dispatchEvent(new Event('input', { bubbles: true })); status.textContent = 'Sending your voice message…'; form.requestSubmit(); }); recognition.addEventListener('error', () => { status.textContent = 'Voice input unavailable. You can type instead.'; }); recognition.addEventListener('end', () => micButton?.setAttribute('aria-pressed', 'false')); }
  voiceToggle?.addEventListener('click', () => { emberVoiceEnabled = !emberVoiceEnabled; voiceToggle.setAttribute('aria-pressed', String(emberVoiceEnabled)); voiceToggle.textContent = emberVoiceEnabled ? 'Voice on' : 'Voice off'; if (!emberVoiceEnabled && speechAvailable) window.speechSynthesis.cancel(); status.textContent = emberVoiceEnabled ? 'Ember will speak replies aloud.' : 'Spoken replies are off.'; });

  function openChat(open) {
    panel.hidden = !open;
    launcher.setAttribute('aria-expanded', String(open));
    if (open) input.focus();
    else launcher.focus();
  }
  launcher.addEventListener('click', () => openChat(panel.hidden));
  close.addEventListener('click', () => openChat(false));
  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape' && !panel.hidden) openChat(false);
  });
  input.addEventListener('input', () => {
    input.style.height = 'auto';
    input.style.height = Math.min(input.scrollHeight, 110) + 'px';
  });

  function addMessage(role, text) {
    const bubble = document.createElement('div');
    bubble.className = 'ember-message ' + (role === 'user' ? 'ember-message-user' : 'ember-message-assistant');
    bubble.textContent = text;
    messages.appendChild(bubble);
    messages.scrollTop = messages.scrollHeight;
  }

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const message = input.value.trim();
    if (!message || sendButton.disabled) return;
    if (!apiBase) {
      status.textContent = 'Ember is built, but the secure AI service still needs its hosting URL configured.';
      return;
    }
    addMessage('user', message);
    history.push({ role: 'user', content: message });
    input.value = '';
    input.style.height = 'auto';
    sendButton.disabled = true;
    status.textContent = 'Ember is thinking…';
    try {
      const response = await fetch(apiBase + '/api/chat', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ message, history: history.slice(-8, -1) })
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.error || 'Ember is temporarily unavailable.');
      addMessage('assistant', data.reply);
      speakAsEmber(data.reply);
      history.push({ role: 'assistant', content: data.reply });
      if (history.length > 10) history.splice(0, history.length - 10);
      status.textContent = '';
    } catch (error) {
      history.pop();
      status.textContent = error.message || 'Could not reach Ember. Please try again.';
    } finally {
      sendButton.disabled = false;
      input.focus();
    }
  });
  input.addEventListener('keydown', (event) => {
    if (event.key === 'Enter' && !event.shiftKey) {
      event.preventDefault();
      form.requestSubmit();
    }
  });
}

const sampleCount = [
  { item: 'Vanilla base', unit: 'tubs', prior: 6, delta: 2 },
  { item: 'Whole milk', unit: 'gal', prior: 3, delta: 4 },
  { item: 'Paper cups', unit: 'sleeves', prior: 12, delta: 8 }
];

function renderSampleCount(applied) {
  const body = document.querySelector('#count-demo-body');
  const result = document.querySelector('#count-demo-result');
  if (!body || !result) return;
  body.replaceChildren(...sampleCount.map((line) => {
    const row = document.createElement('tr');
    const cells = [
      line.item,
      line.prior + ' ' + line.unit,
      applied ? (line.delta > 0 ? '+' : '') + line.delta + ' ' + line.unit : '—',
      (applied ? line.prior + line.delta : line.prior) + ' ' + line.unit,
      applied ? 'Suggested. A person must confirm before any record changes.' : 'Unconfirmed'
    ];
    cells.forEach((text, index) => {
      const cell = document.createElement(index === 0 ? 'th' : 'td');
      if (index === 0) cell.scope = 'row';
      cell.textContent = text;
      row.append(cell);
    });
    return row;
  }));
  result.textContent = applied
    ? 'DEMO result. These would-be quantities are a suggestion from the sample invoice. They were not saved.'
    : 'Waiting. Run the sample when you want to see a suggestion.';
}

const runSample = document.querySelector('#run-sample-invoice');
const resetSample = document.querySelector('#reset-sample-invoice');
if (runSample && resetSample) {
  renderSampleCount(false);
  runSample.addEventListener('click', () => renderSampleCount(true));
  resetSample.addEventListener('click', () => renderSampleCount(false));
}


// Ember's lightweight, visitor-controlled voice and page-awareness layer.
// Browser speech is used only after a visitor explicitly enables it.
const emberGuidePanel = document.querySelector('.ember-guide');
const emberHello = document.querySelector('.ember-say-hello');
const speechAvailable = 'speechSynthesis' in window;
let emberVoiceEnabled = false;

function speakAsEmber(message) {
  if (!speechAvailable || !emberVoiceEnabled || !message) return;
  window.speechSynthesis.cancel();
  const utterance = new SpeechSynthesisUtterance(message);
  utterance.rate = 0.96;
  utterance.pitch = 1.02;
  const voices = window.speechSynthesis.getVoices();
  const preferred = voices.find((voice) => /en-US/i.test(voice.lang) && /female|samantha|ava|aria|jenny/i.test(voice.name))
    || voices.find((voice) => /en-US/i.test(voice.lang));
  if (preferred) utterance.voice = preferred;
  emberGuidePanel?.classList.add('is-speaking');
  utterance.onend = () => emberGuidePanel?.classList.remove('is-speaking');
  utterance.onerror = () => emberGuidePanel?.classList.remove('is-speaking');
  window.speechSynthesis.speak(utterance);
}

emberHello?.setAttribute('aria-pressed', 'false');
emberHello?.addEventListener('click', () => {
  if (!speechAvailable) {
    emberHello.textContent = 'Speech is not supported in this browser';
    emberHello.disabled = true;
    return;
  }

  emberVoiceEnabled = !emberVoiceEnabled;
  emberHello.setAttribute('aria-pressed', String(emberVoiceEnabled));

  if (!emberVoiceEnabled) {
    window.speechSynthesis.cancel();
    emberGuidePanel?.classList.remove('is-speaking');
    emberHello.textContent = 'Hear Ember say hello';
    emberHello.setAttribute('aria-label', "Enable Ember's spoken voice");
    return;
  }

  emberHello.textContent = "Turn Ember's voice off";
  emberHello.setAttribute('aria-label', "Turn Ember's spoken voice off");
  speakAsEmber("Hello, welcome to The Collective. I'm Ember, your AI guide. I can help you explore our mission, programs, applications, and the future we're building together.");
});

// Never leave speech running after a visitor leaves or hides the page.
window.addEventListener('pagehide', () => window.speechSynthesis?.cancel());

document.querySelectorAll('.program-card a, .main-nav a, .eco-card a, .principle-list a').forEach((link) => {
  link.addEventListener('pointerenter', () => emberGuidePanel?.classList.add('is-attending'));
  link.addEventListener('pointerleave', () => emberGuidePanel?.classList.remove('is-attending'));
  link.addEventListener('click', () => {
    const label = (link.textContent || '').trim().replace(/\\s+/g, ' ');
    if (label && emberVoiceEnabled) speakAsEmber('Let me take you to ' + label + '.');
  });
});

document.addEventListener('pointerdown', (event) => {
  if (event.pointerType === 'mouse' || event.pointerType === 'touch') {
    if (!window.matchMedia?.('(prefers-reduced-motion: reduce)').matches) {
      const ripple = document.createElement('span');
      ripple.className = 'ember-tap-ripple';
      ripple.setAttribute('aria-hidden', 'true');
      ripple.style.left = event.clientX + 'px';
      ripple.style.top = event.clientY + 'px';
      document.body.append(ripple);
      ripple.addEventListener('animationend', () => ripple.remove(), { once: true });
    }
  }
  if (event.pointerType === 'touch' && emberGuidePanel && !emberGuidePanel.contains(event.target)) {
    emberGuidePanel.classList.add('is-attending');
    window.setTimeout(() => emberGuidePanel.classList.remove('is-attending'), 900);
  }
});

const emberPortrait = document.querySelector('.ember-guide-portrait img');
const emberGuideDescription = document.querySelector('.ember-guide-copy p');
const sectionIntros = {
  home: 'Welcome. I can guide you through The Collective and the projects taking shape.',
  mission: 'This is the purpose behind The Collective: for the people, for all the children, and for the future.',
  programs: 'Here are the programs and projects, with their current status clearly labeled.',
  platform: 'This section explores the wider Collective Vision platform and its connected ideas.',
  principles: 'Our principles keep people, consent, privacy, and accountability at the center.',
  ember: 'This is my home on The Collective website. I am an AI guide, not a person.',
  shops: 'Here is the food-business workflow direction. It is not a live inventory service.',
  approach: 'These examples show how useful tools can support people while leaving review and decisions in human hands.',
  build: 'This is the project build overview. We distinguish verified work from ideas and future plans.',
  'count-demo': 'This is a sample inventory workflow. It uses example data only and never changes a real shop record.',
  join: 'There are many ways to take part, from sharing ideas to helping test and review the work.',
  participate: 'Your experience and questions can help shape what The Collective builds next.'
};
if ('IntersectionObserver' in window && emberGuideDescription) {
  const sectionObserver = new IntersectionObserver((entries) => {
    const visible = entries.filter((entry) => entry.isIntersecting).sort((a, b) => b.intersectionRatio - a.intersectionRatio)[0];
    const message = visible && sectionIntros[visible.target.id];
    if (message) {
      emberGuideDescription.textContent = message;
      emberGuidePanel?.setAttribute('data-current-section', visible.target.id);
      emberGuidePanel?.classList.add('is-attending');
      window.clearTimeout(emberGuidePanel?._attentionTimer);
      if (emberGuidePanel) emberGuidePanel._attentionTimer = window.setTimeout(() => emberGuidePanel.classList.remove('is-attending'), 700);
    }
  }, { rootMargin: '-25% 0px -55% 0px', threshold: [0.1, 0.35, 0.6] });
  Object.keys(sectionIntros).forEach((id) => {
    const section = document.getElementById(id);
    if (section) sectionObserver.observe(section);
  });
}
if (emberPortrait) {
  document.addEventListener('pointermove', (event) => {
    if (event.pointerType !== 'mouse') return;
    const rect = emberPortrait.parentElement.getBoundingClientRect();
    const x = Math.max(-5, Math.min(5, ((event.clientX - rect.left) / rect.width - 0.5) * 10));
    const y = Math.max(-4, Math.min(4, ((event.clientY - rect.top) / rect.height - 0.5) * 8));
    emberPortrait.style.setProperty('--ember-pointer-x', x + 'px');
    emberPortrait.style.setProperty('--ember-pointer-y', y + 'px');
  }, { passive: true });
}
document.querySelectorAll('.eco-card, .program-card, .principle-list article, .hero-actions a, .brand-mark, .main-nav a, .site-footer a').forEach((target) => {
  target.addEventListener('focusin', () => emberGuidePanel?.classList.add('is-attending'));
  target.addEventListener('focusout', () => emberGuidePanel?.classList.remove('is-attending'));
 });
document.querySelectorAll('.eco-card, .program-card, .principle-list article, .hero-actions a, .brand-mark').forEach((target) => {
  target.addEventListener('pointerenter', () => emberGuidePanel?.classList.add('is-attending'));
  target.addEventListener('pointerleave', () => emberGuidePanel?.classList.remove('is-attending'));
  target.addEventListener('pointerdown', () => {
    emberGuidePanel?.classList.add('is-attending');
    window.setTimeout(() => emberGuidePanel?.classList.remove('is-attending'), 850);
  });
});
