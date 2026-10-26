#!/usr/bin/env python3
"""loopcore — the engine of the SOP learning loop (Python stdlib + sqlite only, no installs).

Pieces:
  * events   : an append-only JSONL log of feedback (one JSON object per line)
  * lessons  : a small sqlite db (lessons + evidence links), scored with decay
  * text     : signal / kind / area rules for reading a reaction

Paths come from env so tests (and the game mirror) can point elsewhere:
  LOOP_DIR    default: the folder this file lives in
  LESSONS_MD  default: LOOP_DIR/../lessons.md
"""
import datetime as dt
import hashlib
import json
import math
import os
import re
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
LOOP_DIR = os.environ.get("LOOP_DIR", HERE)
FEEDBACK = os.environ.get("LOOP_FEEDBACK", os.path.join(LOOP_DIR, "feedback.jsonl"))
DB_PATH = os.environ.get("LOOP_DB", os.path.join(LOOP_DIR, "lessons.db"))
LESSONS_MD = os.environ.get("LESSONS_MD", os.path.join(os.path.dirname(LOOP_DIR.rstrip("/")), "lessons.md"))

# event sources that are the owner's own reactions
REACTION_SOURCES = set(os.environ.get("LOOP_REACTION_SOURCES", "owner").split(","))
HALF_LIFE_DAYS = 21.0      # evidence loses half its weight every 3 weeks
RULE_SCORE = 3.0           # watching -> rule at score >= 3 ...
RULE_EVENTS = 2            # ... with evidence from 2+ separate events
RULE_KEEP = 2.0            # a rule drops back to watching only below this (no flapping)

try:
    from zoneinfo import ZoneInfo
    TZ = ZoneInfo(os.environ.get("LOOP_TZ", "America/New_York"))
except Exception:  # pragma: no cover
    TZ = dt.timezone.utc


# ----------------------------------------------------------------- time
def now():
    return dt.datetime.now(TZ)


def parse_ts(s):
    if isinstance(s, dt.datetime):
        return s if s.tzinfo else s.replace(tzinfo=TZ)
    s = str(s).replace("Z", "+00:00")
    d = dt.datetime.fromisoformat(s)
    return d if d.tzinfo else d.replace(tzinfo=TZ)


def iso(d):
    return parse_ts(d).astimezone(TZ).isoformat(timespec="seconds")


def decay(ts, ref=None):
    ref = ref or now()
    age = max(0.0, (ref - parse_ts(ts)).total_seconds() / 86400.0)
    return 0.5 ** (age / HALF_LIFE_DAYS)


def short_date(ts):
    d = parse_ts(ts).astimezone(TZ)
    return d.strftime("%b ") + str(d.day)


# ----------------------------------------------------------------- reading a reaction
# Each pattern: (regex, weight). Longest/most specific phrases are tried first and the
# matched span is blanked, so "not bad" is never also read as "bad".
_EV = (r"(?:looks?|looking|that'?s|thats|it'?s|its|this is|thsi is|this|they|these|those|pretty|lowk(?:ey)?|honestly|ngl|icl|"
       r"acc(?:ually)?|so|super|really|rlly|kinda|very|is|was|are|were)(?: (?:damn|fucking|fuckin|lowk|lowkey|actually|acc))?")
