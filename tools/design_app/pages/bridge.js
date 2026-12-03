(() => {
  try { if (window.parent === window || !window.parent.relayDesignTools) return; }
  catch { return; }
  window.sendDesignRequest = async (kind, subject, body) => {
    const response = await fetch('/api/send-to-claude', {
      method:'POST', headers:{'Content-Type':'application/json'},
      body:JSON.stringify({kind, subject, body})
    });
    const message = await response.text();
    if (!response.ok) throw new Error(message);
    return message;
  };
  const copy = document.querySelector('#copy'), out = document.querySelector('#out');
  if (!copy || !out) return;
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
      status.textContent = await window.sendDesignRequest(location.pathname.split('/')[2], document.title, out.textContent);
    } catch (error) { status.textContent = error.message; }
    finally { pending = false; refresh(); }
  };
})();
