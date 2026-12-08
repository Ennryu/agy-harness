#!/usr/bin/env python3
"""Hard workflow gates for agy-harness (fe-gate, size-gate, verify-gate).

Reads AGY hook JSON payload from stdin and emits hook decision JSON on stdout.
Designed to stay fast (<30ms) and fail-open on unexpected input.
"""

import json
import os
import re
import sys

FE_EXTS = {
    ".tsx", ".jsx", ".vue", ".svelte", ".html", ".htm",
    ".css", ".scss", ".sass", ".less", ".astro",
}
DOC_EXTS = {".md", ".mdx", ".txt", ".rst"}

EDIT_TOOLS = {
    "edit_file",
    "write_file",
    "replace_file_content",
    "multi_replace_file_content",
    "write_to_file",
}
VERIFY_TOOLS = {"run_command"}

SIZE_GATE_MAX_FILES = 3
SIZE_GATE_MAX_REPEATS = 3

BYPASS_RE = re.compile(
    r"(\bquick\b|\bponytail\b|\bskip[- ]?gate\b|\bno[- ]?gauntlet\b|แก้ด่วน)",
    re.IGNORECASE,
)


def is_edit_tool(name: str) -> bool:
    return name in EDIT_TOOLS or "apply_edits" in name


def is_verify_tool(name: str) -> bool:
    return name in VERIFY_TOOLS or "run_checks" in name


def unquote(val) -> str:
    if not isinstance(val, str):
        return ""
    s = val.strip()
    if len(s) >= 2 and s[0] == '"' and s[-1] == '"':
        try:
            decoded = json.loads(s)
            if isinstance(decoded, str):
                return decoded
        except Exception:
            pass
    return s


def norm_path(path: str, cwd: str = "") -> str:
    p = unquote(path)
    if not p:
        return ""
    if cwd and not os.path.isabs(p):
        p = os.path.join(cwd, p)
    return os.path.normpath(p)


def extract_paths(tool_name: str, args, cwd: str = "") -> list[str]:
    if not isinstance(args, dict):
        return []
    base = norm_path(args.get("cwd", ""), cwd) or cwd
    paths = []
    for key in ("Path", "TargetFile", "path"):
        if key in args:
            p = norm_path(args[key], base)
            if p:
                paths.append(p)
    edits = args.get("edits")
    if isinstance(edits, str):
        try:
            edits = json.loads(edits)
        except Exception:
            edits = None
    if isinstance(edits, list):
        for item in edits:
            if isinstance(item, dict) and item.get("path"):
                p = norm_path(item["path"], base)
                if p:
                    paths.append(p)
    return paths


def has_apply_verify(tool_name: str, args) -> bool:
    if "apply_edits" not in tool_name or not isinstance(args, dict):
        return False
    return bool(unquote(args.get("verify", "")))


def is_fe_file(path: str) -> bool:
    return os.path.splitext(path)[1].lower() in FE_EXTS


def is_doc_file(path: str) -> bool:
    return os.path.splitext(path)[1].lower() in DOC_EXTS


def is_size_gate_exempt(path: str) -> bool:
    norm = path.replace("\\", "/")
    if "/.worktrees/" in norm or norm.startswith(".worktrees/"):
        return True
    if "/.gemini/" in norm or "/docs/specs/" in norm or "/docs/reviews/" in norm:
        return True
    return False


def scan_transcript(transcript_path: str, cwd: str) -> dict:
    info = {
        "has_fe_skill": False,
        "has_gauntlet": False,
        "edited_files": set(),
        "edit_counts": {},
        "last_turn_code_edits": [],
        "last_turn_edit_idx": -1,
        "last_turn_verify_idx": -1,
    }
    if not transcript_path or not os.path.isfile(transcript_path):
        return info

    try:
        with open(transcript_path, "r", encoding="utf-8", errors="replace") as f:
            lines = f.readlines()
    except OSError:
        return info

    last_user_idx = -1
    entries = []
    for idx, line in enumerate(lines):
        line = line.strip()
        if not line:
            continue
        try:
            obj = json.loads(line)
        except Exception:
            continue
        if not isinstance(obj, dict):
            continue
        entries.append((idx, obj))
        if obj.get("type") == "USER_INPUT":
            last_user_idx = idx

    for idx, obj in entries:
        t = obj.get("type")
        if t == "USER_INPUT":
            content = str(obj.get("content", ""))
            if "/impeccable" in content or "/modern-web-guidance" in content:
                info["has_fe_skill"] = True
            if "/gauntlet" in content:
                info["has_gauntlet"] = True
            continue

        if t != "PLANNER_RESPONSE":
            continue
        tool_calls = obj.get("tool_calls")
        if not isinstance(tool_calls, list):
            continue

        in_last_turn = idx > last_user_idx
        for tc in tool_calls:
            if not isinstance(tc, dict):
                continue
            name = str(tc.get("name", ""))
            args = tc.get("args") or {}

            if name == "read_file":
                raw_path = unquote(args.get("Path", "")) if isinstance(args, dict) else ""
                if "modern-web-guidance" in raw_path or "impeccable" in raw_path:
                    info["has_fe_skill"] = True
                if "gauntlet" in raw_path:
                    info["has_gauntlet"] = True

            elif is_edit_tool(name):
                paths = extract_paths(name, args, cwd)
                for p in paths:
                    if not is_size_gate_exempt(p):
                        info["edited_files"].add(p)
                        info["edit_counts"][p] = info["edit_counts"].get(p, 0) + 1
                    if in_last_turn and not is_doc_file(p):
                        info["last_turn_edit_idx"] = idx
                        if p not in info["last_turn_code_edits"]:
                            info["last_turn_code_edits"].append(p)
                if in_last_turn and has_apply_verify(name, args):
                    info["last_turn_verify_idx"] = idx

            elif is_verify_tool(name):
                if in_last_turn:
                    info["last_turn_verify_idx"] = idx

    return info


