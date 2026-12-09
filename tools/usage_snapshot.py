"""Template from Marco's Hub (Letta/Skills/Skill 30 - Recording Prep/templates/usage_snapshot/), installed as tools/usage_snapshot.py.

Append a usage snapshot of this build to docs/records/USAGE_LOG.md (Google Antigravity edition).

What it measures (read from the local Antigravity conversation databases on disk, never copying chat content):
  every Antigravity conversation (app, CLI or IDE) whose database changed at or after --since and that mentions this
  project's folder: generations, input tokens, cache writes, cache reads, output tokens (thinking included) and the
  thinking share, plus the first and last change time of the conversation file.
Where the data lives (Antigravity keeps one SQLite file per conversation, token usage in the `gen_metadata` table as a
  protobuf blob, field 1 > field 4 = usage stats: 2 input, 3 output, 4 cache write, 5 cache read, 9 thinking, 11 response
  id): %USERPROFILE%\\.gemini\\antigravity\\conversations, ...\\antigravity-cli\\conversations, ...\\antigravity-ide\\conversations.
  This layout is not an official Google format: if a future Antigravity version changes it, the snapshot says the data
  was not readable instead of guessing, and the build records Marco's quota readings only.
What it cannot measure: the quota bars of the model selector (five hour and weekly) belong to the whole Google account
  and include every other session of the user. Pass Marco's readings so each snapshot records them next to the exact
  numbers; a difference between two snapshots is an upper bound for this build, never an exact share.

Each build has its own project folder, so this reads only this build's conversations. In a comparison the other build runs in its
own folder, often in another tool on another plan. Pass --since (your build start) so earlier conversations are not counted.

Run: C:\\Python314\\python.exe -E -P tools/usage_snapshot.py "label" --since 2026-12-01T10:00
                                  [--five-hour PCT] [--weekly PCT] [--weekly-resets ISO] [--credits N --credits-tool NAME]
                                  [--api-prices in,cache_write,cache_read,out] [--note "text"]
"""
from __future__ import annotations

import argparse
import datetime as dt
import shutil
import sqlite3
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GEMINI = Path.home() / ".gemini"
CONV_DIRS = [GEMINI / app / sub for app in ("antigravity", "antigravity-cli", "antigravity-ide") for sub in ("conversations", "implicit")]


def parse_since(text: str) -> dt.datetime | None:
    if not text:
        return None
    value = dt.datetime.fromisoformat(text)
    if value.tzinfo is None:
        value = value.astimezone()
    return value.astimezone(dt.timezone.utc)


def varint(buf: bytes, i: int) -> tuple[int, int]:
    shift = result = 0
    while True:
        if i >= len(buf):
            raise ValueError("truncated varint")
        b = buf[i]
        i += 1
        result |= (b & 0x7F) << shift
        if not b & 0x80:
            return result, i
        shift += 7
        if shift > 70:
            raise ValueError("bad varint")


def pb(buf: bytes) -> dict[int, list]:
    """Minimal protobuf reader: field number -> list of ints (varint and fixed) or bytes (length delimited)."""
    out: dict[int, list] = {}
    i = 0
    while i < len(buf):
        key, i = varint(buf, i)
        field, wire = key >> 3, key & 7
        if field == 0:
            raise ValueError("field 0")
        if wire == 0:
            val, i = varint(buf, i)
        elif wire == 1:
            val, i = int.from_bytes(buf[i:i + 8], "little"), i + 8
        elif wire == 2:
            n, i = varint(buf, i)
            val, i = buf[i:i + n], i + n
        elif wire == 5:
            val, i = int.from_bytes(buf[i:i + 4], "little"), i + 4
        else:
            raise ValueError(f"wire type {wire}")
        out.setdefault(field, []).append(val)
    return out


def usage_of(blob: bytes) -> dict | None:
    try:
        chat = pb(pb(blob)[1][0])
        stats = pb(chat[4][0])
    except Exception:
        return None

    def num(f: int) -> int:
        v = stats.get(f, [0])[0]
        return v if isinstance(v, int) else 0

    rid = stats.get(11, [b""])[0]
    return {"in": num(2), "out": num(3), "cw": num(4), "cr": num(5), "think": num(9),
            "rid": rid.decode("utf-8", "replace") if isinstance(rid, bytes) else str(rid)}


