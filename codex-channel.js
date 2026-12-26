(() => {
  const directory = new URL('.', location.href);
  const parts = directory.pathname.split('/').filter(Boolean);
  const page = parts.at(-1);
  const current = parts.at(-2) === 'live' ? 'LIVE' : 'DEV';
  const target = new URL(current === 'DEV' ? '../live/' + page + '/' : '../../' + page + '/', directory);
  const key = 'channel-' + page;
  const controls = document.querySelectorAll('nav input, nav select');
  const params = new URLSearchParams(location.hash.slice(1));
  for (const field of controls) {
    if (params.has(field.id)) {
      field.value = params.get(field.id);
      field.dispatchEvent(new Event(field.tagName === 'INPUT' ? 'input' : 'change'));
    }
  }
  if (current === 'DEV' && localStorage.getItem(key) === 'LIVE') {
    target.hash = location.hash;
    location.replace(target);
    return;
  }
  for (const button of document.querySelectorAll('[data-channel]')) {
    button.setAttribute('aria-pressed', String(button.dataset.channel === current));
    button.onclick = () => {
      if (button.dataset.channel === current) return;
      localStorage.setItem(key, button.dataset.channel);
      const filters = new URLSearchParams();
      for (const field of controls) {
        if (field.value) filters.set(field.id, field.value);
      }
      target.hash = filters.toString() || location.hash.replace(/^#(?:q|fc|ff|fd|fs)=.*/, '');
      location.replace(target);
    };
  }
})();
