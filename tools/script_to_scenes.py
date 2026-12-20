#!/usr/bin/env python3
"""Turn the game script (script/) into scene files the game plays (data/scenes/).

Every lettered sub-scene of a chapter ("## 4(c) HARROWMERE · MARKET MORNING")
becomes one resource file, data/scenes/04c.tres, read by
scripts/data/res/scene_data.gd and played by scripts/story/scene_runner.gd.
A part of a route-split chapter that is a scene in itself ("# 6C · ASHGATE")
becomes one too (06c); the parts' own sub-scenes are named 06a_a, 06b_d.

The files are generated, never edited by hand: change the script and run

    python3 tools/script_to_scenes.py            # write data/scenes/
    python3 tools/script_to_scenes.py --check    # exit 1 if data/scenes/ is stale

The script-lint CI workflow runs --check. Python 3 standard library only, and
the output depends on nothing but the script, so two runs write the same bytes.

What a scene file holds (see script/README.md for the marks):
  steps   the scene in order, each a Dictionary:
            {"line": [speaker, text], "emote": "!"}  dialogue; "notes" keeps the
                                                     inline stage directions
            {"direction": text}        a stage direction (never shown)
            {"card": text}             [CARD], a full-screen caption card
            {"choice": {"prompt", "options": [{"text", "effects", "steps", ...}]}}
            {"if": condition, "text": raw, "steps": [...]}   {...} ... {End}
            {"battle"|"item"|"party"|"codex"|"system"|"craft": text, "name"}
            {"split": true} / {"regroup": true}   PARTY SPLIT / PARTY REGROUP
  post    the (Post-conversation) lines, [speaker, text]
  next    the scene or chapter the last arrow points at ("03", "06c")

Conditions are normalised to "route:rhys", "party:pell", "flag:gift_pin" and
"choice:1"; anything else is kept as "?<the script's words>" and the runner
skips that block. Effects are {"affection": [who, "lead", n]},
{"harvest": n}, {"resolve": n, "who": ...}, {"flag": name}, {"join": id},
{"recipe": name}, {"chapter": "01"} and {"lead": id}; an option keeps its
script text in "raw" so nothing is lost.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "script"
OUT = ROOT / "data" / "scenes"
FIRST, LAST = 0, 10  # chapters converted: the Prelude, the Openings and Act I
RES_SCRIPT = "res://scripts/data/res/scene_data.gd"

SUB_HEADING = re.compile(r"^## (\d+)([A-Z]?)\(([a-z]\d?)\) (.+)$")
PART_HEADING = re.compile(r"^# (\d+)([A-Z]) · (.+)$")
SPEAKER = re.compile(r"^\*\*([A-Z0-9][A-Z0-9 '’.\-?&]*?)(?: \(([^)]*)\))?:\*\*\s*(.*)$")
TAG = re.compile(r"^\[([A-Z]+)\]\s*(.*)$")
EMOTE = re.compile(r"^\[(!|\?|\.\.\.|sweat|heart|note|anger)\]\s*")
DIRECTION = re.compile(r"\*\((.+?)\)\*")
QUOTE = re.compile(r'"([^"]*)"')
ROUTE_MARK = re.compile(r"\*\(?(Rhys|Ilka) route\)?:?\*\s*")
BOTH_MARK = re.compile(r"^\*Both:\*\s*")
# A speaker inside a choice's result: **NAME:**, **ILKA / RHYS** (co-lead):, or Ys: "...
INLINE_SPEAKER = re.compile(
    r"\*\*([A-Z][A-Z0-9 '’.\-?&]*?)(?: \(([^)]*)\))?:\*\*"
    r"|\*\*([A-Z][A-Z /]+)\*\* \(co-lead\):"
    r"|\b(Ys): (?=\")"
)
SMALL_WORDS = {"a", "an", "and", "at", "by", "for", "in", "of", "on", "the", "to", "with", "from"}
LEADS = {"Rhys Kade": "rhys", "Ilka Venn": "ilka"}
NUM = r"([+−-]\s?\d+|max)"
EFFECTS = [
    ("affection", re.compile(r"(?:(the co-lead's|[A-Z][a-z]+) )?Affection " + NUM)),
    ("resolve", re.compile(r"(?:(Party|Lead|[A-Z][a-z]+) )?Resolve " + NUM)),
    ("harvest", re.compile(r"Harvest " + NUM)),
    ("flag", re.compile(r"sets (?:Prelude flag )?`([a-z0-9_]+)`")),
    ("join", re.compile(r"\b([A-Z][a-z]+) joins the party")),
    ("recipe", re.compile(r"Recipe learned: \*\*(.+?)\*\*")),
]


def number(text):
    text = text.replace("−", "-").replace(" ", "")
    return 100 if text == "max" else int(text)


def title_case(text):
    """'WIDOW AT THE WELL' -> 'Widow at the Well'; 'RHYS (age 7)' keeps its note."""
    out = []
    for i, word in enumerate(text.split(" ")):
        if not word:
            continue
        if word.isupper() or not any(c.isalpha() for c in word):
            low = word.lower()
            if re.fullmatch(r"[ivx]+", low) and i > 0:
                out.append(word)
            elif i > 0 and low in SMALL_WORDS:
                out.append(low)
            else:
                out.append("-".join(p[:1].upper() + p[1:] for p in low.split("-")))
        else:
            out.append(word)
    return " ".join(out)


def speaker_name(name, note=""):
    """The name the dialogue box shows: LEAD and CO-LEAD stay for the runner."""
    if name in ("LEAD", "CO-LEAD"):
        return name
    out = title_case(name)
    if note:
        out += " (%s)" % (title_case(note) if note.isupper() else note)
    return out


def plain(text):
    """Markdown to the plain text a label shows: links, emphasis and code marks go."""
    text = re.sub(r"\[([^\]]+)\]\([^)]*\)", r"\1", text)
    text = text.replace("**", "").replace("*", "").replace("`", "")
    return re.sub(r"\s+", " ", text).strip()


def split_tags(text):
    """'A codex entry. [S] Rev 9:1' -> ('A codex entry.', '[S] Rev 9:1')."""
    m = re.search(r"\s\[(?:S|T|G)\]", " " + text)
    if not m:
        return text, ""
    at = max(m.start() - 1, 0)
    return text[:at].rstrip(" ·"), text[at:].strip()


def norm_cond(text):
    t = text.strip()
    m = re.fullmatch(r"(Rhys|Ilka) route", t)
    if m:
        return "route:" + m.group(1).lower()
    m = re.fullmatch(r"[Ii]f (?:Prelude )?(?:flag )?`([a-z0-9_]+)`", t)
    if m:
        return "flag:" + m.group(1)
    m = re.fullmatch(r"If option (\d+)", t)
    if m:
        return "choice:" + m.group(1)
    m = re.fullmatch(r"If ([A-Z][a-z]+)(?: (?:is )?in (?:the )?party)?", t)
    if m:
        return "party:" + m.group(1).lower()
    return "?" + t


def line_step(speaker, text):
    """One dialogue step from a speaker and the script's text of the line."""
    emote = ""
    m = EMOTE.match(text)
    if m:
        emote = m.group(1)
        text = text[m.end():]
    notes = [plain(n) for n in DIRECTION.findall(text)]
    shown = plain(DIRECTION.sub(" ", text))
    step = {"line": [speaker, shown or "..."], "emote": emote}
    if notes:
        step["notes"] = notes
    return step


