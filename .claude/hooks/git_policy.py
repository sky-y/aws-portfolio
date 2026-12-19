#!/usr/bin/env python3
"""
PreToolUse hook enforcing the Git Policy in CLAUDE.md.

This is a guardrail against accidental Git operations, not a security
boundary: commands built dynamically (variables, eval, aliases) are not seen.
`gh` commands are not checked here; `gh pr merge` is denied in settings.json.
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
PUSH_REMOTE = "origin"
PUSH_ALLOWED_FLAGS = {
    "-u", "--set-upstream", "-n", "--dry-run",
    "-v", "--verbose", "-q", "--quiet",
}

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
REDIRECTION = re.compile(r"^\d*[<>]")


def deny(reason: str) -> None:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))
    sys.exit(0)


def run_git(args: list[str], cwd: str | None) -> str:
    try:
        out = subprocess.run(
            ["git", *args], cwd=cwd, capture_output=True, text=True, timeout=3,
        )
        return out.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def head_is_pushed(cwd: str | None) -> bool:
    # Any remote-tracking branch containing HEAD means amending would
    # rewrite a published commit.
    return bool(run_git(["branch", "-r", "--contains", "HEAD"], cwd))


def check_push(words: list[str], branch: str) -> str | None:
    positional = []
    for w in words:
        if w.startswith("-"):
            if w not in PUSH_ALLOWED_FLAGS:
                return f"`git push {w}` is left to the user; only plain pushes of feature branches are allowed."
        else:
            positional.append(w)

    if positional and positional[0] != PUSH_REMOTE:
        return f"Pushing is only allowed to '{PUSH_REMOTE}'."
    refspecs = positional[1:]
    if len(refspecs) > 1:
        return "Push one feature branch at a time."

    if refspecs:
        target = refspecs[0]
        if target.startswith("+") or ":" in target:
            return "Force pushes, remote deletions, and custom refspecs are left to the user."
        if target.startswith("refs/tags/") or target == "--tags":
            return "Pushing tags is left to the user."
        if target == "HEAD":
            target = branch
    else:
        target = branch

    if not target:
        return "Could not determine the branch to push; name the feature branch explicitly."
    if target in PROTECTED_BRANCHES or target.removeprefix("refs/heads/") in PROTECTED_BRANCHES:
        return f"Pushing to '{target}' is left to the user. Push a feature branch and open a pull request."
    return None


def check(sub: str, args: str, branch: str, cwd: str | None) -> str | None:
    """Return a denial reason, or None when the command is allowed."""
    # Drop shell redirections such as `2>&1` (captured as `2>`) or `> out`.
    words = [w for w in args.split() if not REDIRECTION.match(w)]

    if sub in READ_ONLY:
        return None

    if sub == "reflog":
        if not words or words[0] == "show" or words[0].startswith("-"):
            return None
        return f"`git reflog {words[0]}` is left to the user."

    if sub == "remote":
        if not words or words[0] in ("-v", "--verbose", "get-url", "show"):
            return None
        return "Changing remote configuration is left to the user."

    if sub == "stash":
        if words[:1] == ["list"]:
            return None
        return "Only `git stash list` is allowed; stashing can hide or discard uncommitted work."

    if sub == "fetch":
        # A refspec with ':' can update local branches such as main.
        if any(":" in w for w in words if not w.startswith("-")):
            return "Fetching into local branches is left to the user."
        return None

    if sub == "branch":
        if any(w in words for w in ("-d", "-D", "--delete", "-m", "-M",
                                    "--move", "-c", "-C", "--copy",
                                    "-f", "--force", "-u",
                                    "--set-upstream-to", "--unset-upstream")):
            return "Deleting, renaming, or reconfiguring branches is left to the user."
        return None

    if sub == "switch":
        # Without these flags Git refuses to switch when uncommitted
        # changes would be overwritten.
        if any(w in words for w in ("-f", "--force", "--discard-changes",
                                    "-C", "--force-create")):
            return "Switching that can discard changes or reset a branch is left to the user."
        return None

    if sub == "push":
        return check_push(words, branch)

    if sub in FEATURE_BRANCH_WRITES:
        if not branch:
            return f"Could not determine the current branch (detached HEAD or `git switch -`); `git {sub}` is left to the user."
        if branch in PROTECTED_BRANCHES:
            return f"`git {sub}` on '{branch}' is not allowed. Create a feature branch first (`git switch -c <branch>`)."
        if sub == "commit" and "--amend" in words and head_is_pushed(cwd):
            return "`git commit --amend` on a pushed commit is left to the user."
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

    cwd = hook_input.get("cwd")
    branch = run_git(["branch", "--show-current"], cwd)

    for global_opts, sub, args in invocations:
        if "-C" in global_opts.split():
            deny("`git -C` is not allowed; run Git from the repository directory.")
        reason = check(sub, args, branch, cwd)
        if reason:
            deny(reason)
        # In `git switch x && git commit`, later commands run on branch x.
        if sub == "switch":
            targets = [w for w in args.split() if not w.startswith("-")]
            # `git switch -` or an unparsable target: treat as unknown.
            branch = targets[0] if targets else ""


if __name__ == "__main__":
    main()
