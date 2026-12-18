#!/usr/bin/env python3
"""Write the tile status for a journey summary: who it is and when it was taken.

Hearth's dashboard shows the summary line of {"state", "summary", "values"}.
"""

import base64
import datetime
import json
import os
import sys


def header(summary):
    """H|1|name|realm|race|class|faction|level|exportedAt|... from RSJ1.<base64url>."""
    payload = summary.strip().removeprefix("RSJ1.")[:400]
    payload = payload[: len(payload) // 4 * 4]
    text = base64.urlsafe_b64decode(payload).decode("utf-8", "ignore")
    return text.split("\n", 1)[0].split("|")


def status(summary):
    fields = header(summary)
    if len(fields) < 9 or not fields[8].isdigit():
        return {"state": "warn", "summary": "Summary has no character header", "values": []}
    taken = datetime.datetime.fromtimestamp(int(fields[8])).strftime("%b %-d %H:%M")
    line = "%s · level %s · %s" % (fields[2], fields[7], taken)
    return {"state": "ok", "summary": line,
            "values": [{"label": "Character", "value": fields[2]},
                       {"label": "Level", "value": fields[7]},
                       {"label": "Exported", "value": taken}]}


def main(summary_path, status_path):
    with open(summary_path) as fh:
        doc = status(fh.read())
    with open(status_path + ".tmp", "w") as fh:
        json.dump(doc, fh)
    os.chmod(status_path + ".tmp", 0o644)
    os.replace(status_path + ".tmp", status_path)


if __name__ == "__main__":
    main(*sys.argv[1:3])
