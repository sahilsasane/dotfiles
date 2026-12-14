"""Read one Claude Code transcript from Atuin for the lifetime of a Rex split."""

import json
import os
import re
import signal
import subprocess
import sys
import tempfile
from collections import Counter
from datetime import datetime
from pathlib import Path
from uuid import UUID


def threads(*args):
    output = subprocess.check_output(
        ["atuin", "threads", *args, "--style", "json"],
        stdin=subprocess.DEVNULL, stderr=subprocess.PIPE, timeout=15,
    )
    return json.loads(output)


def load(session_id):
    doc = threads("show", session_id)
    session = doc["session"]
    if session["harness"] != "claude-code" or session["session_id"] != session_id:
        raise ValueError("Unexpected Atuin session")
    return doc


def stamp(timestamp):
    return datetime.fromisoformat(timestamp.replace("Z", "+00:00")).astimezone().strftime("%b %d · %H:%M")


def fenced(text):
    # Tool output frequently contains Markdown, including nested code blocks.
    longest = max((len(run) for run in re.findall(r"`+", text)), default=0)
    fence = "`" * max(3, longest + 1)
    return f"{fence}\n{text}\n{fence}"


def tool_page(calls, results):
    lines = ["# Claude Code tools", "[Back to conversation](session.md)"]
    counts = Counter()
    failures = 0
    for call in calls:
        name = re.sub(r"[^\w.:-]", "", call["name"]) or "Tool"
        counts[name] += 1
        lines.extend([f"## {name}", fenced(call["input"])])
        result = results.get(call["id"])
        if result:
            failed = result.get("is_error", False)
            failures += int(failed)
            lines.extend(["**Error**" if failed else "**Result**", fenced(result["content"])])
        else:
            lines.append("_No result recorded yet._")
    summary = ", ".join(f"{name} ×{n}" if n > 1 else name for name, n in counts.items())
    if failures:
        summary += f" · {failures} failed"
    return summary, "\n\n".join(lines)


def render(messages):
    results = {
        part["tool_use_id"]: part
        for message in messages for part in message["content"]
        if part["type"] == "tool_result"
    }
    lines = ["# Claude Code"]
    calls = []
    group = 0

    def flush_tools():
        nonlocal group
        group += 1
        filename = f"tools-{group}.md"
        summary, content = tool_page(calls, results)
        lines.append(f"[{summary}]({filename})")
        calls.clear()
        return filename, content

    for message in messages:
        role = message["role"]
        if role not in ("user", "assistant"):
            continue
        for part in message["content"]:
            if part["type"] == "tool_call":
                calls.append(part)
            elif part["type"] == "text" and part["text"].strip():
                if calls:
                    yield flush_tools()
                speaker = "You" if role == "user" else "Claude"
                lines.extend([f"## {speaker} · {stamp(message['timestamp'])}", part["text"]])
    if calls:
        yield flush_tools()
    yield "session.md", "\n\n".join(lines) + "\n"


def publish(folder, doc, previous):
    # Replace changed files atomically. md-viewer watches session.md for updates.
    for name, content in render(doc["messages"]):
        if previous.get(name) == hash(content):
            continue
        temp = folder / (name + ".tmp")
        temp.write_text(content, encoding="utf-8")
        temp.replace(folder / name)
        previous[name] = hash(content)
    return doc["session"]


def follow(folder, session_id):
    previous = {}
    session = publish(folder, load(session_id), previous)
    viewer = subprocess.Popen(["md-viewer", "view", str(folder / "session.md")])
    try:
        while True:
            try:
                return viewer.wait(timeout=4)
            except subprocess.TimeoutExpired:
                pass
            # Poll lightweight metadata. Only fetch the transcript on a change.
            try:
                recent = threads("list", "--since", session["updated_at"], "--limit", "32")
                for row in recent:
                    if row["atuin_id"] == session["atuin_id"] and row != session:
                        session = publish(folder, load(session_id), previous)
                        break
            except (subprocess.SubprocessError, ValueError):
                continue  # Keep the last good snapshot during a capture outage.
    finally:
        if viewer.poll() is None:
            viewer.terminate()
            viewer.wait()


def stop(signum, frame):
    raise SystemExit(128 + signum)


if __name__ == "__main__":
    os.umask(0o077)
    signal.signal(signal.SIGHUP, stop)
    signal.signal(signal.SIGTERM, stop)
    try:
        with tempfile.TemporaryDirectory(prefix="rex-claude-") as directory:
            sys.exit(follow(Path(directory), str(UUID(sys.argv[1]))))
    except FileNotFoundError as exc:
        sys.exit(f"Claude reader could not find {exc.filename}")
    except (subprocess.SubprocessError, ValueError, KeyError):
        sys.exit("Could not read this Claude Code session from Atuin. Try Browse Agent Sessions.")