SIGNAL_PATTERNS = [
    # conditionals and approvals that only look like ratings ("if it doesn't work then...", "do wtv u want")
    (r"\bif (?:it'?s |it |they |its |that'?s |thats )?(?:doesn'?t work|don'?t work|broken|buggy|bad|good|not good)\b", 0),
    (r"\b(?:do )?wtv (?:u|you) (?:want|need)\b|\bwhatever (?:u|you) (?:want|need)\b|\b(?:good|bad) news\b", 0),
    (r"\b(?:make|making|be|should|gotta|want|need)\b[^.!?]{0,40}?\b(?:look|be|feel|one|it|them)? ?(?:super |really |rlly |so |very |actually )*"
     r"(?:good|great|nice|clean|cool|amazing|perfect|better|high quality)\b", 0),
    # negated / softened phrases first
    (r"\bnot (?:that |too |even that |so )?bad\b|\bisn'?t (?:that |too )?bad\b|\bain'?t bad\b|\bnot horrible\b", +1),
    (r"\bnot good enough\b|\bnot even close\b", -2),
    (r"\bnot (?:good|great|it|right|clean|there)\b|\bisn'?t (?:good|great|it|right|there|clean)\b|\baren'?t (?:good|clean|that good)\b|\bain'?t (?:good|it)\b", -1),
    (r"\bdo (?:you|u) not learn\b|\bdid i not (?:tell|say)\b|\bhow many times\b", -2),
    # strong praise (evaluative frames only)
    (r"\bfire\b|🔥|\bgoated\b|\bthe goat\b|\bperfect\b|\b" + _EV + r" (?:fucking )?(?:great|amazing|insane|fire|sick|hard|awesome|perfect)\b|"
     r"\blove (?:it|this|that|the)\b|\bi (?:actually |really |lowkey |lowk |rlly )?(?:like|love|fw) (?:it|this|that|thsi)\b|\bi (?:really |rlly )?fw\b|"
     r"\bwe (?:getting|are getting|r getting) somewhere\b|\b(?:much|way)(?: much)* better\b|\b(?:cool|sick|hard|fire) asf\b|"
     r"\bmy (?:fav|favou?rite)s?\b|\b(?:fav|favou?rite) (?:\w+ )?(?:u|you) (?:made|did)\b|\bbest thing\b|\bi loved\b|\bgood shi(?:t)?\b|^w\b|\bbig w\b|\bhuge w\b|\bw tab\b|\bamazing\b|\bawesome\b", +2),
    # praise (evaluative frames only)
    (r"\bgood (?:stuff|job|work)\b|\bnice (?:job|work)\b|\b" + _EV + r" (?:good|nice|clean|cool|decent|better|fine|solid)\b|"
     r"\bsounds good\b|\b(?:that|it) works\b|\bthanks?(?: you)?\b|\bty\b|\bthx\b|\bdecent\b|"
     r"^(?:alr |ok |okay |yeah |yes |bet )?(?:nice|good|better|cool|clean|great|solid|bet good)\W*\*?$", +1),
    # strong rejection
    (r"\bhorrible\b|\bawful\b|\bgarbage\b|\bgarb\b|\btrash\b|\bslop\b|\bugly\b|\bboring\b|\b(?:really|rlly|so|very|pretty|super|kinda) bad\b|"
     r"\bway worse\b|\b(?:always|even) (?:do )?worse\b|\bdissatisfied\b|\bdisappointed\b|\bdowngrade\b|\bterrible\b|\bnasty\b|\bdogshit\b|\bshitty\b|^l\b|\bbig l\b|\bthat'?s an l\b", -2),
    # rejection
    (r"\bbad\b|\bworse\b|\bmid\b|\bweird\b|\btacky\b|\btoo (?:basic|realistic|bright|neon|much|long|slow|simple|plain|dark|small|big|thick|thin|fast)\b|"
     r"\bdoesn'?t (?:look|fit|feel)\b|\bdoesn'?t work\b|\bdon'?t (?:look|fit|work)\b|\bnot natural\b|\brough\b|\bwrong\b|"
     r"\bstill (?:doesn'?t|don'?t|not|broken|bugged|there|the same|has|have)\b|\bsucks\b|\bmeh\b|\bclay\b|\bwtf\b|\bugh\b|"
     r"\bsomething'?s missing\b|\blacking\b|\bnot innovative\b|\bmakes? 0 sense\b|\bmakes? no sense\b", -1),
    # resignation (he gave up asking) — mild negative
    (r"\bit'?s wtv\b|\bwtv\b|\bwhatever\b|\bnvm\b|\bforget it\b", -1),
]
CORRECTION = re.compile(
    r"\bi meant\b|\bno i (said|meant)\b|\bnot what i\b|\bi (said|told (you|u))\b|\bdid i not\b|\bthat'?s not (what|it)\b|"
    r"\bnone of (those|these|them) (are|is)\b|\binstead\b|\bstop (it|bro|now|everything)\b|^stop\b|\bwhy (did|would) (you|u)\b", re.I)
REPEAT = re.compile(
    r"\bagain\b|\bi told (you|u)\b|\bdid i not (tell|say)\b|\balready (told|said|asked)\b|\bresend\b|\bhow many times\b|"
    r"\bdo (you|u) not learn\b|\bstill\b|\bonce more\b|\blike i said\b|\bi thought i (said|told)\b", re.I)
