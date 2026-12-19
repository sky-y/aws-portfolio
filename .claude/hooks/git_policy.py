#!/usr/bin/env python3
"""
PreToolUse hook enforcing the Git Policy in CLAUDE.md.

This is a guardrail against accidental Git operations, not a security
boundary: commands built dynamically (variables, eval, aliases) are not seen.
"""

import json
import re
import subprocess
import sys

READ_ONLY = {
    "status", "diff", "log", "show", "rev-parse", "ls-files",
    "blame", "grep", "shortlog", "describe",
    "check-ignore", "ls-tree", "cat-file", "rev-list",
}
# Allowed on feature branches only; on main, everything except read-only
# commands and branch creation is denied.
FEATURE_BRANCH_WRITES = {"add", "mv", "rm", "commit"}
PROTECTED_BRANCHES = {"main", "master"}

# Global options before the subcommand, e.g. `git -C dir status`.
GIT_INVOCATION = re.compile(
    r"""(?:^|[\s;&|()'"`])
        (?:/[^\s'"]*/)?git
        ((?:\s+(?:-C|-c)\s+\S+|\s+--?[a-zA-Z][\w-]*(?:=\S+)?)*)
        \s+([a-zA-Z][\w-]*)
        ([^;&|]*)
    """,
    re.VERBOSE,
)


def deny(reason: str) -> None:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))
    sys.exit(0)


def current_branch(cwd: str | None) -> str:
    try:
        out = subprocess.run(
            ["git", "branch", "--show-current"],
            cwd=cwd, capture_output=True, text=True, timeout=3,
        )
        return out.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def check(sub: str, args: str, branch: str) -> str | None:
    """Return a denial reason, or None when the command is allowed."""
    words = args.split()

    if sub in READ_ONLY:
        return None

    if sub == "branch":
        if any(w in words for w in ("-d", "-D", "--delete", "-m", "-M",
                                    "--move", "-c", "-C", "--copy",
                                    "-f", "--force", "-u",
                                    "--set-upstream-to", "--unset-upstream")):
            return "Deleting, renaming, or reconfiguring branches is left to the user."
        return None

    if sub == "switch":
        if words and words[0] in ("-c", "--create"):
            return None
        return "Only `git switch -c <branch>` is allowed; switching to existing branches is left to the user."

    if sub in FEATURE_BRANCH_WRITES:
        if branch in PROTECTED_BRANCHES:
            return f"`git {sub}` on '{branch}' is not allowed. Create a feature branch first (`git switch -c <branch>`)."
        if sub == "commit" and "--amend" in words:
            return "`git commit --amend` is left to the user."
        return None

    return f"`git {sub}` is left to the user by the Git Policy in CLAUDE.md."


def main() -> None:
    try:
        hook_input = json.load(sys.stdin)
    except (json.JSONDecodeError, OSError):
        return

    if hook_input.get("tool_name") != "Bash":
        return
    command = (hook_input.get("tool_input") or {}).get("command")
    if not isinstance(command, str):
        return

    invocations = GIT_INVOCATION.findall(command)
    if not invocations:
        return

    branch = current_branch(hook_input.get("cwd"))
    # `git switch -c x && git commit` runs the commit on the new branch.
    creates_branch = any(
        sub == "switch" and args.split()[:1] in (["-c"], ["--create"])
        for _, sub, args in invocations
    )

    for global_opts, sub, args in invocations:
        if "-C" in global_opts.split():
            deny("`git -C` is not allowed; run Git from the repository directory.")
        effective = "" if creates_branch and sub in FEATURE_BRANCH_WRITES else branch
        reason = check(sub, args, effective)
        if reason:
            deny(reason)


if __name__ == "__main__":
    main()
