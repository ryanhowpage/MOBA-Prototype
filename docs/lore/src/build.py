"""Builds the lore docs and the world bible PDF.

Usage (from the repo root):
	python3 -I docs/lore/src/build.py . out.pdf
	python3 -I docs/lore/src/build.py . --sync-data   (writes backstories, story
	    roles and lore updates from ingame.py into data/<voyager>.tres)

Reads WORLD_BIBLE.md, the backstories_*.py files, review.py and the Voyager
data files (data/*.tres, data/synergies/*.tres) for class, faction, title,
in-game lore and bonds. Writes docs/lore/VOYAGERS.md and
docs/lore/CONSISTENCY.md, then the PDF (needs reportlab).
"""
import glob
import os
import re
import sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else ".")
OUT_PDF = sys.argv[2] if len(sys.argv) > 2 else None
LORE = os.path.join(ROOT, "docs", "lore")
SRC = os.path.join(LORE, "src")
sys.dont_write_bytecode = True
sys.path.insert(0, SRC)

import backstories_a, backstories_b, backstories_c, backstories_d, ingame, review  # noqa: E402

BACK = {}
for m in (backstories_a, backstories_b, backstories_c, backstories_d):
	BACK.update(m.BACK)


# ---------------------------------------------------------------- game data
def _str(main, key):
	m = re.search(r'^' + key + r' = "((?:[^"\\]|\\.)*)"', main, re.M | re.S)
	return m.group(1).replace('\\"', '"').replace("\\n", "\n") if m else ""


def load_voyagers():
	out = {}
	for f in sorted(glob.glob(os.path.join(ROOT, "data", "*.tres"))):
		t = open(f, encoding="utf-8").read()
		if 'script_class="ChampionData"' not in t:
			continue
		main = t[t.rfind("[resource]"):]
		fid = os.path.basename(f)[:-5]
		out[fid] = dict(id=fid, name=_str(main, "display_name"), cls=_str(main, "champion_class"),
			title=_str(main, "title"), faction=_str(main, "faction") or "Drifter", lore=_str(main, "lore"))
	return out


def load_bonds(voy):
	bonds = {k: [] for k in voy}
	for f in sorted(glob.glob(os.path.join(ROOT, "data", "synergies", "*.tres"))):
		t = open(f, encoding="utf-8").read()
		name = _str(t, "display_name")
		kind = _str(t, "trigger")
		if kind == "squad":
			faction = _str(t, "faction")
			for k, v in voy.items():
				# Match Synergies.faction_of for the original Star Command roster.
				team = "The Star Command" if k in {"astronaut", "capcom", "rover", "summit", "bivouac"} else v["faction"]
				if team == faction:
					bonds[k].append("%s (squad: %s)" % (name, faction))
			continue
		resources = {rid: fid for fid, rid in re.findall(r'path="res://data/([^"/]+)\.tres" id="([^"]+)"', t)}
		pair = []
		for field in ("champion_a", "champion_b"):
			ref = re.search(r'^' + field + r' = ExtResource\("([^"]+)"\)', t, re.M)
			if ref and resources.get(ref.group(1)) in voy:
				pair.append(resources[ref.group(1)])
		if len(pair) == 2:
			a, b = pair
			relation = "against" if kind == "rival" else "with"
			bonds[a].append("%s (%s %s)" % (name, relation, voy[b]["name"]))
			bonds[b].append("%s (%s %s)" % (name, relation, voy[a]["name"]))
	return bonds


VOY = load_voyagers()
BONDS = load_bonds(VOY)
LAGRANGE = dict(id="lagrange", name="Lagrange", cls="Engage / Tank", title="The Still Point", faction="Halcyon",
	lore="(In design. Not on BETA yet.)")


def entries():
	rows = [VOY[k] for k in sorted(VOY)]
	if "lagrange" not in VOY:
		rows.append(LAGRANGE)
	return rows


