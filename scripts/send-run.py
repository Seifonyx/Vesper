"""Sends a test run to the phone: puts it in Seifonyx/Vesper-tests as next-run.json (App/TestRunner/TestChannel.m).

    python scripts/send-run.py run.json            # needs the build in version.txt
    python scripts/send-run.py run.json 0.62.0.4   # needs that build

The run is marked "needs": <build>, so the phone leaves it on GitHub until it has that build (or a later one) and
never runs it on an older one. A run already waiting there is replaced. Needs gh, signed in.
"""
import base64
import json
import os
import subprocess
import sys

REPO = "Seifonyx/Vesper-tests"
FILE = "next-run.json"


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    with open(sys.argv[1], encoding="utf-8") as f:
        run = json.load(f)
    if len(sys.argv) > 2:
        needs = sys.argv[2]
    else:
        here = os.path.dirname(os.path.abspath(__file__))
        with open(os.path.join(here, "..", "version.txt"), encoding="utf-8") as f:
            needs = f.read().strip()
    run["needs"] = needs
    content = base64.b64encode(json.dumps(run, indent=1, ensure_ascii=False).encode("utf-8")).decode("ascii")
    args = ["gh", "api", "-X", "PUT", f"repos/{REPO}/contents/{FILE}", "-f", f"message=run {run.get('id', '?')} for {needs}",
            "-f", f"content={content}"]
    waiting = subprocess.run(["gh", "api", f"repos/{REPO}/contents/{FILE}", "--jq", ".sha"], capture_output=True, text=True)
    if waiting.returncode == 0 and waiting.stdout.strip():
        args += ["-f", f"sha={waiting.stdout.strip()}"]
        print(f"replacing the run waiting there")
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL)
    print(f"sent {run.get('id', '?')}: the phone runs it once it has {needs} or later")


if __name__ == "__main__":
    main()