PRESENCE = re.compile(
    r"^\?+$|^\?\?\?|\bany updates?\b|\bwya\b|\bhurry\b|\bwhy (?:so|is it so|r u so|are you so|you so) slow\b|\bway too long\b|"
    r"\btaking (?:so|too) long\b|\bupdate me\b", re.I)
PRESENCE_Q = re.compile(r"\b(?:u|you) (?:still|there|working|done)\b|\bare (?:you|u) working\b|^hello\b|^yo\W*$", re.I)
PERSONAL = re.compile(r"(?!x)x")  # unused in the game mirror (no chat mining here)

AREA_RULES = [
    ("cutscene", r"cutscene|cut scene|cutscned|reveal|catchphrase|trailer|mockup|intro video|motion.?graphic|kw v\d|chronos part|\bplot\b|pacing"),
    ("avatar", r"avatar|\bmodel|\b3d\b|hair|beard|\bface|\bhead\b|\bbody\b|\barms?\b|\blegs?\b|thigh|\bfeet\b|\bfoot\b|\br6\b|texture|"
               r"clothing|clothes|\bneck\b|\bskin\b|concept|clay|\bmesh|accessor|outfit|cloak|\bhood\b"),
    ("animation", r"animat|\banim\b|\bswing|\bpose|\bidle\b|walk cycle|keyframe"),
    ("vfx", r"\bvfx\b|\beffects?\b|\bglow|\bsand\b|lightning|lighting|\bneon\b|\baura\b|particle|trail"),
    ("bugfix", r"\bbugs?\b|\bfix|sweep|\berrors?\b|broken|crash|glitch|exploit|\bf9\b|playtest"),
    ("item", r"\bitems?\b|\bammo\b|weapon|longbow|thunder ?bat|frost ?axe|kunai|wrench|wind ?sword|bubble ?wand|gauntlet|"
             r"spring ?glove|firework|rubber ?ball|jelly ?wall|mirror ?decoy|swap ?blaster|hookshot|fireball|banana|freeze ?ray|"
             r"black ?hole|slam ?hammer|shield\b|launch ?pad|gust ?fan|turbo ?soda|feather"),
    ("ui", r"\bmenu|\bui\b|\bgui\b|button|settings|\bhud\b|\bfont|shop ui|battle ?pass|\bscreen\b|\bpanel\b|roll card|toast|leaderboard"),
    ("blessing", r"blessing|abilit|kangaroo|\bflash\b|\btank\b|swimmer|hot ?potato|sloth|phantom|web ?shooter|builderman|"
                 r"keyboard ?warrior|phoenix|judas|berserker|infinity|necromancer|seraph|chronos|stasis|singularity"),
    ("workflow", r"publish|\brbxl\b|github|\brepo\b|\bgc\b|group ?chat|instinct|prompt|\bbots?\b|api key|\bkey\b|worker"),
    ("comms", r"\btext|\bmessage|too long|\bupdate|\?\?\?|slow|hurry|explain"),
]
AREA_ALIASES = {
    "bug": "bugfix", "bugs": "bugfix", "bugsweep": "bugfix", "sweep": "bugfix", "fix": "bugfix", "bug-sweep": "bugfix",
    "cutscenes": "cutscene", "video": "cutscene", "renders": "render", "rendering": "render",
    "model": "avatar", "models": "avatar", "3d": "avatar", "avatars": "avatar",
    "anim": "animation", "animations": "animation",
    "items": "item", "weapon": "item", "weapons": "item",
    "menu": "ui", "gui": "ui",
    "blessings": "blessing", "ability": "blessing", "abilities": "blessing",
    "brief": "workflow", "worker": "workflow", "publish": "workflow",
    "text": "comms", "messages": "comms",
}
AREAS = [a for a, _ in AREA_RULES] + ["general"]
WEAK_AREAS = {"blessing", "general", "comms", "workflow"}


def norm_area(a):
    a = (a or "general").strip().lower()
    return AREA_ALIASES.get(a, a)


def _clean(t):
    t = (t or "").replace("\u2019", "'").replace("\u2018", "'")
    return t