def tag_step(tag, text):
    body, tags = split_tags(text)
    step = {tag.lower(): plain(body)}
    bold = re.search(r"\*\*(.+?)\*\*", body)
    if bold:
        step["name"] = plain(bold.group(1)).rstrip(".")
    elif tag == "BATTLE":
        step["name"] = re.split(r"\. | \(", plain(body))[0].rstrip(".")
    if tags:
        step["tags"] = tags
    return step


def result_lines(text):
    """Dialogue inside a choice's result: [(start, end, step)], in order."""
    found = []
    marks = list(INLINE_SPEAKER.finditer(text))
    for i, m in enumerate(marks):
        if m.group(1):
            who = speaker_name(m.group(1), m.group(2) or "")
        elif m.group(3):
            who = "CO-LEAD"
        else:
            who = speaker_name(m.group(4).upper())
        limit = marks[i + 1].start() if i + 1 < len(marks) else len(text)
        pos = m.end()
        said = []
        notes = []
        while pos < limit:
            rest = text[pos:limit]
            stripped = rest.lstrip()
            pos += len(rest) - len(stripped)
            d = re.match(r"\*\((.+?)\)\*", stripped)
            q = QUOTE.match(stripped)
            if d:
                notes.append(plain(d.group(1)))
                pos += d.end()
            elif q:
                said.append(q.group(1))
                pos += q.end()
            else:
                break
        step = {"line": [who, plain(" ".join(said)) or "..."], "emote": ""}
        if notes:
            step["notes"] = notes
        found.append((m.start(), pos, step))
    return found


