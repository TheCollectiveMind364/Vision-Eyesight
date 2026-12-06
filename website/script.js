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


// Ember's current approved visual asset is website/ember-3d.jpg (hyper-realistic 3D figure). Keep this identity consistent across website surfaces.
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
  launcher.innerHTML = '<span class="ember-launcher-orb"><img src="ember-3d.jpg" alt=""></span><span>Talk with Ember</span><span class="ember-launcher-pulse"></span>';

  const panel = document.createElement('section');
  panel.className = 'ember-chat-panel';
  panel.id = 'ember-chat-panel';
  panel.setAttribute('aria-label', 'Chat with Ember');
  panel.hidden = true;
  panel.innerHTML = `
    <header class="ember-chat-header">
      <div class="ember-chat-avatar"><img src="ember-3d.jpg" alt="Ember"></div>
      <div class="ember-chat-heading"><strong>Ember</strong><span><i></i> THE COLLECTIVE AI GUIDE</span></div>
      <button class="ember-chat-close" type="button" aria-label="Close chat">×</button>
    </header>
    <div class="ember-chat-messages" role="log" aria-live="polite" aria-relevant="additions">
      <div class="ember-message ember-message-assistant">Hi, I'm Ember. I'm here to help you explore The Collective, our mission, and the ideas we're building together. What would you like to know?</div>
    </div>
    <div class="ember-chat-status" aria-live="polite"></div>
    <form class="ember-chat-form">
      <label class="ember-chat-sr" for="ember-chat-input">Your message</label>
      <textarea id="ember-chat-input" rows="1" maxlength="2000" placeholder="Ask Ember something..." required></textarea>
      <button type="submit" aria-label="Send message">↑</button>
    </form>
    <p class="ember-chat-disclaimer">AI can make mistakes. Please don't share passwords or sensitive personal information.</p>
  `;

  document.body.append(launcher, panel);
  const close = panel.querySelector('.ember-chat-close');
  const form = panel.querySelector('form');
  const input = panel.querySelector('textarea');
  const messages = panel.querySelector('.ember-chat-messages');
  const status = panel.querySelector('.ember-chat-status');
  const sendButton = form.querySelector('button');

  function openChat(open) {
    panel.hidden = !open;
    launcher.setAttribute('aria-expanded', String(open));
    if (open) input.focus();
    else launcher.focus();
  }
  launcher.addEventListener('click', () => openChat(panel.hidden));
  close.addEventListener('click', () => openChat(false));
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
