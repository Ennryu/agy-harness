#!/usr/bin/env python3
"""Antigravity CLI statusline widget showing model, context %, and live quota."""

from datetime import datetime, timezone
import json
import os
import subprocess
import sys
import time

CACHE_DIR = os.path.join(
    os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache"),
    "agy-statusline",
)
CACHE_PATH = os.path.join(CACHE_DIR, "usage.json")
LOCK_PATH = os.path.join(CACHE_DIR, "usage.lock")
CACHE_TTL_SEC = 60
LOCK_TTL_SEC = 15

RESET = "\033[0m"
DIM = "\033[2m"
BOLD = "\033[1m"
CYAN = "\033[36m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
RED = "\033[31m"


def pct_color(pct: float, invert: bool = False) -> str:
    if invert:
        return RED if pct >= 80 else YELLOW if pct >= 60 else GREEN
    return RED if pct < 20 else YELLOW if pct < 50 else GREEN


def mini_bar(pct: float, width: int = 5, invert: bool = False) -> str:
    clamped = max(0.0, min(100.0, pct))
    filled = round(clamped / 100.0 * width)
    c = pct_color(clamped, invert=invert)
    return f"{c}{'▰' * filled}{DIM}{'▱' * (width - filled)}{RESET}"


def fmt_remaining_time(iso_str: str) -> str:
    if not iso_str or iso_str.startswith("1970-"):
        return ""
    try:
        dt = datetime.fromisoformat(iso_str.replace("Z", "+00:00"))
        secs = int((dt - datetime.now(timezone.utc)).total_seconds())
        if secs <= 0:
            return ""
        days, rem = divmod(secs, 86400)
        hours, rem = divmod(rem, 3600)
        mins = rem // 60
        if days > 0:
            return f"{days}d{hours}h"
        if hours > 0:
            return f"{hours}h{mins}m"
        return f"{max(1, mins)}m"
    except ValueError:
        return ""


def to_float(val) -> float | None:
    if isinstance(val, bool) or val is None:
        return None
    try:
        return float(val)
    except (TypeError, ValueError):
        return None


def ensure_cache_dir() -> None:
    os.makedirs(CACHE_DIR, mode=0o700, exist_ok=True)


def refresh_cache_now() -> None:
    tmp = f"{CACHE_PATH}.{os.getpid()}.tmp"
    try:
        ensure_cache_dir()
        res = subprocess.run(
            ["agy", "usage", "--json"],
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            json.loads(res.stdout)  # validate before writing
            with open(tmp, "w", encoding="utf-8") as f:
                f.write(res.stdout)
            os.replace(tmp, CACHE_PATH)
    except Exception:
        try:
            os.remove(tmp)
        except OSError:
            pass
    finally:
        try:
            os.remove(LOCK_PATH)
        except OSError:
            pass


def trigger_background_refresh() -> None:
    now = time.time()
    acquired = False
    try:
        ensure_cache_dir()
        try:
            if now - os.path.getmtime(LOCK_PATH) >= LOCK_TTL_SEC:
                os.remove(LOCK_PATH)
        except OSError:
            pass
        try:
            fd = os.open(LOCK_PATH, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
        except FileExistsError:
            return
        acquired = True
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(str(os.getpid()))
        subprocess.Popen(
            [sys.executable, os.path.abspath(__file__), "--refresh"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except Exception:
        if acquired:
            try:
                os.remove(LOCK_PATH)
            except OSError:
                pass


def load_usage() -> dict | None:
    now = time.time()
    stale = True
    data = None
    try:
        mtime = os.path.getmtime(CACHE_PATH)
        stale = (now - mtime) >= CACHE_TTL_SEC
        with open(CACHE_PATH, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        pass
    if stale:
        trigger_background_refresh()
    return data


def fmt_group(group: dict, label: str, show_bar: bool = False) -> str:
    buckets = {b.get("window"): b for b in group.get("buckets", [])}
    parts = []
    for win, tag in (("5h", "5h"), ("weekly", "W")):
        b = buckets.get(win)
        if not b:
            continue
        frac = to_float(b.get("remaining_fraction"))
        if frac is None:
            continue
        pct = round(frac * 100)
        c = pct_color(pct)
        bar = f"{mini_bar(pct)} " if (show_bar and win == "5h") else ""
        t = fmt_remaining_time(b.get("reset_time", "")) if win == "5h" else ""
        suffix = f" {DIM}◷{t}{RESET}" if t else ""
        parts.append(f"{DIM}{tag}{RESET} {bar}{c}{pct}%{RESET}{suffix}")
    return f"{BOLD}{label}{RESET} " + f" {DIM}·{RESET} ".join(parts) if parts else ""


def read_stdin_state() -> dict:
    if sys.stdin.isatty():
        return {}
    try:
        raw = sys.stdin.read().strip()
        parsed = json.loads(raw) if raw else {}
        return parsed if isinstance(parsed, dict) else {}
    except Exception:
        return {}


def main() -> None:
    if len(sys.argv) > 1 and sys.argv[1] == "--refresh":
        refresh_cache_now()
        return

    state = read_stdin_state()
    segments = []

    model = state.get("model")
    if isinstance(model, dict):
        model_name = model.get("display_name") or model.get("displayName") or model.get("id")
    elif isinstance(model, str):
        model_name = model
    else:
        model_name = None
    if model_name:
        segments.append(f"{CYAN}✦ {BOLD}{model_name}{RESET}")

    ctx = state.get("context_window") or state.get("contextWindow") or {}
    if isinstance(ctx, dict):
        used = ctx.get("used_percentage")
        if used is None:
            used = ctx.get("usedPercentage")
        used_f = to_float(used)
        if used_f is not None:
            segments.append(
                f"{DIM}ctx{RESET} {mini_bar(used_f, invert=True)} {pct_color(used_f, invert=True)}{used_f:.0f}%{RESET}"
            )

    usage = load_usage()
    cmd = usage.get("command") if isinstance(usage, dict) else None
    data = cmd.get("data") if isinstance(cmd, dict) else None
    raw_groups = data.get("groups") if isinstance(data, dict) else None
    groups = [g for g in raw_groups if isinstance(g, dict)] if isinstance(raw_groups, list) else []
    if groups:
        for g in groups:
            name = g.get("name", "")
            is_gem = "Gemini" in name
            label = "Gem" if is_gem else "3P" if ("Claude" in name or "GPT" in name) else name[:6]
            seg = fmt_group(g, label, show_bar=is_gem)
            if seg:
                segments.append(seg)
    else:
        segments.append(f"{DIM}quota …{RESET}")

    sep = f"  {DIM}│{RESET}  "
    print(sep.join(segments))


if __name__ == "__main__":
    main()
