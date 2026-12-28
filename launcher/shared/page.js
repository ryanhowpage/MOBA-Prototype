"use strict";
// What the launcher's page (launcher/ui.html) and the Spectator's page
// (launcher/stream/ui.html) share: the game's files, news, account and crash
// question. Each page has the elements named here, and its own render(v) and
// openNotes(open).
const $ = (id) => document.getElementById(id), all = (q) => [...document.querySelectorAll(q)];
const NAMES = {main: "Main", beta: "DEV Build", vtest: "Voyager Test"};
const TAGS = {main: "LIVE", beta: "DEV BUILD", vtest: "OFFLINE ONLY"};
let view = {}, shownNews = "";
let crashWaits = () => false; // a page can hold the crash question back for a while
// The window hands these functions to the page. A plain browser has none.
const launcher = (name, ...args) => window["launcher" + name] && window["launcher" + name](...args);
const click = (id, f) => $(id).addEventListener("click", f);

// All text from the server goes in as text, never as HTML.
function el(tag, text, cls) {
	const e = document.createElement(tag);
	if (text) e.textContent = text;
	if (cls) e.className = cls;
	return e;
}
function day(date) { // "2026-12-21" -> "Dec 21"
	const d = new Date(date + "T12:00:00");
	return isNaN(d) ? date || "" : d.toLocaleDateString("en-US", {month: "short", day: "numeric"});
}
const base = (v) => /^(https:\/\/|http:\/\/(localhost|127\.0\.0\.1):)/.test(v.artBase || "") ? v.artBase : "";
const picture = (v, image) => base(v) && /^[0-9a-f]{64}$/.test(image || "") ? `${base(v)}objects/${image.slice(0, 2)}/${image}` : "";

