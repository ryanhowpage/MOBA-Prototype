(() => {
  try { if (window.parent === window || !window.parent.relayDesignTools) return; }
  catch { return; }
  const copy = document.querySelector('#copy'), out = document.querySelector('#out');
  const send = document.createElement('button');
  send.type = 'button';
  send.textContent = 'Send To Claude';
  copy.after(send);
  let pending = false;
  function refresh() { send.disabled = pending || copy.disabled || out.hidden || !out.textContent.trim(); }
  const observer = new MutationObserver(refresh);
  observer.observe(out, {childList:true, subtree:true, characterData:true, attributes:true});
  observer.observe(copy, {attributes:true});
  refresh();
  send.onclick = async () => {
    pending = true;
    refresh();
    const status = document.querySelector('#status');
    try {
      const response = await fetch('/api/send-to-claude', {
        method:'POST', headers:{'Content-Type':'application/json'},
        body:JSON.stringify({kind:location.pathname.split('/')[2], subject:document.title, body:out.textContent})
      });
      status.textContent = await response.text();
    } catch (error) { status.textContent = error.message; }
    finally { pending = false; refresh(); }
  };
})();
