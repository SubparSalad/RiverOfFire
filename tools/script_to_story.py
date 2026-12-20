#!/usr/bin/env python3
"""Turn a chapter of the game script (script/*.md) into story scene files.

    python3 tools/script_to_story.py script/act4/29-the-gathering-field.md
    python3 tools/script_to_story.py --check     # every converted chapter is up to date

Each scene of the chapter (a "##" heading, or a "###" heading that sits
directly under a "#" layer heading, as in the endings) becomes one file,
data/story/<id>.tres, a StoryData resource (scripts/data/res/story_data.gd)
that scripts/data/story.gd plays through GameState.say, choose and
story_cards. The script stays the source of truth: lines are copied word for
word (CLAUDE.md, "The game script"), with stage beats such as *(beat)* taken
out of spoken lines and whole stage directions kept as narration.

Steps, each with an optional "when" (a Godot Expression, see story.gd):
  {"say": [[speaker, text], ...]}     speaker "" is narration; LEAD / CO-LEAD
                                      are swapped for the leads at play time
  {"cards": [text, ...]}              "~" first marks a scripture card
  {"choice": question, "options": [...], "effects": [{...}, ...], "store": flag}
  {"battle": text}                    a fight the chapter's flow starts (not played here)

Conditions in braces ({Rhys route}, {If all 412 rescued}) must be listed in
CONDITIONS below, so a new condition in the script fails loudly here instead
of playing for everyone.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "story"

# Chapters converted so far, with the id prefix of their scenes.
CHAPTERS = {
    "script/act4/29-the-gathering-field.md": "ch29",
    "script/endings/30-endings.md": "ch30",
}

# Script condition -> Godot Expression over the names story.gd provides:
# lead, colead (ids), resolve, harvest, rescued, act, and the functions
# flag(name), in_party(id), alive(id), affection(a, b).
CONDITIONS = {
    "Rhys route": 'lead == "rhys"',
    "Ilka route": 'lead == "ilka"',
    "If all 412 rescued": "rescued >= 412",
    'If the secret scene "A Message Never Sent" was seen': 'flag("secret_message_never_sent")',
    'If the secret scene "The Carved Sheep" was seen': 'flag("secret_carved_sheep")',
    "Ilka route, if Tobin was not found on the Shore": 'lead == "ilka" and not flag("tobin_found")',
    "Ilka route, if Tobin was found on the Shore": 'lead == "ilka" and flag("tobin_found")',
    "If the lead's Resolve is 0": "resolve <= 0",
    "If Juno or Hesper took the Mark in Act II": 'flag("marked_juno") or flag("marked_hesper")',
    "If Tobin was not found on the Shore, and the party breaks the children's pen before its conveyor reaches the temple":
        'not flag("tobin_found") and flag("children_pen_broken")',
    "If Tobin was not found on the Shore, and the conveyor reached the temple first":
        'not flag("tobin_found") and not flag("children_pen_broken")',
    "If all twelve Stones of Remembrance were raised and Ys is in the party": 'flag("stones_all") and in_party("ys")',
    "If Hesper is in the party, or the party has Hesper's Notes": 'in_party("hesper") or flag("hesper_notes")',
    "If the Image's governor was stripped and the Image beaten": 'flag("governor_beaten")',
    "If Tobin was rescued (300 or more before the Shore, or found at the Gathering Field)": 'flag("tobin_found")',
    'If S-04 "The Hundredth Sheep" was seen': 'flag("secret_hundredth_sheep")',
    'If Amos saw "The Empty Place" (secret scene)': 'flag("secret_empty_place")',
    "If Amos is alive": 'alive("amos")',
    "If Sable is in the party": 'in_party("sable")',
    "If Juno is in the party": 'in_party("juno")',
    "If Juno was the rival (Sable joined at the gate)": 'flag("juno_rival")',
    "If Tamsin forgave Veyla": 'flag("tamsin_forgave_veyla")',
    "If Doran's affection is 70 or more, or doran_spared_1 and 2 are both set":
        'affection("doran", lead) >= 70 or (flag("doran_spared_1") and flag("doran_spared_2"))',
    "If doran_spared_1 and doran_spared_2 are both set": 'flag("doran_spared_1") and flag("doran_spared_2")',
    "If the lamp was on the Shore": 'flag("lamp_on_shore")',
    "If the CO-LEAD survives": 'alive(colead)',
    "If the CO-LEAD died": 'not alive(colead)',
    "The CO-LEAD, if alive": 'alive(colead)',
    "Rhys route, Ilka alive": 'lead == "rhys" and alive("ilka")',
    "Ilka route, Rhys alive": 'lead == "ilka" and alive("rhys")',
    "If the co-lead survived the Abyss. Otherwise Ys narrates the same lines.": 'alive(colead)',
    "If Veyla left the LEAD on the Forum steps": 'flag("veyla_left")',
    "If Ys": 'in_party("ys")',
    "If Veyla": 'in_party("veyla")',
    "If Tamsin": 'in_party("tamsin")',
    "If Pell": 'in_party("pell")',
    "If Calder": 'in_party("calder")',
    "After the battle": "true",
}
NEGATE = {"Otherwise", "If not"}

# Options that set story flags beyond their numbers: (scene id, option number) -> flags.
OPTION_FLAGS = {
    ("ch29_c", 1, "Take the mark."): {"lead_marked": True},
    ("ch29_e", 1, "Yes."): {"governor_stripped": True},
}

SKIP_HEADINGS = re.compile(r"^(Writer's notes|Layer 2\b|Silent cards|The Babylon path's changes)", re.I)
SMALL = {"of", "the", "with", "and", "a", "at", "in", "on", "to", "from"}
NAMES = {
    "THE IMAGE (THROUGH ILSABET)": "The Image",
    "LEAD": "LEAD",
    "CO-LEAD": "CO-LEAD",
}


def speaker_name(raw: str) -> str:
    raw = raw.strip()
    if raw in NAMES:
        return NAMES[raw]
    raw = re.sub(r"\s*\([^)]*\)", "", raw)
    words = raw.split()
    out = []
    for i, w in enumerate(words):
        lw = w.lower()
        if i > 0 and lw in SMALL:
            out.append(lw)
        else:
            out.append("-".join(p[:1].upper() + p[1:] for p in lw.split("-")))
    return " ".join(out)


def clean(text: str) -> str:
    """Spoken text without stage beats or Markdown."""
    text = re.sub(r"\*\(([^)]*)\)\*", " ", text)  # *(beat)*, *(to Amos)*
    text = re.sub(r"\[(?:!|\?|\.\.\.|sweat|heart|note|anger)\]", " ", text)
    text = text.replace("**", "").replace("*", "")
    text = re.sub(r"\s+", " ", text).strip()
    text = re.sub(r"\s+([,.!?;:])", r"\1", text)
    return text


def narration(text: str) -> str:
    text = text.strip()
    if text.startswith("*(") and text.endswith(")*"):
        text = text[2:-2]
    text = text.replace("**", "").replace("*", "")
    return re.sub(r"\s+", " ", text).strip()


# Stage directions meant for the writers, not the player.
WRITER_ONLY = re.compile(r"^(If |Writer's note|The scene below is fixed|Both play the same|Fellowship: |Continues from |See |Each companion|After The Eleventh Hour|A still image)|fixed by the story bible", re.I)


def chunks(text: str, limit: int = 240) -> list:
    """Long narration split at sentence ends, so each piece fits the box."""
    if WRITER_ONLY.search(text):
        return []
    if len(text) <= limit:
        return [text]
    parts = re.split(r"(?<=[.!?:])\s+(?=[A-Z\"(])", text)
    out, cur = [], ""
    for p in parts:
        if cur and len(cur) + 1 + len(p) > limit:
            out.append(cur)
            cur = p
        else:
            cur = (cur + " " + p).strip()
    if cur:
        out.append(cur)
    return out


def card(text: str) -> str:
    text = re.sub(r"^\*\([^)]*\)\*\s*", "", text.strip())
    text = re.sub(r"\s*\[[SGT]\][^·]*$", "", text).strip()
    text = text.replace("**", "").replace("*", "")
    if "·" in text and text.startswith('"'):
        quote, ref = text.rsplit("·", 1)
        return "~%s\n%s" % (quote.strip(), ref.strip())
    if "·" in text:
        a, b = text.rsplit("·", 1)
        return "%s\n%s" % (a.strip(), b.strip())
    return text


EFFECT_NUM = re.compile(r"(Harvest|Resolve)\s*([+−-])\s*(\d+)", re.I)
AFFECTION = re.compile(r"(?:(\b[A-Z][a-z]+|CO-LEAD)(?:'s)?\s+)?[Aa]ffection(?:\s+with\s+(?:both|(\w+)))?\s*([+−-])\s*(\d+)")


def effects(text: str) -> dict:
    out = {}
    for m in EFFECT_NUM.finditer(text):
        v = int(m.group(3)) * (-1 if m.group(2) in "−-" else 1)
        out[m.group(1).lower()] = out.get(m.group(1).lower(), 0) + v
    for m in AFFECTION.finditer(text):
        who = (m.group(2) or m.group(1) or "CO-LEAD")
        if who.lower() in ("the", "if", "any"):
            continue
        v = int(m.group(4)) * (-1 if m.group(3) in "−-" else 1)
        who = "colead" if who in ("CO-LEAD",) else who.lower()
        out.setdefault("affection", {})[who] = v
    return out


def option_when(text: str) -> str:
    m = re.match(r"^\*\(([^)]*) only(?:, ([^)]*))?\)\*\s*", text)
    if not m:
        return ""
    who = m.group(1).strip().lower()
    return 'in_party("%s")' % who


class Scene:
    def __init__(self, sid: str, title: str):
        self.id = sid
        self.title = title
        self.steps = []
        self.choices = 0

    def add_say(self, speaker: str, text: str, when: str):
        if not text:
            return
        last = self.steps[-1] if self.steps else None
        if last and "say" in last and last.get("when", "") == when:
            last["say"].append([speaker, text])
        else:
            step = {"say": [[speaker, text]]}
            if when:
                step["when"] = when
            self.steps.append(step)

    def add(self, step: dict, when: str):
        if when:
            step["when"] = when
        self.steps.append(step)


def scene_id(prefix: str, heading: str) -> str:
    m = re.match(r"^\d+\(([a-z])\)", heading)
    if m:
        return "%s_%s" % (prefix, m.group(1))
    slug = re.sub(r"[^a-z0-9]+", "_", heading.lower()).strip("_")
    return "%s_%s" % (prefix, slug)


def convert(path: pathlib.Path, prefix: str) -> list:
    lines = path.read_text(encoding="utf-8").splitlines()
    scenes = []
    cur = None
    in_layer = False  # under a "#" heading with no "##" yet (endings layers)
    skipping = False
    conds = []  # stack of expressions
    last_closed = ""
    last_speaker = ""
    para = []
    choice = None
    unknown = []

    def when() -> str:
        return " and ".join("(%s)" % c for c in conds)

    def flush():
        nonlocal para, last_speaker
        if not para or cur is None or skipping:
            para = []
            return
        text = " ".join(s.strip() for s in para)
        para = []
        w = when()
        m = re.match(r"^\*\*([A-Z0-9][A-Z0-9 '’.\-?&]*?(?: \([^)]*\))?):\*\*\s*(.*)$", text)
        if m:
            sp = speaker_name(m.group(1))
            last_speaker = sp
            said = clean(m.group(2))
            if said:
                cur.add_say(sp, said, w)
            return
        if text.startswith("**[CARD]**"):
            cur.add({"cards": [card(text[len("**[CARD]**"):])]}, w)
            return
        m = re.match(r"^\[(SYSTEM|PARTY|ITEM|CODEX)\]\s*(.*)$", text)
        if m:
            cur.add_say("", narration(m.group(2)), w)
            return
        m = re.match(r"^\[BATTLE\]\s*(.*)$", text)
        if m:
            cur.add({"battle": narration(m.group(1))}, w)
            return
        if text.startswith("→") or text.startswith("|") or text == "---":
            return
        if text.startswith("- "):
            for item in re.split(r"(?:^|\s)- (?=\*)", text):
                item = item.strip()
                if not item:
                    continue
                bm = re.match(r"^\*(Rhys|Ilka):\*\s*(.*)$", item)
                vm = re.match(r"^\*\((\w+)\)\*\s*(.*)$", item)
                if bm:
                    cond = 'lead == "%s"' % bm.group(1).lower()
                    cur.add_say(last_speaker or "LEAD", clean(bm.group(2)), " and ".join(x for x in [w and "(%s)" % w, "(%s)" % cond] if x))
                elif vm:
                    cond = 'flag("message_version") == "%s"' % vm.group(1)
                    cur.add_say(last_speaker, clean(vm.group(2)), " and ".join(x for x in [w and "(%s)" % w, "(%s)" % cond] if x))
                else:
                    for c in chunks(narration(item.lstrip("- "))):
                        cur.add_say("", c, w)
            return
        if text.startswith("*(") or text.startswith("*"):
            for c in chunks(narration(text)):
                cur.add_say("", c, w)
            return
        # Plain prose (a chapter's notes between scenes): narration.
        for c in chunks(narration(text)):
            cur.add_say("", c, w)

    def end_choice():
        nonlocal choice
        if choice is not None and cur is not None and not skipping:
            cur.add(choice["step"], choice["when"])
        choice = None

    for raw in lines:
        line = raw.rstrip()
        h = re.match(r"^(#{1,3})\s+(.*)$", line)
        if h:
            flush()
            end_choice()
            level, title = len(h.group(1)), h.group(2).strip()
            if level == 1:
                in_layer = True
                skipping = bool(SKIP_HEADINGS.match(title)) or title.startswith(prefix[2:] + " ·") or re.match(r"^\d+ ·", title) is not None
                if not skipping and title.startswith("Layer 4"):
                    cur = Scene(scene_id(prefix, title), title)
                    scenes.append(cur)
                elif not skipping:
                    cur = None
                conds = []
                continue
            if level == 2 or (level == 3 and in_layer and (cur is None or not cur.id.startswith(scene_id(prefix, "x")[:0] + prefix + "_") or cur.title.startswith("Layer") or True) and not re.match(r"^\d+\(", cur.title if cur else "")):
                if level == 3 and cur is not None and re.match(r"^\d+\(", cur.title):
                    pass
                else:
                    skipping = bool(SKIP_HEADINGS.match(title))
                    conds = []
                    if skipping:
                        cur = None
                        continue
                    if level == 2:
                        in_layer = False if re.match(r"^\d+\(", title) else in_layer
                    cur = Scene(scene_id(prefix, title), title)
                    scenes.append(cur)
                    continue
            continue  # a "###" inside a "##" scene: the scene goes on
        if skipping or cur is None:
            continue
        s = line.strip()
        if not s:
            flush()
            end_choice()
            continue
        c = re.match(r"^\{(.*)\}$", s)
        if c:
            flush()
            end_choice()
            body = c.group(1).strip()
            if body == "End":
                last_closed = conds.pop() if conds else ""
            elif body in NEGATE:
                conds.append("not (%s)" % last_closed if last_closed else "true")
            elif body in CONDITIONS:
                conds.append(CONDITIONS[body])
            else:
                unknown.append(body)
                conds.append("false")
            continue
        if s.startswith("> **CHOICE**"):
            flush()
            end_choice()
            cur.choices += 1
            q = narration(s[len("> **CHOICE**"):])
            choice = {"when": when(), "step": {"choice": q, "options": [], "effects": [], "option_when": [],
                "store": "%s_choice%d" % (cur.id, cur.choices)}}
            continue
        if s.startswith("> **Sources.**") or s.startswith("> **Tone") :
            continue
        m = re.match(r"^> (\d+)\.\s+(.*)$", s)
        if m and choice is not None:
            body = m.group(2)
            opt, _, eff = body.partition("→")
            ow = option_when(opt.strip())
            opt_text = clean(opt)
            if re.match(r"^\(?[A-Z][a-z]+ only", opt_text):
                opt_text = re.sub(r"^\(?[^)]*only[^)]*\)\s*", "", opt_text)
            e = effects(eff)
            extra = OPTION_FLAGS.get((cur.id, int(m.group(1)), opt_text))
            if extra:
                e["set"] = extra
            choice["step"]["options"].append(opt_text)
            choice["step"]["effects"].append(e)
            choice["step"]["option_when"].append(ow)
            continue
        if re.match(r"^> \d+[a-z]\.", s):
            continue  # follow-up choices are played by their chapter's code
        if s.startswith(">"):
            s = s.lstrip("> ").strip()
            if not s:
                continue
        if s.startswith("- "):
            flush()  # each bullet is a paragraph of its own
        para.append(s)
    flush()
    end_choice()
    if unknown:
        raise SystemExit("%s: conditions not in CONDITIONS:\n  %s" % (path, "\n  ".join(sorted(set(unknown)))))
    return [sc for sc in scenes if sc.steps]


def gd(v) -> str:
    """A value in Godot's text resource syntax."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{\n" + ",\n".join("%s: %s" % (gd(k), gd(x)) for k, x in v.items()) + "\n}"
    raise TypeError(v)