# ---------------------------------------------------------------- data sync
def _tres_str(s):
	return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def sync_data():
	changed = []
	for fid in sorted(VOY):
		p = os.path.join(ROOT, "data", fid + ".tres")
		t = open(p, encoding="utf-8").read()
		cut = t.rfind("[resource]")
		head, main = t[:cut], t[cut:]
		orig = main
		vals = {}
		if fid in ingame.LORE:
			vals["lore"] = ingame.LORE[fid]
		if fid in BACK:
			vals["backstory"] = "\n\n".join(BACK[fid]["story"])
		vals["story_role"] = ingame.STORY_ROLES.get(fid, "")
		for key in ("lore", "backstory", "story_role"):
			if key not in vals:
				continue
			pat = re.compile(r'^' + key + r' = "(?:[^"\\]|\\.)*"\n', re.M | re.S)
			line = key + " = " + _tres_str(vals[key]) + "\n"
			if key == "story_role" and vals[key] == "":
				main = pat.sub("", main)
				continue
			if pat.search(main):
				main = pat.sub(lambda m: line, main, count=1)
			else:
				anchor = re.search(r'^lore = "(?:[^"\\]|\\.)*"\n', main, re.M | re.S)
				pos = anchor.end() if anchor else len(main)
				if key == "story_role":
					b = re.search(r'^backstory = "(?:[^"\\]|\\.)*"\n', main, re.M | re.S)
					pos = b.end() if b else pos
				main = main[:pos] + line + main[pos:]
		if main != orig:
			open(p, "w", encoding="utf-8").write(head + main)
			changed.append(fid)
	print("synced data files:", len(changed))


# ---------------------------------------------------------------- markdown
def write_voyagers_md():
	L = ["# Ryan's Relay: Voyager backstories", "",
		"Full backstories for every Voyager on `beta/nebula-touched`. They are also in the game: the main menu's Voyagers screen "
		"shows each one (`backstory` in `data/<voyager>.tres`, written by `build.py . --sync-data`). "
		"Class, faction, title, in-game lore and bonds are read from `data/`; backstories live in "
		"`docs/lore/src/backstories_*.py`. Regenerate with `python3 -I docs/lore/src/build.py . out.pdf`. "
		"See `WORLD_BIBLE.md` for places, dates and terms, and `CONSISTENCY.md` for open issues.", ""]
	for v in entries():
		b = BACK.get(v["id"])
		L.append("## %s, %s" % (v["name"], v["title"]))
		L.append("")
		L.append("| Class | Faction | Base | Bonds |")
		L.append("| --- | --- | --- | --- |")
		bonds = "; ".join(BONDS.get(v["id"], [])) or "None yet"
		L.append("| %s | %s | %s | %s |" % (v["cls"], v["faction"], b["base"] if b else "", bonds))
		L.append("")
		L.append("**In-game lore:** " + v["lore"])
		L.append("")
		if b:
			for p in b["story"]:
				L.append(p)
				L.append("")
			L.append("**Ties:** " + b["ties"])
			L.append("")
		else:
			L.append("_Backstory missing._")
			L.append("")
	open(os.path.join(LORE, "VOYAGERS.md"), "w", encoding="utf-8").write("\n".join(L))


def write_consistency_md():
	L = ["# Ryan's Relay: lore consistency review", "",
		"Contradictions and loose ends found across the in-game lore, bonds, README, primer, the concept dossier page "
		"and the Lagrange design, with their fixes. Reviewed 30 November 2026 against `beta/nebula-touched`; "
		"Ryan approved the fixes the same day and the in-game ones shipped on BETA (see the BETA patch notes).", "",
		"| # | Area | Conflict | Sources | Fix | Status |", "| --- | --- | --- | --- | --- | --- |"]
	for r in review.ISSUES:
		L.append("| " + " | ".join(x.replace("|", "/") for x in r) + " |")
	L += ["", "## Title changes (applied)", "",
		"Titles should be a role or an epithet, never a mechanic name.", "",
		"| Voyager | Old title | New title |", "| --- | --- | --- |"]
	for r in review.TITLES:
		L.append("| %s | %s | %s |" % r)
	L.append("")
	open(os.path.join(LORE, "CONSISTENCY.md"), "w", encoding="utf-8").write("\n".join(L))


