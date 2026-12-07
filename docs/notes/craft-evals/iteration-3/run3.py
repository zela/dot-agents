"""One configuration-run of the iteration-2 craft evals, for the measurement in docs/notes/craft-measure-2026-12.md.

Usage:
  python3 -I run3.py <workspace> setup
  python3 -I run3.py <workspace> without_skill|with_skill|with_skill_nocleanup <run-number> [workers]

with_skill_nocleanup turns the deployed craft off and installs a project copy of the repo craft without the Cleanup pass.

The workspace layout is the one grade2.py and assemble2.py read, so both grade these runs unchanged:
<workspace>/iteration-2/eval-<id>-<name>/<config>/run-<n>/outputs/{project,response.md}.
"""
import json
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ITER2 = HERE.parent / "iteration-2"
MODEL = "claude-opus-5-5"
TIMEOUT = 1200
# The whole measurement must stay under 20 USD: 6 runs at this cap fit after both baselines (3.09 USD).
BUDGET_USD = "2.5"
TOOLS = ["Read", "Glob", "Grep", "Edit", "Write", "Bash", "Skill"]
# Executed 2026-12-07: this override removes craft from a headless run's skill listing.
CRAFT_OFF = json.dumps({"skillOverrides": {"craft": "off"}})
GIT_ID = ["-c", "user.name=eval", "-c", "user.email=eval@localhost"]
CONFIGS = ("without_skill", "with_skill", "with_skill_nocleanup")
CRAFT = Path.home() / "dot-agents/custom-skills/craft"
# Executed 2026-12-07: a user-level skill shadows a project skill of the same name, so the trimmed copy needs its own.
TRIMMED = "craft-nocleanup"
TRIM_EDITS = [
    ("name: craft\n", f"name: {TRIMMED}\n"),
    (", a simplify pass, CRAP", ", CRAP"),
]
CLEANUP_BULLET = "- **Cleanup pass.**"


def install_trimmed_craft(proj: Path) -> None:
    dest = proj / ".claude" / "skills" / TRIMMED
    shutil.copytree(CRAFT, dest)
    skill = dest / "SKILL.md"
    text = skill.read_text()
    for old, new in TRIM_EDITS:
        if text.count(old) != 1:
            sys.exit(f"craft SKILL.md changed: {old!r} is not there exactly once")
        text = text.replace(old, new)
    lines = text.splitlines(keepends=True)
    kept = [l for l in lines if not l.startswith(CLEANUP_BULLET)]
    if len(lines) - len(kept) != 1:
        sys.exit("craft SKILL.md changed: the cleanup pass bullet is not there exactly once")
    skill.write_text("".join(kept))
    # The blind grader reads diff.patch, so the skill copy must stay out of it.
    with open(proj / ".git" / "info" / "exclude", "a") as f:
        f.write(".claude/\n")


def git(args: list[str], cwd: Path) -> str:
    return subprocess.run(["git", *GIT_ID, *args], cwd=cwd, capture_output=True, text=True, check=True).stdout.strip()


def setup(w: Path) -> None:
    deps = w / "deps"
    deps.mkdir(parents=True, exist_ok=True)
    shutil.copy(ITER2 / "deps-package.json", deps / "package.json")
    subprocess.run(["npm", "install", "--no-audit", "--no-fund"], cwd=deps, check=True)
    for name in ("hidden2", "fixtures2"):
        if not (w / name).exists():
            shutil.copytree(ITER2 / name, w / name)
    shutil.copy(ITER2 / "evals2.json", w / "evals2.json")