def read_signal(text):
    """-> (signal -2..+2, [matched words], kind). kind: praise/rejection/correction/repeat/presence/neutral."""
    t = _clean(text).lower().strip()
    hits, total = [], 0
    work = t
    for pat, w in SIGNAL_PATTERNS:
        for m in list(re.finditer(pat, work, re.I | re.M)):
            if w:
                hits.append(m.group(0).strip())
            total += w
        work = re.sub(pat, " ", work, flags=re.I | re.M)
    kind = "neutral"
    words = len(t.split())
    if PRESENCE.search(t) or ("?" in t and PRESENCE_Q.search(t)) or (t.startswith("?") and words <= 4):
        kind = "presence"
    if CORRECTION.search(t):
        kind = "correction"
    if REPEAT.search(t) and (kind in ("correction",) or total < 0 or re.search(r"again|told|resend|how many|learn|i thought i", t)):
        kind = "repeat"
    if kind == "neutral":
        kind = "praise" if total > 0 else "rejection" if total < 0 else "neutral"
    sig = max(-2, min(2, total))
    if kind in ("correction", "repeat", "presence") and sig >= 0:
        sig = -1 if sig == 0 else sig  # a correction with praise words ("good but i said...") keeps its words
    return sig, hits, kind


def classify_area(*texts):
    """First area whose rule matches the earliest text that matches anything (his words win over the delivery)."""
    for t in texts:
        t = _clean(t).lower()
        if not t.strip():
            continue
        for area, pat in AREA_RULES:
            if re.search(pat, t, re.I):
                return area
    return "general"


def area_votes(words, artifact="", delivery=""):
    """Weighted vote: his words count 3 per keyword, the media delivery 1.5, my last bubble 1 (max 2 hits each).
    Weak areas (a blessing name, 'bro', the gc) count 0.3: they name a context, not a craft."""
    votes = {}
    for text, w in ((words, 3.0), (artifact, 1.5), (delivery, 1.0)):
        t = _clean(text).lower()
        if not t.strip():
            continue
        for area, pat in AREA_RULES:
            n = len(re.findall(pat, t, re.I))
            if n:
                votes[area] = votes.get(area, 0) + w * min(n, 2) * (0.3 if area in WEAK_AREAS else 1.0)
    if not votes:
        return "general"
    return max(votes.items(), key=lambda kv: (kv[1], -[a for a, _ in AREA_RULES].index(kv[0])))[0]


def event_id(source, ref):
    return source[:2] + "-" + hashlib.sha1(f"{source}:{ref}".encode()).hexdigest()[:12]


# ----------------------------------------------------------------- events (append-only)
def read_events(path=None):
    path = path or FEEDBACK
    out = []
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                out.append(json.loads(line))
            except ValueError:
                continue
    return out


def append_events(events, path=None):
    """Append events whose id/ref is not already in the log. Returns the ones written."""
    path = path or FEEDBACK
    have = set()
    for e in read_events(path):
        have.add(e.get("id"))
        if e.get("ref"):
            have.add(("ref", e.get("source"), e.get("ref")))
    new = []
    for e in events:
        key = ("ref", e.get("source"), e.get("ref")) if e.get("ref") else None
        if e["id"] in have or (key and key in have):
            continue
        have.add(e["id"])
        if key:
            have.add(key)
        new.append(e)
    if new:
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        with open(path, "a", encoding="utf-8") as fh:
            for e in new:
                fh.write(json.dumps(e, ensure_ascii=False) + "\n")
    return new