def needles() -> list[bytes]:
    forms = {str(ROOT), str(ROOT).replace("\\", "/"), str(ROOT).replace("\\", "\\\\")}
    out = []
    for f in forms:
        out += [f.lower().encode("utf-8"), f.lower().encode("utf-16-le")]
    return out


def mentions_project(con: sqlite3.Connection, keys: list[bytes]) -> bool:
    tables = [r[0] for r in con.execute("SELECT name FROM sqlite_master WHERE type='table'")]
    for t in tables:
        try:
            cols = [r[1] for r in con.execute(f'PRAGMA table_info("{t}")')]
            for row in con.execute(f'SELECT * FROM "{t}"'):
                for v in row:
                    if isinstance(v, str):
                        v = v.encode("utf-8")
                    if isinstance(v, (bytes, bytearray)):
                        low = bytes(v).lower()
                        if any(k in low for k in keys):
                            return True
        except sqlite3.Error:
            continue
    return False


def scan(path: Path, keys: list[bytes]) -> dict:
    tmp = Path(tempfile.mkdtemp()) / path.name
    shutil.copy2(path, tmp)
    for suffix in ("-wal", "-shm"):
        side = Path(str(path) + suffix)
        if side.exists():
            shutil.copy2(side, Path(str(tmp) + suffix))
    res = {"ours": False, "readable": False, "gens": 0, "in": 0, "cw": 0, "cr": 0, "out": 0, "think": 0}
    try:
        con = sqlite3.connect(f"file:{tmp}?mode=ro", uri=True)
        res["ours"] = mentions_project(con, keys)
        seen = set()
        for (blob,) in con.execute("SELECT data FROM gen_metadata"):
            if not isinstance(blob, (bytes, bytearray)):
                continue
            u = usage_of(bytes(blob))
            if u is None:
                continue
            res["readable"] = True
            if u["rid"] and u["rid"] in seen:
                continue
            seen.add(u["rid"])
            res["gens"] += 1
            for k in ("in", "cw", "cr", "out", "think"):
                res[k] += u[k]
        con.close()
    except sqlite3.Error as e:
        res["error"] = str(e)
    finally:
        shutil.rmtree(tmp.parent, ignore_errors=True)
    return res