def handle_pre_tool_use(payload: dict) -> dict:
    tc = payload.get("toolCall") or {}
    name = str(tc.get("name", ""))
    args = tc.get("args") or {}
    cwd = str(payload.get("cwd", ""))
    last_input = str(payload.get("lastUserInput", ""))

    if not is_edit_tool(name):
        return {"decision": "allow"}

    targets = extract_paths(name, args, cwd)
    if not targets:
        return {"decision": "allow"}

    tx = scan_transcript(str(payload.get("transcriptPath", "")), cwd)
    skip_all = bool(re.search(r"\bskip[- ]?gate\b", last_input, re.IGNORECASE))

    # Gate 1: fe-gate (enforce modern-web-guidance / impeccable before editing FE files)
    if not skip_all:
        fe_targets = [os.path.basename(p) for p in targets if is_fe_file(p)]
        if fe_targets and not tx["has_fe_skill"]:
            return {
                "decision": "deny",
                "reason": (
                    f"[fe-gate] Editing UI/FE file(s) ({', '.join(fe_targets)}) without reading "
                    "modern-web-guidance or impeccable SKILL.md first. Read the relevant SKILL.md, then retry."
                ),
            }

    # Gate 2: size-gate (enforce gauntlet when >=3 files or >=3 edits to same file outside .worktrees/)
    if not tx["has_gauntlet"] and not BYPASS_RE.search(last_input):
        scoped_targets = [p for p in targets if not is_size_gate_exempt(p)]
        if scoped_targets:
            projected_files = tx["edited_files"] | set(scoped_targets)
            repeated = [
                os.path.basename(p)
                for p in scoped_targets
                if tx["edit_counts"].get(p, 0) + 1 >= SIZE_GATE_MAX_REPEATS
            ]
            if len(projected_files) >= SIZE_GATE_MAX_FILES or repeated:
                detail = (
                    f"repeated edits ({', '.join(repeated)} x{SIZE_GATE_MAX_REPEATS})"
                    if repeated
                    else f"{len(projected_files)} files touched"
                )
                return {
                    "decision": "deny",
                    "reason": (
                        f"[size-gate] {detail} outside .worktrees/ without gauntlet. "
                        "Read /home/watcharapol/.agents/skills/gauntlet/SKILL.md and follow the gauntlet workflow "
                        "(or ask the user to reply 'quick' / 'ponytail' to bypass)."
                    ),
                }

    return {"decision": "allow"}


def handle_stop(payload: dict) -> dict:
    if payload.get("terminationReason") != "NO_TOOL_CALL":
        return {}
    if payload.get("continuationActive"):
        return {}

    cwd = str(payload.get("cwd", ""))
    tx = scan_transcript(str(payload.get("transcriptPath", "")), cwd)
    if tx["last_turn_edit_idx"] > tx["last_turn_verify_idx"] and tx["last_turn_code_edits"]:
        names = ", ".join(os.path.basename(p) for p in tx["last_turn_code_edits"][:4])
        return {
            "decision": "continue",
            "reason": (
                f"[verify-gate] You edited code file(s) ({names}) without running a verification check "
                "(test, typecheck, lint, or smoke test) after the last edit. Run a targeted check before finishing."
            ),
        }
    return {}


def main() -> None:
    try:
        raw = sys.stdin.read().strip()
        payload = json.loads(raw) if raw else {}
        if not isinstance(payload, dict):
            payload = {}
    except Exception:
        payload = {}

    event = payload.get("hookEventName", "")
    if event == "PreToolUse":
        out = handle_pre_tool_use(payload)
    elif event == "Stop":
        out = handle_stop(payload)
    else:
        out = {}

    print(json.dumps(out))


if __name__ == "__main__":
    main()
