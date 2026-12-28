#!/usr/bin/env python3
"""Checks that every Archive quotation appears word for word on the cited page.

The books are not part of this repository. Extract each with `pdftotext` to
<dir>/<VOL>.txt (PW1, PW2, PW3, ADR, MLF_I .. MLF_IV), then run:
    python3 -I tools/verify_quotes.py <dir>
"""
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def flat(s):
    return re.sub(r"\s+", " ", s).strip()


def main(folder):
    bad = 0
    pages = {}
    codex = json.load(open(os.path.join(ROOT, "resources", "quests", "codex.json"), encoding="utf-8"))
    for entry in codex:
        for q in entry["quotes"]:
            vol = q["vol"]
            if vol not in pages:
                pages[vol] = open(os.path.join(folder, vol + ".txt"), encoding="utf-8").read().split("\f")
            book = pages[vol]
            want = flat(q["t"])
            # A passage may run over the page break, so look at the cited page and the next.
            here = flat(" ".join(book[q["p"] - 1:q["p"] + 1]))
            if want not in here:
                found = [i + 1 for i in range(len(book)) if want in flat(" ".join(book[i:i + 2]))]
                print(f"BAD  {entry['id']}: {vol} p{q['p']} : {want[:60]!r}  found on {found[:4]}")
                bad += 1
    recordings = json.load(open(os.path.join(ROOT, "resources", "quests", "recordings.json"), encoding="utf-8"))
    for rec in recordings:
        codex.append({"id": rec["id"], "quotes": [dict(t=line["t"], p=line["p"], vol=rec["vol"]) for line in rec["lines"]]})
    for entry in codex[-len(recordings):]:
        for q in entry["quotes"]:
            vol = q["vol"]
            if vol not in pages:
                pages[vol] = open(os.path.join(folder, vol + ".txt"), encoding="utf-8").read().split("\f")
            if flat(q["t"]) not in flat(" ".join(pages[vol][q["p"] - 1:q["p"] + 1])):
                found = [i + 1 for i in range(len(pages[vol])) if flat(q["t"]) in flat(" ".join(pages[vol][i:i + 2]))]
                print(f"BAD  {entry['id']}: {vol} p{q['p']} : {q['t'][:60]!r}  found on {found[:4]}")
                bad += 1
    total = sum(len(e["quotes"]) for e in codex)
    print(f"{total - bad}/{total} quotations verified")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