def fmt(n: int) -> str:
    return f"{n:,}"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("label")
    ap.add_argument("--since", default="", help="build start of this build, ISO local time; older conversations are skipped")
    ap.add_argument("--five-hour", default="")
    ap.add_argument("--weekly", default="")
    ap.add_argument("--weekly-resets", default="")
    ap.add_argument("--credits", default="", help="balance of the sponsor tool (art or asset credits) at this snapshot")
    ap.add_argument("--credits-tool", default="Sponsor tool", help="name of that tool, for example Pixel Engine or Meshy")
    ap.add_argument("--pe-credits", default="", help="old alias: Pixel Engine balance")
    ap.add_argument("--note", default="")
    ap.add_argument("--api-prices", default="",
                    help="USD per million tokens as in,cache_write,cache_read,out (official price list of the builder model, read at build time)")
    a = ap.parse_args()
    since = parse_since(a.since)
    keys = needles()
    now = dt.datetime.now(dt.timezone.utc)
    rows = []
    sums = {"gens": 0, "in": 0, "cw": 0, "cr": 0, "out": 0, "think": 0}
    found_files = unreadable = 0
    for d in CONV_DIRS:
        if not d.exists():
            continue
        for f in sorted(d.glob("*.db"), key=lambda p: p.stat().st_mtime):
            st = f.stat()
            changed = dt.datetime.fromtimestamp(st.st_mtime, dt.timezone.utc)
            created = dt.datetime.fromtimestamp(st.st_ctime, dt.timezone.utc)
            if since and changed < since:
                continue
            found_files += 1
            r = scan(f, keys)
            if not r["ours"]:
                continue
            if not r["readable"]:
                unreadable += 1
            rows.append((f"{d.parent.name} {f.stem[:8]}", r, created, changed))
            for k in sums:
                sums[k] += r[k]
    lines = [f"\n## {a.label}", f"Snapshot at {now.strftime('%Y-%m-%d %H:%M')} UTC ({now.astimezone().strftime('%H:%M %z')} local)."
             + (f" Conversations counted from {a.since}." if a.since else " No --since given: every conversation of the project is counted."), ""]
    plan = []
    if a.five_hour:
        plan.append(f"five hour quota: {a.five_hour}% used")
    if a.weekly:
        plan.append(f"weekly quota: {a.weekly}% used" + (f", resets {a.weekly_resets}" if a.weekly_resets else ""))
    if plan:
        lines += ["Google AI plan in Antigravity, shared with every other session of the account: " + "; ".join(plan) + ".", ""]
    else:
        lines += ["PLAN LIMITS NOT READABLE by this tool and no reading given: stop before building and ask Marco for a screenshot of the Antigravity model selector, Five Hour and Weekly Limit Remaining, then run again with --five-hour and --weekly.", ""]
    if a.pe_credits and not a.credits:
        a.credits, a.credits_tool = a.pe_credits, "Pixel Engine"
    if a.credits:
        lines += [f"{a.credits_tool} balance at this snapshot: {a.credits} credits.", ""]
    if not rows:
        lines += [f"No Antigravity conversation of this project found ({found_files} conversation files changed since the start were checked). "
                  "Tokens not readable from disk for this snapshot: record Marco's quota readings instead.", ""]
    else:
        lines += ["| Conversation | Generations | Input | Cache write | Cache read | Output (thinking incl.) | Thinking | Created | Last change |",
                  "| :-- | --: | --: | --: | --: | --: | --: | :-- | :-- |"]
        for label, r, c, ch in rows:
            note = "" if r["readable"] else " (usage not readable)"
            lines.append(f"| {label}{note} | {fmt(r['gens'])} | {fmt(r['in'])} | {fmt(r['cw'])} | {fmt(r['cr'])} | {fmt(r['out'])} | {fmt(r['think'])} | "
                         f"{c.astimezone().strftime('%Y-%m-%d %H:%M')} | {ch.astimezone().strftime('%Y-%m-%d %H:%M')} |")
        lines.append(f"| **All conversations** | {fmt(sums['gens'])} | {fmt(sums['in'])} | {fmt(sums['cw'])} | {fmt(sums['cr'])} | {fmt(sums['out'])} | {fmt(sums['think'])} | | |")
        if unreadable:
            lines += ["", f"{unreadable} conversation(s) of this project had no readable usage data: their tokens are not in the totals."]
    if a.api_prices and rows:
        pin, pcw, pcr, pout = (float(x) for x in a.api_prices.split(","))
        usd = (sums["in"] * pin + sums["cw"] * pcw + sums["cr"] * pcr + sums["out"] * pout) / 1_000_000
        lines += ["", f"API pricing equivalent of the tokens above at {a.api_prices} USD per million: {usd:,.2f} USD. "
                  "Not what was paid: the plan is a flat subscription shared by every project of the user."]
    if a.note:
        lines += ["", a.note]
    block = "\n".join(lines) + "\n"
    log = ROOT / "docs" / "records" / "USAGE_LOG.md"
    log.parent.mkdir(parents=True, exist_ok=True)
    if not log.exists():
        log.write_text(
            "# Usage log\n\nHow much of the plan this build uses, measured, in the order that matters.\n\n"
            "1. Sponsor tool credits: measured per call in `CREDITS_LEDGER.md` (the real, attributable cost of the art or assets).\n"
            "2. Plan quota: Marco's readings of the Antigravity quota bars, shared with every other session of this Google account,\n"
            "   so a percentage difference between two snapshots is an upper bound for this build.\n"
            "3. Exact tokens per conversation, read from the Antigravity databases by `tools/usage_snapshot.py`: the part attributable\n"
            "   to this build, when the data is readable.\n\n"
            "The flat plan fee is not a project cost and no API list price is quoted here as one.\n",
            encoding="utf-8",
        )
    with log.open("a", encoding="utf-8") as f:
        f.write(block)
    print(block)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