def source_tags(path: pathlib.Path) -> str:
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("> **Sources.**"):
            return line[len("> **Sources.**"):].strip()
    return "[G]"


def render(sc: Scene, chapter: str, order: int, sources: str) -> str:
    for st in sc.steps:
        if "choice" in st and not any(st["option_when"]):
            del st["option_when"]
    return "\n".join([
        '[gd_resource type="Resource" load_steps=2 format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/data/res/story_data.gd" id="1_data"]',
        "",
        "[resource]",
        'script = ExtResource("1_data")',
        "id = %s" % gd(sc.id),
        "title = %s" % gd(sc.title),
        "chapter = %s" % gd(chapter),
        "steps = %s" % gd(sc.steps),
        "order = %d" % order,
        "source = %s" % gd("Generated from %s by tools/script_to_story.py. Sources: %s" % (chapter, sources)),
        "",
    ])


def build(rel: str) -> dict:
    path = ROOT / rel
    prefix = CHAPTERS.get(rel) or "ch" + re.match(r"(\d+)", path.name).group(1)
    sources = source_tags(path)
    out = {}
    base = int(re.match(r"(\d+)", path.name).group(1)) * 1000
    for i, sc in enumerate(convert(path, prefix)):
        out[OUT / ("%s.tres" % sc.id)] = render(sc, rel, base + i, sources)
    return out


def main(argv: list) -> int:
    check = "--check" in argv
    rels = [a for a in argv if not a.startswith("--")] or list(CHAPTERS)
    stale = []
    OUT.mkdir(parents=True, exist_ok=True)
    for rel in rels:
        rel = str(pathlib.Path(rel).resolve().relative_to(ROOT)) if pathlib.Path(rel).exists() else rel
        for f, text in build(rel).items():
            if check:
                if not f.exists() or f.read_text(encoding="utf-8") != text:
                    stale.append(str(f.relative_to(ROOT)))
            else:
                f.write_text(text, encoding="utf-8")
                print("wrote", f.relative_to(ROOT))
    if stale:
        print("story files out of date with the script; run python3 tools/script_to_story.py:\n  " + "\n  ".join(stale))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
