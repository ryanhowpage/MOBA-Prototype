// Turns a <select> into a grid of buttons. The select stays the form's value, so drafts and summaries read it as before.
// info(value) gives {name, text, more, pic} for one option, all optional.
function drawChoices(select, info, cls = '') {
  let grid = select.nextElementSibling;
  if (!grid || !grid.classList.contains('choices')) {
    grid = document.createElement('div');
    grid.className = `choices ${cls}`;
    grid.setAttribute('role', 'radiogroup');
    const label = document.querySelector(`label[for="${select.id}"]`);
    if (label) grid.setAttribute('aria-label', label.textContent);
    select.after(grid);
    select.hidden = true;
    const pick = button => { select.value = button.dataset.value; select.dispatchEvent(new Event('input', { bubbles: true })); };
    grid.onclick = event => { const button = event.target.closest('.choice'); if (button) pick(button); };
    grid.onkeydown = event => {
      const step = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[event.key];
      if (!step) return;
      event.preventDefault();
      const all = [...grid.querySelectorAll('.choice:not(:disabled)')];
      const next = all[(all.indexOf(document.activeElement) + step + all.length) % all.length];
      next.focus();
      pick(next);
    };
  }
  const options = [...select.options].filter(option => option.value);
  // Same options as last time: only move the mark, so the pressed button keeps its focus.
  const key = JSON.stringify(options.map(option => option.value));
  if (grid.dataset.key !== key) {
    grid.dataset.key = key;
    grid.replaceChildren(...options.map(option => {
      const button = document.createElement('button'), text = document.createElement('span'), more = info(option.value) || {};
      button.type = 'button';
      button.className = 'choice';
      button.dataset.value = option.value;
      button.setAttribute('role', 'radio');
      if (more.pic) {
        const image = new Image();
        image.className = 'pic';
        image.alt = '';
        image.onerror = () => image.remove();
        image.src = more.pic;
        button.append(image);
      }
      const add = (tag, value) => { if (value) text.append(Object.assign(document.createElement(tag), { textContent: value })); };
      add('b', more.name || option.value);
      add('small', more.text);
      add('small', more.more);
      button.append(text);
      return button;
    }));
  }
  for (const [i, button] of [...grid.children].entries()) {
    const on = options[i].value === select.value;
    button.setAttribute('aria-checked', on);
    button.disabled = options[i].disabled;
    button.tabIndex = on || (!select.value && i === 0) ? 0 : -1;
  }
}
// The request as it stands: one line per question.
function drawLive(list, rows) {
  list.replaceChildren(...rows.map(([name, value]) => {
    const row = document.createElement('div'), dd = document.createElement('dd');
    row.append(Object.assign(document.createElement('dt'), { textContent: name }), dd);
    dd.textContent = value || 'Not Chosen';
    dd.classList.toggle('none', !value);
    return row;
  }));
}
