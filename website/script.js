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


// Ember's introduction is intentionally a static website guide for this phase.
const emberGuide = document.querySelector('.ember-guide');
const emberDismiss = document.querySelector('.ember-dismiss');
emberDismiss?.addEventListener('click', () => {
  emberGuide?.classList.add('is-hidden');
});