# ---------------------------------------------------------------- PDF
def build_pdf(path):
	from reportlab.lib import colors
	from reportlab.lib.enums import TA_CENTER
	from reportlab.lib.pagesizes import A4
	from reportlab.lib.styles import ParagraphStyle
	from reportlab.lib.units import mm
	from reportlab.pdfbase import pdfmetrics
	from reportlab.pdfbase.ttfonts import TTFont
	from reportlab.platypus import (BaseDocTemplate, Frame, KeepTogether, PageBreak, PageTemplate,
		Paragraph, Spacer, Table, TableStyle)
	from reportlab.platypus.tableofcontents import TableOfContents

	fd = "/usr/share/fonts/truetype/liberation/"
	pdfmetrics.registerFont(TTFont("Sans", fd + "LiberationSans-Regular.ttf"))
	pdfmetrics.registerFont(TTFont("Sans-Bold", fd + "LiberationSans-Bold.ttf"))
	pdfmetrics.registerFont(TTFont("Sans-Oblique", fd + "LiberationSans-Italic.ttf"))
	from reportlab.pdfbase.pdfmetrics import registerFontFamily
	registerFontFamily("Sans", normal="Sans", bold="Sans-Bold", italic="Sans-Oblique", boldItalic="Sans-Bold")

	INK = colors.HexColor("#1B1E2B")
	VIOLET = colors.HexColor("#6B4FBF")
	CYAN = colors.HexColor("#2C9FD9")
	AMBER = colors.HexColor("#E08A2E")
	DRIFT = colors.HexColor("#8A74C9")
	HOME = colors.HexColor("#C9A84C")
	FCOL = {"Halcyon": CYAN, "Kestrel": AMBER, "Drifter": DRIFT, "Home": HOME}
	GRID = colors.HexColor("#C9C6D6")
	HEAD = colors.HexColor("#ECE8F7")

	body = ParagraphStyle("body", fontName="Sans", fontSize=9.2, leading=13.2, textColor=INK, spaceAfter=5)
	small = ParagraphStyle("small", parent=body, fontSize=7.8, leading=10.2, spaceAfter=0)
	smallb = ParagraphStyle("smallb", parent=small, fontName="Sans-Bold")
	h1 = ParagraphStyle("h1", fontName="Sans-Bold", fontSize=19, leading=24, textColor=VIOLET, spaceBefore=4, spaceAfter=10)
	h2 = ParagraphStyle("h2", fontName="Sans-Bold", fontSize=13, leading=17, textColor=INK, spaceBefore=10, spaceAfter=6)
	h3 = ParagraphStyle("h3", fontName="Sans-Bold", fontSize=11.5, leading=15, textColor=INK, spaceBefore=6, spaceAfter=4)
	quote = ParagraphStyle("quote", parent=body, fontName="Sans-Oblique", textColor=colors.HexColor("#4A4A5E"),
		leftIndent=8, borderPadding=(4, 6, 4, 6), backColor=colors.HexColor("#F4F2FA"), spaceBefore=2, spaceAfter=7)
	cover_t = ParagraphStyle("ct", fontName="Sans-Bold", fontSize=34, leading=40, alignment=TA_CENTER, textColor=VIOLET)
	cover_s = ParagraphStyle("cs", fontName="Sans", fontSize=13, leading=18, alignment=TA_CENTER, textColor=INK)
	toc1 = ParagraphStyle("toc1", fontName="Sans-Bold", fontSize=10.5, leading=15, leftIndent=0)
	toc2 = ParagraphStyle("toc2", fontName="Sans", fontSize=8.8, leading=11.5, leftIndent=14)

	def inline(s):
		s = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
		s = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", s)
		s = re.sub(r"`(.+?)`", r"<font name='Sans-Oblique'>\1</font>", s)
		s = re.sub(r"(?<![\w*])_(.+?)_(?![\w*])", r"<i>\1</i>", s)
		return s

	class Doc(BaseDocTemplate):
		def __init__(self, fn, **kw):
			super().__init__(fn, pagesize=A4, leftMargin=16 * mm, rightMargin=16 * mm, topMargin=16 * mm,
				bottomMargin=16 * mm, title="Ryan's Relay: World Bible", author="Ryan's Relay", **kw)
			fr = Frame(self.leftMargin, self.bottomMargin, self.width, self.height, id="f")
			self.addPageTemplates([PageTemplate(id="p", frames=[fr], onPage=self.deco)])
			self.n = 0

		def deco(self, c, d):
			if d.page == 1:
				c.saveState()
				c.setFillColor(colors.HexColor("#14121F"))
				c.rect(0, 0, A4[0], A4[1], fill=1, stroke=0)
				c.restoreState()
				return
			c.saveState()
			c.setFont("Sans", 7.5)
			c.setFillColor(colors.HexColor("#7A7890"))
			c.drawString(16 * mm, 9 * mm, "Ryan's Relay · World Bible · BETA (beta/nebula-touched) · 30 November 2026")
			c.drawRightString(A4[0] - 16 * mm, 9 * mm, str(d.page))
			c.setStrokeColor(VIOLET)
			c.setLineWidth(1.2)
			c.line(16 * mm, A4[1] - 11 * mm, A4[0] - 16 * mm, A4[1] - 11 * mm)
			c.restoreState()

		def beforeDocument(self):
			self.n = 0

		def afterFlowable(self, f):
			if isinstance(f, Paragraph) and f.style.name in ("h1", "h2"):
				lvl = 0 if f.style.name == "h1" else 1
				txt = f.getPlainText()
				key = "k%d" % self.n
				self.n += 1
				self.canv.bookmarkPage(key)
				self.canv.addOutlineEntry(txt, key, level=lvl, closed=lvl > 0)
				self.notify("TOCEntry", (lvl, txt, self.page, key))

	W = A4[0] - 32 * mm

	def table(rows, widths=None, head=True, font=small, colhead=None):
		data = []
		for i, r in enumerate(rows):
			st = smallb if (head and i == 0) else font
			data.append([Paragraph(inline(c), st) if not hasattr(c, "wrap") else c for c in r])
		n = len(rows[0])
		widths = widths or [W / n] * n
		t = Table(data, colWidths=widths, repeatRows=1 if head else 0)
		style = [("GRID", (0, 0), (-1, -1), 0.4, GRID), ("VALIGN", (0, 0), (-1, -1), "TOP"),
			("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
			("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4)]
		if head:
			style.append(("BACKGROUND", (0, 0), (-1, 0), HEAD))
		if colhead:
			style.append(("BACKGROUND", (0, 0), (0, -1), HEAD))
		t.setStyle(TableStyle(style))
		return t

	def widths_for(rows):
		n = len(rows[0])
		lens = [min(max(len(r[i]) for r in rows), 160) for i in range(n)]
		words = [max(len(w) for r in rows for w in (r[i].replace("*", "").split() or [""])) for i in range(n)]
		minw = [wd * 5.0 + 12 for wd in words]
		base = [max(l, 6) for l in lens]
		out = [W * b / sum(base) for b in base]
		fixed_set = set()
		for _ in range(n):
			short = [i for i in range(n) if i not in fixed_set and out[i] < minw[i]]
			if not short:
				break
			fixed_set.update(short)
			fixed = sum(minw[i] for i in fixed_set)
			rest = [i for i in range(n) if i not in fixed_set]
			tot = sum(base[i] for i in rest) or 1
			for i in fixed_set:
				out[i] = minw[i]
			for i in rest:
				out[i] = (W - fixed) * base[i] / tot
		return out

	story = []
	# cover
	story += [Spacer(1, 70 * mm), Paragraph("RYAN'S RELAY", ParagraphStyle("k", parent=cover_s, textColor=colors.HexColor("#B9A8F0"), fontSize=12)),
		Spacer(1, 6), Paragraph("<font color='#FFFFFF'>World Bible</font>", cover_t), Spacer(1, 10),
		Paragraph("<font color='#D8D4EA'>Setting, factions, history, the Relay, the maps, themes and storylines, "
			"backstories for all 58 Voyagers, a consistency review and a glossary.</font>", cover_s),
		Spacer(1, 40 * mm),
		Paragraph("<font color='#9A96B4'>BETA branch (beta/nebula-touched) · 30 November 2026<br/>"
			"Lore only: nothing here changes kits, numbers or balance.</font>", ParagraphStyle("c2", parent=cover_s, fontSize=9.5)),
		PageBreak()]
	# toc
	toc = TableOfContents()
	toc.levelStyles = [toc1, toc2]
	story += [Paragraph("Contents", ParagraphStyle("tch", parent=h1)), toc, PageBreak()]

	# world bible from markdown, glossary held back for the end
	md = open(os.path.join(LORE, "WORLD_BIBLE.md"), encoding="utf-8").read()
	glossary_md = None
	parts = re.split(r"\n(?=## )", md)
	bible_parts = []
	for p in parts:
		if p.startswith("## ") and "Glossary" in p.splitlines()[0]:
			glossary_md = p
		else:
			bible_parts.append(p)

	def render_md(text, first_h=None):
		out = []
		lines = text.split("\n")
		i = 0
		para = []

		def flush():
			if para:
				out.append(Paragraph(inline(" ".join(para)), body))
				para.clear()
		while i < len(lines):
			ln = lines[i]
			if ln.startswith("# "):
				flush()
				i += 1
				continue  # document title is on the cover
			if ln.startswith("## "):
				flush()
				out.append(Paragraph(inline(ln[3:]), h2))
			elif ln.startswith("### "):
				flush()
				out.append(Paragraph(inline(ln[4:]), h3))
			elif ln.startswith("|"):
				flush()
				rows = []
				while i < len(lines) and lines[i].startswith("|"):
					cells = [c.strip() for c in lines[i].strip().strip("|").split("|")]
					if not (any(c for c in cells) and all(re.fullmatch(r"-+", c) for c in cells if c)):
						rows.append(cells)
					i += 1
				if all(c == "" for c in rows[0]):
					rows = rows[1:]
					out.append(table(rows, widths_for(rows), head=False, colhead=True))
				else:
					out.append(table(rows, widths_for(rows), colhead=(rows[0][0] == "")))
				out.append(Spacer(1, 6))
				continue
			elif ln.startswith("> "):
				flush()
				out.append(Paragraph(inline(ln[2:]), quote))
			elif re.match(r"\d+\. ", ln):
				flush()
				out.append(Paragraph(inline(ln), ParagraphStyle("li", parent=body, leftIndent=12, firstLineIndent=-12)))
			elif ln.strip() == "":
				flush()
			else:
				para.append(ln.strip())
			i += 1
		flush()
		return out

	story.append(Paragraph("Part 1. The world", h1))
	for p in bible_parts:
		story += render_md(p)
	story.append(PageBreak())

	# voyagers
	story.append(Paragraph("Part 2. Voyager backstories", h1))
	story.append(Paragraph("Each Voyager's profile is read from the game's data files (class, faction, title, the one-line lore on "
		"the select screen, and bonds). The backstory expands that line without contradicting it. Where an entry "
		"depends on a fix in Part 3, it follows that fix.", body))
	roster = [["Voyager", "Title", "Class", "Faction"]] + [[v["name"], v["title"], v["cls"], v["faction"]] for v in entries()]
	story.append(table(roster, [W * 0.22, W * 0.38, W * 0.2, W * 0.2]))
	story.append(PageBreak())
	for v in entries():
		b = BACK[v["id"]]
		fc = FCOL.get(v["faction"], VIOLET)
		head = Paragraph("%s <font size=10 color='#6E6A86'>· %s</font>" % (inline(v["name"]), inline(v["title"])),
			ParagraphStyle("h2", parent=h2, textColor=fc))
		bonds = "<br/>".join(inline(bond) for bond in BONDS.get(v["id"], [])) or "None yet"
		info = Table([
			[Paragraph("Class", smallb), Paragraph(inline(v["cls"]), small), Paragraph("Faction", smallb),
				Paragraph("<font color='%s'><b>%s</b></font>" % (fc.hexval().replace("0x", "#"), v["faction"]), small)],
			[Paragraph("Base", smallb), Paragraph(inline(b["base"]), small), Paragraph("Bonds", smallb), Paragraph(bonds, small)],
			[Paragraph("Ties", smallb), Paragraph(inline(b["ties"]), small), "", ""],
		], colWidths=[W * 0.1, W * 0.42, W * 0.1, W * 0.38])
		info.setStyle(TableStyle([("GRID", (0, 0), (-1, -1), 0.4, GRID), ("VALIGN", (0, 0), (-1, -1), "TOP"),
			("BACKGROUND", (0, 0), (0, -1), HEAD), ("BACKGROUND", (2, 0), (2, 1), HEAD), ("SPAN", (1, 2), (3, 2)),
			("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3)]))
		block = [head, info, Spacer(1, 5), Paragraph("In-game lore: " + inline(v["lore"]), quote)]
		block += [Paragraph(inline(p), body) for p in b["story"]]
		story.append(KeepTogether(block))
		story.append(Spacer(1, 8))
	story.append(PageBreak())

	# review
	story.append(Paragraph("Part 3. Consistency review", h1))
	story.append(Paragraph("Contradictions and loose ends found across the in-game lore, bonds, README, primer, the concept "
		"dossier page and the Lagrange design. Ryan approved the fixes on 30 November 2026; the in-game ones shipped on "
		"BETA with a patch notes entry. The Status column says where each fix landed.", body))
	story.append(Paragraph("Issues and fixes", h2))
	rows = [[Paragraph(x, smallb) for x in ["#", "Area", "Conflict", "Fix", "Status"]]]
	for r in review.ISSUES:
		rows.append([Paragraph(inline(r[0]), small), Paragraph(inline(r[1]), small),
			Paragraph(inline(r[2]) + " <i>Sources: " + inline(r[3]) + ".</i>", small),
			Paragraph(inline(r[4]), small), Paragraph(inline(r[5]), small)])
	t = Table(rows, colWidths=[W * 0.06, W * 0.13, W * 0.36, W * 0.33, W * 0.12], repeatRows=1)
	t.setStyle(TableStyle([("GRID", (0, 0), (-1, -1), 0.4, GRID), ("VALIGN", (0, 0), (-1, -1), "TOP"),
		("BACKGROUND", (0, 0), (-1, 0), HEAD), ("TOPPADDING", (0, 0), (-1, -1), 3), ("BOTTOMPADDING", (0, 0), (-1, -1), 3)]))
	story.append(t)
	story.append(Paragraph("Title changes (applied)", h2))
	story.append(Paragraph("Titles should be a role or an epithet, never a mechanic name. These 17 changed on BETA.", body))
	story.append(table([["Voyager", "Old title", "New title"]] + [list(r) for r in review.TITLES], [W * 0.25, W * 0.3, W * 0.45]))
	story.append(PageBreak())

	# glossary
	story.append(Paragraph("Part 4. Glossary", h1))
	story += render_md(glossary_md.split("\n", 1)[1])

	doc = Doc(path)
	doc.multiBuild(story)


if __name__ == "__main__":
	if OUT_PDF == "--sync-data":
		sync_data()
		sys.exit(0)
	write_voyagers_md()
	write_consistency_md()
	missing = [v["name"] for v in entries() if v["id"] not in BACK]
	print("voyagers:", len(entries()), "missing backstories:", missing)
	if OUT_PDF:
		build_pdf(OUT_PDF)
		print("pdf:", OUT_PDF)