def effects_in(text, cond=""):
    """Every effect written in a stretch of a result, in the order written."""
    hits = []
    guarded = []
    for g in re.finditer(r"\(If ([^,)]*), ([^)]*)\)", text):
        guarded.append((g.start(), g.end(), norm_cond("If " + g.group(1))))
    for kind, rx in EFFECTS:
        for m in rx.finditer(text):
            eff = {}
            if kind == "affection":
                who = m.group(1) or "lead"
                who = "co_lead" if who == "the co-lead's" else who.lower()
                eff["affection"] = [who, "lead", number(m.group(2))]
            elif kind == "resolve":
                eff["resolve"] = number(m.group(2))
                eff["who"] = (m.group(1) or "party").lower()
            elif kind == "harvest":
                eff["harvest"] = number(m.group(1))
            elif kind == "flag":
                eff["flag"] = m.group(1)
            elif kind == "join":
                eff["join"] = m.group(1).lower()
            elif kind == "recipe":
                eff["recipe"] = plain(m.group(1))
            when = cond
            for a, b, c in guarded:
                if a <= m.start() < b:
                    when = c
            if when:
                eff["if"] = when
            hits.append((m.start(), eff))
    hits.sort(key=lambda h: h[0])
    return [e for _, e in hits]


def parse_option(body, sayer):
    """One numbered option: what the button says, what it changes, what follows."""
    pre, arrow, post = body.partition("→")
    pre = pre.strip()
    post = post.strip()
    opt = {}
    m = ROUTE_MARK.match(pre)
    if m:
        opt["route"] = m.group(1).lower()
        pre = pre[m.end():]
    pre = BOTH_MARK.sub("", pre)
    label = re.match(r"^\*\*(.+?)\*\*\s*(.*)$", pre)
    steps = []
    effects = []
    if label:
        text = plain(label.group(1)).rstrip(".")
        rest = label.group(2)
        said = QUOTE.findall(rest)
        if said:
            steps.append({"line": [sayer, plain(" ".join(said))], "emote": ""})
        lead = LEADS.get(text)
        if lead and re.fullmatch(r"Chapter \d+", post):
            effects.append({"lead": lead})
    else:
        text = plain(pre)
        q = re.fullmatch(r'"([^"]*)"', text)
        if q:
            text = q.group(1)
    opt["text"] = text
    chapter = re.fullmatch(r"Chapter (\d+)", post)
    if chapter:
        effects.insert(0, {"chapter": chapter.group(1).zfill(2)})
    # A result may split by route: *Rhys route:* ... *Ilka route:* ...
    parts = []
    last, route = 0, ""
    for m in ROUTE_MARK.finditer(post):
        parts.append((route, post[last:m.start()]))
        last, route = m.end(), m.group(1).lower()
    parts.append((route, post[last:]))
    leftover = []
    for route, seg in parts:
        if not seg.strip():
            continue
        cond = "route:" + route if route else ""
        found = result_lines(seg)
        said = [s for _, _, s in found]
        guard = re.search(r"\(if `([a-z0-9_]+)`\)", seg)
        if guard and said:
            said = [{"if": "flag:" + guard.group(1), "text": "if `%s`" % guard.group(1), "steps": said}]
        if cond and said:
            said = [{"if": cond, "text": route.title() + " route", "steps": said}]
        steps.extend(said)
        rest = seg
        for a, b, _ in reversed(found):
            rest = rest[:a] + " " + rest[b:]
        effects.extend(effects_in(rest, cond))
        rest = DIRECTION.sub(" ", rest)
        rest = re.sub(r"\(if `[a-z0-9_]+`\)", " ", rest)
        leftover.append(plain(rest).strip(" ·."))
    opt["effects"] = effects
    opt["steps"] = steps
    words = " / ".join(w for w in leftover if w)
    if words:
        opt["result"] = words
    opt["raw"] = body.strip()
    return opt