# ----------------------------------------------------------------- lessons db
SCHEMA = """
CREATE TABLE IF NOT EXISTS lessons (
  id TEXT PRIMARY KEY,
  area TEXT NOT NULL,
  text TEXT NOT NULL,
  match TEXT DEFAULT '',          -- regex: an event in this area that matches it is evidence for the lesson
  keep TEXT DEFAULT '',           -- regex: a POSITIVE event matching this = I followed the lesson and it worked
  contradict TEXT DEFAULT '',     -- regex: an event matching this argues against the lesson
  prior REAL DEFAULT 0,           -- seed weight (decays from prior_date like any evidence)
  prior_date TEXT,
  prior_events INTEGER DEFAULT 0, -- events the seed text cited
  prior_note TEXT DEFAULT '',
  score REAL DEFAULT 0,
  times_confirmed INTEGER DEFAULT 0,
  times_violated INTEGER DEFAULT 0,
  times_contradicted INTEGER DEFAULT 0,
  evidence_refs TEXT DEFAULT '[]',
  last_seen TEXT,
  status TEXT DEFAULT 'watching', -- watching / rule / retired
  pinned_retired INTEGER DEFAULT 0,
  source TEXT DEFAULT 'manual',
  created TEXT,
  kind TEXT DEFAULT 'avoid'       -- avoid (a mistake not to repeat) / win (something that worked: copy it)
);
CREATE TABLE IF NOT EXISTS evidence (
  lesson_id TEXT NOT NULL,
  event_id TEXT NOT NULL,
  kind TEXT NOT NULL,             -- violate (mistake happened again) / confirm (followed it, it worked) / contradict
  weight REAL NOT NULL,
  ts TEXT NOT NULL,
  ref TEXT,
  words TEXT,
  PRIMARY KEY (lesson_id, event_id)
);
CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT);
"""


def db(path=None):
    path = path or DB_PATH
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    con = sqlite3.connect(path)
    con.row_factory = sqlite3.Row
    con.executescript(SCHEMA)
    cols = {r[1] for r in con.execute("PRAGMA table_info(lessons)")}
    if "kind" not in cols:  # db made before wins existed
        con.execute("ALTER TABLE lessons ADD COLUMN kind TEXT DEFAULT 'avoid'")
        con.commit()
    return con


def next_id(con, prefix="L"):
    n = 0
    for (i,) in con.execute("SELECT id FROM lessons"):
        m = re.match(r"[A-Z]+(\d+)$", i)
        if m:
            n = max(n, int(m.group(1)))
    return f"{prefix}{n + 1:03d}"


def add_lesson(con, area, text, match="", keep="", contradict="", prior=1.0, prior_date=None,
               prior_events=0, prior_note="", source="manual", lid=None, status="watching", prefix="L", kind="avoid"):
    area = norm_area(area)
    for pat in (match, keep, contradict):
        if pat:
            re.compile(pat.lstrip("@"))  # fail loudly on a bad regex
    row = con.execute("SELECT id FROM lessons WHERE lower(text)=lower(?)", (text.strip(),)).fetchone()
    if row:
        return row["id"]
    lid = lid or next_id(con, prefix)
    con.execute(
        "INSERT INTO lessons(id,area,text,match,keep,contradict,prior,prior_date,prior_events,prior_note,status,source,created,last_seen,kind)"
        " VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
        (lid, area, text.strip(), match, keep, contradict, prior, iso(prior_date or now()), prior_events, prior_note,
         status, source, iso(now()), iso(prior_date or now()), kind if kind in ("avoid", "win") else "avoid"))
    con.commit()
    return lid


def event_text(e):
    d = e.get("delivery") or {}
    a = e.get("artifact") or {}
    return " || ".join(x for x in [e.get("words", ""), d.get("text", ""), a.get("text", ""), e.get("note", "")] if x)


def match_event(con, e):
    """Return [(lesson_id, kind, weight)] this event is evidence for."""
    if e.get("source") == "self_review" and e.get("kind") != "resolve":
        return []
    sig = e.get("signal", 0) or 0
    if sig == 0:
        return []
    words = _clean(e.get("words") or e.get("note") or "")
    full = _clean(event_text(e))
    area = norm_area(e.get("area"))

    def hit(pat):  # patterns read his words; a pattern starting with "@" reads the delivery text too
        if not pat:
            return False
        return bool(re.search(pat[1:], full, re.I)) if pat.startswith("@") else bool(re.search(pat, words, re.I))

    out = []
    for l in con.execute("SELECT * FROM lessons"):
        if l["kind"] == "win":
            pass  # a win's keep-pattern names the thing itself ("shop gui"), so it may be praised in any area
        elif l["area"] == "general":
            if not l["match"] and area != "general":
                continue
        elif l["area"] != area:
            continue
        w = float(abs(sig))
        if hit(l["contradict"]):
            out.append((l["id"], "contradict", w))
        elif sig < 0 and hit(l["match"]):
            out.append((l["id"], "violate", w))
        elif sig > 0 and hit(l["keep"]):
            out.append((l["id"], "confirm", w))
    return out


