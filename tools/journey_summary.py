#!/usr/bin/env python3
"""Print a character's journey summary from Rosetta SavedVariables."""

import argparse
import base64
from pathlib import Path

if __package__:
    from .sv_to_json import Parser
else:
    from sv_to_json import Parser


def exported_at(summary: str) -> int:
    """The export time in a summary's header line, H|1|name|realm|race|class|faction|level|exportedAt|..."""
    payload = summary.removeprefix("RSJ1.")[:400]
    payload = payload[: len(payload) // 4 * 4]
    header = base64.urlsafe_b64decode(payload).decode("utf-8", "ignore").split("\n", 1)[0]
    fields = header.split("|")
    return int(fields[8]) if len(fields) > 8 and fields[8].isdigit() else 0


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("path", type=Path, help="path to the account Rosetta.lua")
    cli.add_argument("character", nargs="?", help="character key or name prefix, e.g. Lancet")
    cli.add_argument("--latest", action="store_true", help="the most recently exported character")
    args = cli.parse_args()

    if args.latest == bool(args.character):
        cli.error("give either a character key or name prefix, or --latest")

    try:
        data = Parser(args.path.read_bytes()).file()
    except (OSError, ValueError, IndexError, KeyError) as exc:
        raise SystemExit(f"Could not read {args.path}: {exc}") from None

    db = data.get("RosettaDB")
    characters = db.get("characters") if isinstance(db, dict) else None
    if not isinstance(characters, dict):
        raise SystemExit(f"No RosettaDB.characters table found in {args.path}.")

    if args.latest:
        summaries = [(exported_at(record["summary"]), key) for key, record in characters.items()
                     if isinstance(record, dict) and isinstance(record.get("summary"), str)
                     and record["summary"].startswith("RSJ1.")]
        if not summaries:
            raise SystemExit(f"No character in {args.path} has a summary yet.")
        print(characters[max(summaries)[1]]["summary"])
        return

    key = args.character
    if key not in characters:
        prefix = key.casefold()
        matches = sorted(
            candidate for candidate in characters
            if candidate.partition("-")[0].casefold().startswith(prefix)
        )
        if not matches:
            raise SystemExit(f"No character matches {key!r} in {args.path}.")
        if len(matches) > 1:
            raise SystemExit(f"Multiple characters match {key!r}. Use a full key: {', '.join(matches)}")
        key = matches[0]

    record = characters[key]
    summary = record.get("summary") if isinstance(record, dict) else None
    if not isinstance(summary, str) or not summary:
        raise SystemExit(f"No summary for {key}. Rosetta 1.4.0 writes it at logout or /reload.")
    print(summary)


if __name__ == "__main__":
    main()
