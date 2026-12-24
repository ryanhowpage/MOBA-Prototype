"use strict";
window.Twitch.ext.onAuthorized(auth => { document.getElementById("channel").textContent = auth.channelId; });