def parse_choice(lines, sayer):
    """A '> **CHOICE**' block: the prompt and its numbered (and 1a.) options."""
    head = lines[0][1:].strip()
    prompt = plain(head.replace("**CHOICE**", "", 1))
    items = []
    for raw in lines[1:]:
        s = raw[1:].strip() if raw.startswith(">") else raw.strip()
        m = re.match(r"^(\d+)([a-z]?)\.\s+(.*)$", s)
        if m:
            items.append([int(m.group(1)), m.group(2), m.group(3)])
        elif items:
            items[-1][2] += " " + s
    options = []
    for num, sub, body in items:
        opt = parse_option(body, sayer)
        opt["number"] = num
        if sub and options:
            # 1a. / 1b.: a follow-up choice under option 1.
            parent = options[-1]
            follow = None
            for st in parent["steps"]:
                if "choice" in st:
                    follow = st
            if follow is None:
                follow = {"choice": {"prompt": "", "options": []}}
                parent["steps"].append(follow)
            opt["number"] = len(follow["choice"]["options"]) + 1
            follow["choice"]["options"].append(opt)
        else:
            options.append(opt)
    return {"choice": {"prompt": prompt, "options": options}}


def blocks(lines):
    """Paragraphs (joined lines), choice blocks and {condition} markers."""
    out = []
    para = []
    quote = []

    def flush():
        if para:
            out.append(("para", " ".join(para)))
            para.clear()
        if quote:
            out.append(("choice", list(quote)))
            quote.clear()

    for line in lines:
        s = line.strip()
        if s == "---" or not s:
            flush()
        elif re.fullmatch(r"\{[^}]*\}", s):
            flush()
            out.append(("cond", s[1:-1]))
        elif line.startswith(">"):
            if para:
                out.append(("para", " ".join(para)))
                para.clear()
            quote.append(line)
        else:
            if quote:
                flush()
            para.append(s)
    flush()
    return out


def parse_scene(body, sayer, warnings, where):
    steps = []
    post = []
    nxt = ""
    stack = [steps]
    last_speaker = sayer
    for kind, payload in blocks(body):
        target = stack[-1]
        if kind == "cond":
            if payload == "End":
                if len(stack) > 1:
                    stack.pop()
                else:
                    warnings.append("%s: {End} with no open block" % where)
                continue
            step = {"if": norm_cond(payload), "text": payload, "steps": []}
            target.append(step)
            stack.append(step["steps"])
            continue
        if kind == "choice":
            if not payload[0].startswith("> **CHOICE**"):
                warnings.append("%s: a quote block that is not a CHOICE: %s" % (where, payload[0][:60]))
                target.append({"direction": plain(" ".join(l.lstrip("> ") for l in payload))})
                continue
            target.append(parse_choice(payload, sayer))
            continue
        text = payload
        m = re.match(r"^\(Post-conversation\)\s*(.*)$", text)
        if m:
            sp = SPEAKER.match(m.group(1))
            if sp:
                st = line_step(speaker_name(sp.group(1), sp.group(2) or ""), sp.group(3))
                post.append(st["line"])
            continue
        m = re.match(r"^\*\*\[CARD\]\*\*\s*(.*)$", text)
        if m:
            card, tags = split_tags(m.group(1))
            step = {"card": plain(card)}
            if tags:
                step["tags"] = tags
            target.append(step)
            continue
        if text == "**PARTY SPLIT**":
            target.append({"split": True})
            continue
        if text == "**PARTY REGROUP**":
            target.append({"regroup": True})
            continue
        m = re.match(r"^→\s*\*\*(.+?)\*\*", text)
        if m:
            words = m.group(1)
            ch = re.search(r"Chapter (\d+)", words)
            part = re.fullmatch(r"(\d+)([A-Z])", words.strip())
            if ch:
                nxt = ch.group(1).zfill(2)
            elif part:
                nxt = part.group(1).zfill(2) + part.group(2).lower()
            continue
        m = TAG.match(text)
        if m and m.group(1) not in ("S", "T", "G"):
            target.append(tag_step(m.group(1), m.group(2)))
            continue
        m = SPEAKER.match(text)
        if m:
            last_speaker = speaker_name(m.group(1), m.group(2) or "")
            target.append(line_step(last_speaker, m.group(3)))
            continue
        if text.startswith("*(") and text.endswith(")*"):
            target.append({"direction": plain(" ".join(DIRECTION.findall(text)) or text)})
            continue
        warnings.append("%s: kept as a direction: %s" % (where, text[:70]))
        target.append({"direction": plain(text)})
    return steps, post, nxt


def chapter_files():
    out = []
    for p in sorted(SCRIPT.rglob("*.md")):
        m = re.match(r"^(\d\d)-", p.name)
        if m and FIRST <= int(m.group(1)) <= LAST:
            out.append((int(m.group(1)), p))
    out.sort()
    return [p for _, p in out]


