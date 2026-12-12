"""Inject Godot's canonical campaign into the chat editor fragment."""
import json
import sys
from pathlib import Path


def main():
    campaign, output = map(Path, sys.argv[1:])
    template = Path(__file__).with_name("level-editor.html.in").read_text()
    data = json.dumps(json.loads(campaign.read_text()), separators=(",", ":"), ensure_ascii=True)
    output.write_text(template.replace("__CAMPAIGN__", data.replace("<", r"\u003c")))


if __name__ == "__main__":
    main()