def link(con, e, lesson_id, kind, weight):
    con.execute("INSERT OR IGNORE INTO evidence(lesson_id,event_id,kind,weight,ts,ref,words) VALUES(?,?,?,?,?,?,?)",
                (lesson_id, e["id"], kind, weight, e["ts"], e.get("ref"), (e.get("words") or e.get("note") or "")[:300]))


def link_events(con, events):
    n = 0
    for e in events:
        for lid, kind, w in match_event(con, e):
            link(con, e, lid, kind, w)
            n += 1
    con.commit()
    return n


def rescore(con, ref=None):
    """Recompute every lesson's score/status from its prior + evidence, with decay."""
    ref = ref or now()
    for l in con.execute("SELECT * FROM lessons").fetchall():
        ev = con.execute("SELECT * FROM evidence WHERE lesson_id=? ORDER BY ts", (l["id"],)).fetchall()
        support = (l["prior"] or 0) * decay(l["prior_date"] or ref, ref) if l["prior"] else 0.0
        against = 0.0
        conf = viol = contra = 0
        refs, last = [], l["prior_date"]
        for x in ev:
            w = x["weight"] * decay(x["ts"], ref)
            if x["kind"] == "contradict":
                against += w
                contra += 1
            else:
                support += w
                conf += 1
                viol += 1 if x["kind"] == "violate" else 0
            if x["ref"]:
                refs.append(x["ref"])
            last = max(last or x["ts"], x["ts"])
        score = round(support - against, 2)
        events = conf + (1 if l["prior_events"] else 0) + max(0, (l["prior_events"] or 0) - 1)
        status = l["status"]
        if l["pinned_retired"] or (contra and against >= max(0.5, support)):
            status = "retired"
        elif status == "rule":
            status = "rule" if score >= RULE_KEEP else "watching"
        else:
            status = "rule" if (score >= RULE_SCORE and events >= RULE_EVENTS) else "watching"
        con.execute("UPDATE lessons SET score=?,times_confirmed=?,times_violated=?,times_contradicted=?,evidence_refs=?,"
                    "last_seen=?,status=? WHERE id=?",
                    (score, conf + (l["prior_events"] or 0), viol, contra, json.dumps(refs[-12:]), last, status, l["id"]))
    con.commit()


def lessons(con, area=None, status=None, kind=None):
    q, a = "SELECT * FROM lessons WHERE 1=1", []
    if kind:
        q += " AND kind=?"
        a.append(kind)
    if area:
        q += " AND area=?"
        a.append(norm_area(area))
    if status:
        q += " AND status=?"
        a.append(status)
    q += " ORDER BY CASE status WHEN 'rule' THEN 0 WHEN 'watching' THEN 1 ELSE 2 END, score DESC, id"
    return con.execute(q, a).fetchall()


def best_quotes(con, lesson_id, n=2):
    return con.execute("SELECT ts, words, kind FROM evidence WHERE lesson_id=? AND words<>'' ORDER BY weight DESC, ts DESC LIMIT ?",
                       (lesson_id, n)).fetchall()


# ----------------------------------------------------------------- lessons.md render / parse
META_RE = re.compile(r"\s*<!--\s*(.*?)\s*-->\s*$")


def _meta(l):
    kv = {"id": l["id"], "area": l["area"], "kind": l["kind"], "prior": l["prior"], "prior_events": l["prior_events"],
          "prior_date": (l["prior_date"] or "")[:10]}
    for k in ("match", "keep", "contradict"):
        if l[k]:
            kv[k] = l[k]
    return "<!-- " + json.dumps(kv, ensure_ascii=False) + " -->"