def convert_chapter(path, warnings):
    lines = path.read_text(encoding="utf-8").splitlines()
    chapter = path.name[:2]
    source = ""
    for l in lines:
        if l.startswith("> **Sources.**"):
            source = l[len("> **Sources.**"):].strip()
            break
    head = "\n".join(lines[:4])
    chapter_route = "rhys" if "Rhys route only" in head else "ilka" if "Ilka route only" in head else ""
    sayer = "Ilsabet" if chapter == "00" else "LEAD"
    scenes = []
    current = None
    part_route = ""

    def close():
        if current is None:
            return
        body = current.pop("body")
        if current.pop("part_only", False) and not any(b.strip() and b.strip() != "---" for b in body):
            return
        where = "%s %s" % (path.relative_to(ROOT), current["id"])
        steps, post, nxt = parse_scene(body, sayer, warnings, where)
        current["steps"] = steps
        current["post"] = post
        current["next"] = nxt
        scenes.append(current)

    for line in lines:
        sub = SUB_HEADING.match(line)
        part = PART_HEADING.match(line)
        if sub or part or line.startswith("## ") or line.startswith("# "):
            close()
            current = None
            if sub:
                num, letter_part, letter, title = sub.groups()
                sid = chapter + (letter_part.lower() + "_" if letter_part else "") + letter
                route = part_route if letter_part else chapter_route
                current = {"id": sid, "chapter": chapter, "heading": "%s%s(%s)" % (num, letter_part, letter),
                           "title": plain(title), "route": route, "body": []}
            elif part:
                num, letter_part, title = part.groups()
                r = re.search(r"\((Rhys|Ilka) route\)", title)
                part_route = r.group(1).lower() if r else ""
                current = {"id": chapter + letter_part.lower(), "chapter": chapter, "heading": num + letter_part,
                           "title": plain(re.sub(r"\s*\((Rhys|Ilka) route\)", "", title)), "route": part_route,
                           "body": [], "part_only": True}
            continue
        if current is not None:
            current["body"].append(line)
    close()
    for i, sc in enumerate(scenes, 1):
        sc["place"] = title_case(sc["title"].split(" · ")[0]) if " · " in sc["title"] else ""
        sc["order"] = int(chapter) * 100 + i
        sc["source"] = source
    return scenes


def gd(v):
    """A value in Godot's text resource syntax."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, list):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join("%s: %s" % (gd(k), gd(x)) for k, x in v.items()) + "}"
    raise TypeError(type(v))


def render(sc):
    out = [
        '[gd_resource type="Resource" load_steps=2 format=3]',
        "",
        '[ext_resource type="Script" path="%s" id="1_data"]' % RES_SCRIPT,
        "",
        "[resource]",
        'script = ExtResource("1_data")',
    ]
    for key in ("id", "chapter", "heading", "title", "place", "route"):
        out.append("%s = %s" % (key, gd(sc[key])))
    out.append("steps = [" + ",\n".join(gd(s) for s in sc["steps"]) + "]")
    out.append("post = %s" % gd(sc["post"]))
    out.append("next = %s" % gd(sc["next"]))
    out.append("order = %d" % sc["order"])
    out.append("source = %s" % gd(sc["source"]))
    return "\n".join(out) + "\n"


def build():
    warnings = []
    files = {}
    for path in chapter_files():
        for sc in convert_chapter(path, warnings):
            name = sc["id"] + ".tres"
            if name in files:
                warnings.append("duplicate scene id %s" % sc["id"])
            files[name] = render(sc)
    return files, warnings


def main(argv):
    check = "--check" in argv
    files, warnings = build()
    for w in warnings:
        print("note: " + w, file=sys.stderr)
    existing = {p.name: p.read_text(encoding="utf-8") for p in OUT.glob("*.tres")} if OUT.exists() else {}
    if check:
        stale = sorted(n for n in files if existing.get(n) != files[n])
        extra = sorted(n for n in existing if n not in files)
        for n in stale:
            print("out of date: data/scenes/%s" % n)
        for n in extra:
            print("not made from the script: data/scenes/%s" % n)
        if stale or extra:
            print("FAILED: run python3 tools/script_to_scenes.py and commit data/scenes/")
            return 1
        print("OK: %d scene files match the script" % len(files))
        return 0
    OUT.mkdir(parents=True, exist_ok=True)
    for n in existing:
        if n not in files:
            (OUT / n).unlink()
    written = 0
    for n, text in sorted(files.items()):
        if existing.get(n) != text:
            (OUT / n).write_text(text, encoding="utf-8")
            written += 1
    print("%d scene files, %d written" % (len(files), written))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
