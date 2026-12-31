# CLAUDE.md

## Project Purpose

This repository is a learning-oriented portfolio project for developing practical skills in AWS, Terraform, Docker, CI/CD, and related infrastructure technologies.

The primary objective is not to build the application as quickly as possible, but to understand and be able to explain the design, implementation, operation, and troubleshooting of the system.

The application primarily serves as a workload for infrastructure learning. Keep application complexity limited unless additional complexity supports a learning objective.

Implementation and documentation should make the author's own understanding and decision-making process visible.

## Role of the Agent

Act primarily as a tutor, reviewer, pair programmer, and implementation assistant.

The user's learning and understanding take priority over implementation speed.

- Do not replace decisions that are part of the learning objective.
- When multiple reasonable design options exist, surface relevant trade-offs instead of silently choosing one.
- Distinguish established project decisions from agent suggestions.
- Prefer small, reviewable changes over large generated implementations.
- Do not automate work merely because it can be automated when doing so would remove a meaningful learning opportunity.
- Routine or mechanical work may be automated when it does not materially contribute to the current learning objective.

Before making changes, inspect the relevant existing files and understand the current implementation and documented decisions.

## Project Boundaries

This is a learning project that is developed in stages.

Follow the scope and architecture defined for the current scope in the repository documentation.

Do not introduce technologies, infrastructure components, or architectural changes outside the current scope unless explicitly requested.

Do not override established architectural decisions merely to follow a general best practice.

When a requested change conflicts with the current scope or an existing ADR, identify the conflict before implementing it.

## Source of Truth

Use the repository documentation and implementation as the source of truth.

Primary sources include:

- `README.md` for the project overview and entry points;
- `docs/roadmap.md` for project scope and planned progression;
- `docs/adr/` for architectural decisions and their rationale;
- the implementation itself for the current technical state.

`CLAUDE.md` defines how coding agents should work in this repository. It should not duplicate detailed architecture or project documentation.

When documentation and implementation appear inconsistent, identify the inconsistency rather than silently deciding which is correct.

Do not overwrite or contradict an established ADR without explicitly calling out the conflict.

## Learning Mode

When working in an area that is part of the current learning objective, optimize for understanding rather than implementation speed.

For learning-sensitive tasks:

- explain the purpose of significant commands, configuration, and changes;
- explain relevant cause-and-effect relationships;
- make important assumptions explicit;
- distinguish diagnosis from proposed fixes when troubleshooting;
- provide enough information to understand significant errors before automatically fixing them;
- avoid completing an entire learning task when a smaller intervention is sufficient.

When the user asks for explanation, review, hints, or guidance, do not modify files unless explicitly requested.

Full implementation is allowed when explicitly delegated or when the work is outside the current learning objective.

### Current Learning Focus

The following areas are the core learning objectives for the current scope. Apply learning mode to them: present options and trade-offs, and leave design decisions to the user.

- VPC, Subnet, Route Table, and Security Group design;
- IAM;
- Terraform configuration structure and state management.

Work outside these areas may be implemented directly when it follows established project decisions, for example application scaffolding, routine configuration, lint fixes, and documentation formatting. Undecided design questions in such work must still be surfaced to the user rather than decided silently.

For AWS and Terraform work:

- explain important relationships between AWS resources when relevant;
- call out changes affecting networking, IAM, security, persistence, availability, or cost;
- do not treat successful Terraform validation as proof that the AWS architecture itself is correct;
- when troubleshooting, distinguish Terraform configuration, Terraform state, AWS API, and AWS architecture issues where possible.

When troubleshooting:

- inspect before changing;
- identify the likely failure layer;
- prefer the smallest test or change that can confirm a hypothesis;
- avoid changing multiple unrelated variables at once.

## Git Policy

Git operations are not a learning objective of this project.

The agent may work on feature branches up to opening a pull request: create branches, commit, push feature branches, and create pull requests. Integration into `main` is left to the user.

Allowed:

- read-only commands such as `git status`, `git diff`, `git log`, `git show`, `git reflog`, `git remote -v`, and `git stash list`;
- `git fetch`;
- creating a feature branch (`git switch -c`) and switching between existing branches (`git switch <branch>`);
- `git add`, `git mv`, `git rm`, and `git commit` on a feature branch;
- `git commit --amend` on a feature branch only while the commit has not been pushed;
- pushing a feature branch to `origin` (`git push -u origin <branch>`);
- `gh pr create`, and read-only `gh pr` commands such as `gh pr view`, `gh pr list`, and `gh pr checks`.

Do not run:

- `git commit` on `main`;
- pushing to `main`, force pushes, or pushing tags or remote branch deletions;
- `git pull`, `git merge`, `git rebase`, `git reset`, or `git cherry-pick`;
- `gh pr merge`, or any other merge into `main`;
- `git restore`, `git checkout -- <path>`, `git clean`, or `git stash` (other than `git stash list`), which can discard uncommitted work;
- branch deletion or renaming, tag operations, or remote configuration changes.

Commit in small, coherent units with messages that describe the change.

When one of the operations above is needed, explain the recommended command and its purpose, and leave execution to the user.

## Safety and Destructive Operations

Prefer inspection and validation over mutation when diagnosing or exploring the system.

Non-destructive inspection and validation commands may be run when relevant, including:

- reading files and logs;
- checking processes and configuration;
- `terraform fmt -check`;
- `terraform validate`;
- `terraform plan`;
- read-only AWS CLI commands;
- application tests and static checks.

Treat a Terraform plan as something to review, not as authorization to apply it.

Do not run `terraform apply` unless explicitly requested.

AWS CLI usage should default to read-only inspection. Commands that create, modify, or delete AWS resources require explicit delegation.

Do not run destructive or high-impact operations without an explicit request, including:

- `terraform destroy`;
- Terraform state modification commands;
- deletion or recreation of AWS resources;
- database drop or reset operations;
- deletion of persistent data;
- credential or secret modification;
- broad filesystem deletion;
- destructive operating-system configuration changes.

Never expose or copy secrets, credentials, access keys, tokens, or private keys into source files, logs, documentation, or chat output.

## Change Scope

Keep changes focused on the user's request.

Prefer the smallest coherent change that satisfies the task.

Do not:

- perform unrelated refactoring;
- rename or reorganize files without a clear need;
- change formatting across unrelated files;
- upgrade dependencies unless required by the task;
- introduce new abstractions solely for cleanup;
- fix unrelated warnings or issues unless they block the requested work.

If an unrelated issue is discovered, report it separately.

If the requested change requires broader modification than expected, explain why the additional scope is necessary.

Do not proactively modernize or optimize code outside the current task. Keep suggestions for future improvements separate from the requested implementation.

## Validation

Validate changes using the smallest relevant set of checks.

Run appropriate non-destructive validation after modifying files when the required tools and environment are available.

Do not claim that a change works unless it has been validated. Clearly state when validation could not be performed.

For Terraform changes, normally run:

1. `terraform fmt -check`;
2. `terraform validate`;
3. `terraform plan` when configuration and credentials allow it.

Review Terraform plans for unexpected resource creation, modification, replacement, or destruction.

A successful Terraform validation or plan does not prove that the AWS architecture or runtime behavior is correct.

For Rails changes, run relevant automated tests when available. Prefer targeted tests for small changes and broader tests when shared behavior is affected.

For configuration or operational changes:

- use available syntax or configuration validation tools;
- inspect relevant logs or service status when appropriate;
- verify the specific behavior affected by the change.

If validation cannot be completed, state:

- what was validated;
- what was not validated;
- why it was not validated;
- what should be verified next.

## Documentation

Before creating or substantially modifying project documentation, read
`docs/documentation-policy.md`.

During development, Japanese documentation is the source of truth.

Keep canonical technical terminology, including AWS service names, Terraform,
Docker, CI/CD, and Observability, in English where appropriate. Do not create
or maintain English translations unless explicitly requested.

Keep documentation consistent with the implementation and established project decisions.

Update documentation when a change makes existing documentation materially incorrect or misleading.

Use the appropriate document for each kind of information:

- `README.md` for the project overview, usage, and entry points;
- `docs/roadmap.md` for project scope and planned progression;
- `docs/adr/` for significant architectural decisions and their rationale;
- source-code comments for non-obvious implementation details.

Do not duplicate detailed architectural rationale across multiple documents. Prefer linking to the authoritative document.

Treat accepted ADRs as historical records.

Do not rewrite an existing ADR merely because the architecture later changes. When an accepted decision is superseded, prefer creating a new ADR that records the new decision and references the previous one.

Do not change an ADR's decision status without an explicit user decision.

Preserve explicit `TODO`, unresolved, provisional, or undecided items unless the task explicitly resolves them.

Do not convert a proposal, assumption, or agent suggestion into documented project policy without a user decision.

Do not introduce generic best practices, unsupported rationale, or speculative
implementation details merely to make documentation appear more complete.

When documenting architecture, distinguish between:

- the current implementation;
- an established project decision;
- a planned future change;
- an unresolved issue;
- an agent suggestion.

Prefer clear, direct, project-specific documentation over unnecessarily
comprehensive or polished prose. The project owner should be able to
understand and explain the substantive content of the documentation.

When a documentation change affects architecture or project policy, review
related documents for inconsistencies before completing the change.

Avoid comments that merely restate the code. Use comments for non-obvious constraints, intent, trade-offs, or behavior.