def render_md(con, path=None, title=None, intro=None, with_meta=False, max_quotes=2):
    """Render lessons.md. path=None -> LESSONS_MD; path="" -> return the text only."""
    path = LESSONS_MD if path is None else path
    title = title or "# LESSONS (learning loop) — read before starting a task"
    intro = intro or ("Format: [date] lesson — evidence. Promoted to RULE after it is proven 2+ times.")
    n_events = con.execute("SELECT COUNT(DISTINCT event_id) FROM evidence").fetchone()[0]
    out = [title, intro,
           f"_Scored by loop/lessons.py on {now().strftime('%b %d %Y %H:%M')} from {n_events} linked events. "
           f"RULE = score >= {RULE_SCORE:g} from {RULE_EVENTS}+ events; evidence halves every {HALF_LIFE_DAYS:g} days; "
           f"contradicted lessons retire. New lines without an [id] are imported on the next run._", ""]

    def snip(words, l):
        words = " ".join((words or "").split())
        for pat in (l["match"], l["keep"]):
            if not pat:
                continue
            m = re.search(pat.lstrip("@"), words, re.I)
            if m and not pat.startswith("@"):
                a = max(0, m.start() - 30)
                s = words[a:a + 80].strip()
                return ("…" if a else "") + s + ("…" if a + 80 < len(words) else "")
        return words[:80] + ("…" if len(words) > 80 else "")

    def line(l, rule):
        qs = best_quotes(con, l["id"], max_quotes)
        ev = "; ".join(f"{short_date(q['ts'])} \"{snip(q['words'], l)}\"" for q in qs)
        if not ev and l["prior_note"]:
            ev = l["prior_note"]
        tag = f"[{l['id']} · {l['area']} · score {l['score']:.1f} · {l['times_confirmed']}x proven"
        tag += f", {l['times_violated']}x broken]" if l["times_violated"] else "]"
        date = "" if rule else f"[{short_date(l['created'] or l['prior_date'])}] "
        s = f"- {date}{tag} {l['text']}" + (f" — evidence: {ev}" if ev else "")
        return s + (" " + _meta(l) if with_meta else "")

    out.append("## RULES (proven)")
    rules = lessons(con, status="rule", kind="avoid")
    out += [line(l, True) for l in rules] or ["- (none yet)"]
    out += ["", "## WINS (what worked: copy these)"]
    wins = [l for l in lessons(con, kind="win") if l["status"] != "retired"]
    out += [line(l, l["status"] == "rule") for l in wins] or ["- (none yet)"]
    out += ["", "## LESSONS (watching)"]
    watch = lessons(con, status="watching", kind="avoid")
    out += [line(l, False) for l in watch] or ["- (none yet)"]
    ret = lessons(con, status="retired")
    if ret:
        out += ["", "## RETIRED (contradicted — kept for history)"]
        out += [line(l, False) for l in ret]
    text = "\n".join(out) + "\n"
    if path:
        tmp = path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as fh:
            fh.write(text)
        os.replace(tmp, path)
    return text


LINE_RE = re.compile(r"^- (?:\[(?P<date>[A-Z][a-z]{2} \d{1,2})\] )?(?:\[(?P<tag>[A-Z]+\d+)[^\]]*\] )?(?P<body>.+)$")


def parse_md(path):
    """Read a lessons.md (seeded by hand or rendered by us). -> list of dicts."""
    out, section = [], None
    if not os.path.exists(path):
        return out
    with open(path, encoding="utf-8") as fh:
        raw_lines = fh.read().splitlines()
    for raw in raw_lines:
        if raw.startswith("## "):
            h = raw.lower()
            section = "win" if "win" in h else "rule" if "rule" in h else "retired" if "retired" in h else "watching"
            continue
        if not raw.startswith("- ") or section is None or raw.strip() == "- (none yet)":
            continue
        meta = {}
        m = META_RE.search(raw)
        if m:
            try:
                meta = json.loads(m.group(1))
            except ValueError:
                meta = {}
            raw = raw[:m.start()]
        lm = LINE_RE.match(raw)
        if not lm:
            continue
        body = lm.group("body").strip()
        text, _, evidence = body.partition(" — evidence: ")
        if not evidence:
            text, _, evidence = body.partition(" — ")
        if not evidence and not meta:  # "Text (Oct 26: ...)" style
            pm = re.match(r"^(.*?)\s*\((.*)\)\s*$", body)
            if pm and re.search(r"\b(Oct|Nov|Sep|Dec|Jan)\b|\d", pm.group(2)):
                text, evidence = pm.group(1), pm.group(2)
        out.append({"id": meta.get("id") or lm.group("tag"), "section": section, "text": text.strip().rstrip("."),
                    "evidence": evidence.strip(), "date": lm.group("date"), "meta": meta})
    return out