// Builds published before the news page have only their notes.
function newsFromNotes(notes) {
	if (!notes.length) return {headline: "", features: []};
	const first = notes[0], clean = (t) => String(t || "").replace(/^New: /, "");
	const title = clean(first.title).split(/[,:;.](?:\s|$)/)[0];
	let features = notes.map((n) => ({title: clean(n.title), text: (n.notes || [])[0]}));
	const named = (first.notes || []).map((n) => /^([A-Z][^:.]{1,30}): ([^]+)$/.exec(n)).filter(Boolean);
	if (named.length > 2) features = named.map((m) => ({title: m[1], text: m[2]}));
	return {headline: title.length <= 48 ? title : "What's New", patch: first.patch, date: first.date, features: features.slice(0, 3)};
}
// Draws the news and patch notes. Returns the news when it is new, else null.
function renderNews(v) {
	const key = JSON.stringify([v.channel, !!v.busy && !(v.notes || []).length, v.news, v.notes, v.artBase]);
	if (key === shownNews) return null;
	shownNews = key;
	const notes = v.notes || [], news = v.news || newsFromNotes(notes);
	$("tag").textContent = TAGS[v.channel] || "";
	$("tag").className = v.channel === "main" ? "" : "dev";
	$("when").textContent = [news.patch && "Patch " + news.patch, day(news.date)].filter(Boolean).join(", ");
	$("headline").textContent = news.headline || NAMES[v.channel] || "";
	const features = (news.features || []).slice(0, 3).map((f) => {
		const row = el("div");
		row.append(el("b", f.title), el("span", f.text));
		return row;
	});
	if (!features.length) features.push(el("span", v.busy ? "Checking for news..." : "No patch notes for this build."));
	$("features").replaceChildren(...features);
	$("allNotes").hidden = !notes.length;
	if (!notes.length) openNotes(false);
	$("notes").replaceChildren(...notes.flatMap((n) => {
		const head = el("h3", n.title), list = el("ul");
		head.append(el("small", day(n.date)));
		list.append(...(n.notes || []).map((line) => el("li", line)));
		return [head, list];
	}));
	$("notes").scrollTop = 0;

	const fresh = (news.voyagers || []).filter((n) => picture(v, n.image)).slice(0, 4);
	$("fresh").hidden = !fresh.length;
	$("fresh").lastElementChild.replaceChildren(...fresh.map((n) => {
		const tile = el("div", "", "tile bevel"), img = el("img");
		img.alt = "";
		img.src = picture(v, n.image);
		img.onerror = () => { // offline: no broken pictures
			tile.remove();
			$("fresh").hidden = !$("fresh").lastElementChild.childElementCount;
		};
		tile.append(img, el("div", n.name, "d"), el("p", n.title));
		return tile;
	}));
	return news;
}
function renderAccount(v) {
	const p = v.player || {}, signed = !!p.id, src = p.avatar_url || "", img = $("avatar");
	$("reauthDev").hidden = !signed || !p.reauth_for_dev || !!v.waiting;
	$("signIn").hidden = signed || !!v.waiting;
	$("cancelLogin").hidden = !v.waiting;
	$("me").hidden = !signed;
	if (!signed) openMenu(false);
	$("player").textContent = p.display_name || "";
	$("accountMessage").textContent = $("profileMessage").textContent = v.accountMessage || "";
	$("initials").textContent = (p.display_name || "").split(/ +/).slice(0, 2).map((s) => s[0]).join("").toUpperCase();
	if (img.dataset.src !== src) {
		img.dataset.src = src;
		img.hidden = true;
		img.onload = () => { img.hidden = false; $("initials").hidden = true; };
		img.onerror = () => { img.hidden = true; $("initials").hidden = false; };
		if (src.startsWith("https://cdn.discordapp.com/avatars/")) img.src = src;
		else img.removeAttribute("src");
	}
	$("initials").hidden = !img.hidden;
	if (!signed && $("profilePanel").open) $("profilePanel").close();
	if (!$("profilePanel").open) $("newName").value = p.display_name || "";
	const matches = (v.matches || []).slice(0, 20);
	$("matches").hidden = !matches.length;
	$("noMatches").hidden = !!matches.length;
	$("matches").tBodies[0].replaceChildren(...matches.map((m) => {
		const row = el("tr");
		for (const value of [new Date(m.finished_at * 1000).toLocaleDateString(), m.map, m.voyager, m.won ? "Win" : "Loss", [m.kills, m.deaths, m.assists].join("/")])
			row.insertCell().textContent = value;
		return row;
	}));
}
// Asks about the last crash. Nothing leaves the PC unless Send Report is pressed.
function renderCrash(c) {
	const panel = $("crashPanel");
	if (!c) { if (panel.open) panel.close(); return; }
	const nextQuestion = panel.dataset.id !== c.id;
	if (nextQuestion) {
		panel.dataset.id = c.id;
		$("crashNote").value = "";
		$("crashNever").checked = false;
		openCrashText(false);
	}
	$("crashTitle").textContent = c.title;
	$("crashWhen").textContent = c.when;
	$("crashText").textContent = c.text;
	$("crashMessage").textContent = c.message || "";
	$("crashSend").textContent = c.sending ? "Sending" : c.message ? "Try Again" : "Send Report";
	for (const id of ["crashSend", "crashSkip", "crashNote", "crashNever"]) $(id).disabled = !!c.sending;
	if (!panel.open && !$("profilePanel").open && !crashWaits()) { panel.showModal(); $("crashNote").focus(); }
	else if (panel.open && nextQuestion) $("crashNote").focus(); // a stray Enter must not send the next report
}
function openCrashText(open) {
	$("crashText").hidden = !open;
	$("crashMore").textContent = open ? "Hide The Full Report" : "Show The Full Report";
	$("crashMore").setAttribute("aria-expanded", open);
}
const percentOf = (v) => v.busy ? Math.min(100, v.percent || 0) : 0;
// Draws the picked version, its button (label) and the list of versions.
function renderBuild(v, label) {
	const button = v.button || "Checking", states = Object.fromEntries((v.versions || []).map((r) => [r.id, r.state]));
	for (const row of all("#versions button")) {
		const id = row.dataset.id, on = id === v.channel;
		row.hidden = !(id in states);
		row.setAttribute("aria-pressed", on);
		row.disabled = !!v.busy;
		row.lastElementChild.textContent = on && (v.busy || button === "Running") ? label : states[id] || "";
	}
	const signed = !!(v.player || {}).id;
	const hideCode = (signed || v.betaUnlocked) && !v.replaceCode;
	if (hideCode) $("codeRow").hidden = true;
	$("codeBtn").hidden = hideCode || !$("codeRow").hidden;
	$("name").textContent = NAMES[v.channel] || v.label || "";
	const patch = (v.news || (v.notes || [])[0] || {}).patch;
	if (patch) $("name").append(" ", el("span", "Patch " + patch));
	$("status").textContent = $("status").title = v.status || "";
	$("status").className = v.bad ? "bad" : "";
	$("builds").textContent = `Installed: ${v.installed || "Not Installed"}  ·  On The Server: ${v.latest || "Unknown"}`;
	$("button").textContent = label;
	$("fill").style.width = percentOf(v) + "%";
	$("verify").disabled = !!v.busy || button === "Running" || button === "Not Ready Yet";
}
function openMenu(open) {
	$("menu").hidden = !open;
	$("me").setAttribute("aria-expanded", open);
}
function openCode(open) {
	$("codeRow").hidden = !open;
	$("codeBtn").hidden = open;
	(open ? $("code") : $("codeBtn")).focus();
}
// Connects the buttons both pages have. Each page calls it once.
function connectButtons() {
	for (const row of all("#versions button")) row.addEventListener("click", () => { if (row.dataset.id !== view.channel) launcher("Pick", row.dataset.id); });
	for (const b of all("[data-link]")) b.addEventListener("click", () => launcher("Link", b.dataset.link));
	click("signIn", () => launcher("SignIn"));
	click("reauthDev", () => launcher("SignIn"));
	click("cancelLogin", () => launcher("CancelSignIn"));
	click("me", () => openMenu($("menu").hidden));
	click("signOut", () => { openMenu(false); launcher("SignOut"); });
	click("profile", () => { openMenu(false); $("profilePanel").showModal(); launcher("Profile"); });
	click("closeProfile", () => $("profilePanel").close());
	$("profilePanel").addEventListener("close", () => renderCrash(view.crash));
	click("crashMore", () => openCrashText($("crashText").hidden));
	click("crashSend", () => launcher("CrashSend", view.crash.id, $("crashNote").value, $("crashNever").checked));
	click("crashSkip", () => launcher("CrashSkip", view.crash.id, $("crashNever").checked));
	$("crashPanel").addEventListener("cancel", (e) => { e.preventDefault(); if (!(view.crash || {}).sending) $("crashSkip").click(); });
	click("allNotes", () => openNotes(true));
	click("closeNotes", () => openNotes(false));
	click("play", () => launcher("Press"));
	click("verify", () => launcher("Verify"));
	click("folder", () => launcher("OpenFolder"));
	click("codeBtn", () => openCode(true));
	click("codeCancel", () => openCode(false));
	$("codeRow").addEventListener("submit", (e) => { e.preventDefault(); launcher("Code", $("code").value); });
	$("renameForm").addEventListener("submit", (e) => { e.preventDefault(); launcher("Rename", $("newName").value); });
}