def prepare(w: Path, ev: dict, cfg: str, n: int) -> Path:
    run = w / "iteration-2" / f"eval-{ev['id']}-{ev['name']}" / cfg / f"run-{n}"
    if run.exists():
        sys.exit(f"{run} exists; pick another run number")
    proj = run / "outputs" / "project"
    shutil.copytree(w / "fixtures2" / ev["fixture"], proj)
    (proj / "node_modules").symlink_to(w / "deps" / "node_modules")
    git(["init", "-q"], proj)
    git(["add", "-A"], proj)
    git(["commit", "-qm", "base"], proj)
    if cfg == "with_skill_nocleanup":
        install_trimmed_craft(proj)
    meta = {"eval_id": ev["id"], "eval_name": ev["name"], "prompt": ev["prompt"], "config": cfg, "run": n}
    (run / "eval_metadata.json").write_text(json.dumps(meta, indent=2))
    return run


def execute(run: Path, prompt: str, cfg: str) -> dict:
    proj = run / "outputs" / "project"
    base = git(["rev-parse", "HEAD"], proj)
    cmd = ["claude", "-p", prompt, "--model", MODEL, "--output-format", "stream-json", "--verbose",
           "--no-session-persistence", "--max-budget-usd", BUDGET_USD, "--allowedTools", *TOOLS]
    if cfg != "with_skill":
        cmd += ["--settings", CRAFT_OFF]
    env = {k: v for k, v in os.environ.items() if k != "CLAUDECODE"}
    # crapper and dryer live here; craft's check-changed.sh needs them on PATH.
    env["PATH"] = env["PATH"] + ":" + str(Path.home() / ".local/bin")
    start, tools, final = time.time(), [], {}
    with open(run / "transcript.jsonl", "w") as log:
        proc = subprocess.Popen(cmd, cwd=proj, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                stderr=subprocess.DEVNULL, text=True)
        try:
            for line in proc.stdout:
                log.write(line)
                if time.time() - start > TIMEOUT:
                    final = {"subtype": "timeout"}
                    break
                try:
                    event = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if event.get("type") == "assistant":
                    for c in event["message"].get("content", []):
                        if c.get("type") == "tool_use":
                            name = c["name"]
                            tools.append(f"Skill({c['input'].get('skill', '')})" if name == "Skill" else name)
                elif event.get("type") == "result":
                    final = event
        finally:
            if proc.poll() is None:
                proc.kill()
            proc.wait()
    (run / "outputs" / "response.md").write_text(final.get("result", ""))
    timing = {
        "seconds": round(time.time() - start, 1),
        "subtype": final.get("subtype"),
        "num_turns": final.get("num_turns"),
        "total_cost_usd": final.get("total_cost_usd"),
        "usage": final.get("usage"),
        "craft_invoked": any(t.startswith("Skill(") and "craft" in t for t in tools),
        "tool_calls": len(tools),
        # grade2.py diffs the index against HEAD, so a commit by the agent would hide its changes.
        "agent_committed": git(["rev-parse", "HEAD"], proj) != base,
    }
    (run / "timing.json").write_text(json.dumps(timing, indent=2))
    return {"run": str(run.relative_to(run.parents[3])), **{k: timing[k] for k in ("seconds", "subtype", "total_cost_usd", "craft_invoked", "agent_committed")}}


def main() -> None:
    w = Path(sys.argv[1]).resolve()
    if sys.argv[2] == "setup":
        setup(w)
        return
    cfg, n = sys.argv[2], int(sys.argv[3])
    workers = int(sys.argv[4]) if len(sys.argv) > 4 else 3
    if cfg not in CONFIGS:
        sys.exit("config must be one of " + ", ".join(CONFIGS))
    evals = json.loads((w / "evals2.json").read_text())["evals"]
    runs = [(prepare(w, ev, cfg, n), ev["prompt"]) for ev in evals]
    version = subprocess.run(["claude", "--version"], capture_output=True, text=True, check=True).stdout.strip()
    with ThreadPoolExecutor(workers) as pool:
        results = list(pool.map(lambda r: execute(r[0], r[1], cfg), runs))
    summary = {"claude": version, "model": MODEL, "config": cfg, "run": n, "results": results}
    (w / f"run3-{cfg}-{n}.json").write_text(json.dumps(summary, indent=2))
    print(json.dumps(summary, indent=2))


main()
