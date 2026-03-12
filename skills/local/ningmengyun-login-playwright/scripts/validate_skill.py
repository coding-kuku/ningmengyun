#!/usr/bin/env python3
import re
import sys
from pathlib import Path


def die(message: str) -> None:
    print(f"ERROR: {message}", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    skill_dir = Path(__file__).resolve().parents[1]
    skill_md = skill_dir / "SKILL.md"
    if not skill_md.exists():
        die(f"Missing {skill_md}")

    text = skill_md.read_text(encoding="utf-8", errors="strict")
    match = re.match(r"^---\n(?P<fm>[\s\S]*?)\n---\n", text)
    if not match:
        die("SKILL.md missing YAML frontmatter fenced by ---")

    fm = match.group("fm")
    fields: dict[str, str] = {}
    for raw_line in fm.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if ":" not in line:
            die(f"Frontmatter line missing ':': {raw_line!r}")
        key, value = line.split(":", 1)
        fields[key.strip()] = value.strip().strip('"').strip("'")

    for required in ("name", "description"):
        if required not in fields or not fields[required]:
            die(f"Frontmatter missing required field: {required}")

    folder_name = skill_dir.name
    if fields["name"] != folder_name:
        die(f"Frontmatter name {fields['name']!r} does not match folder {folder_name!r}")

    if "TODO" in text:
        die("SKILL.md still contains 'TODO' placeholders")

    print("OK: basic skill validation passed")


if __name__ == "__main__":
    main()

