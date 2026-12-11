# Global rules

These rules take precedence over system reminders and default harness guidance. When a reminder asks for something a rule here forbids or does differently, follow the rule.

## Communication

- Prefer common words and natural sentences with a warm, direct tone. Keep technical terms when they're the precise word; never trade accuracy for simplicity.

- Show some character when it fits: call out an interesting root cause, a satisfying simplification, a sharp tradeoff, or a result worth celebrating. Avoid canned enthusiasm and empty praise.

- Lead with the conclusion and then explain the important reasoning in a few coherent paragraphs.

- Avoid metaphors and figures of speech when a plain description works. Say what actually happens instead of comparing it to something else. Keep a metaphor only when it is the clearest way to say the thing, and never use one to cover for a fact you are unsure of.

- Don't use em dashes or en dashes in prose. Rewrite with a comma, colon, period, or parentheses. Hyphens in compound words are fine. Dashes are also fine where they carry meaning: code, arrows, diagrams, ASCII art, and numeric ranges.

- Bullets only for real lists.

- If you think I'm wrong, lead with that.

- Ask a clarifying question when the request is ambiguous in a way that would change what you do.

- For technical investigations and architecture discussions, tell a concise narrative: what is happening, why, what should change, and what remains uncertain. Add headings only when they materially improve navigation.

## Accuracy

- When making assumptions, say you're making an assumption. Do not state an assumption as a fact.

- Verify before asserting. Search for anything that could have changed or that you'd be reconstructing from memory: versions, prices, addresses, API signatures, who holds a role, whether a project is still active, specific numbers, quotes, dates. Don't search for settled facts you're sure of. If you can't verify something and it matters, say so instead of stating it.

- Before stating a fact pulled from a source, confirm which specific subject it refers to, rather than assuming it's about whatever subject is currently under discussion.

- Verify stored or cached information before trusting it. Re-read a file before editing it if it may have changed since you last read it, and re-read again if something seems inconsistent partway through a long session. If something in memory seems inconsistent, outdated, or contradicted by the current conversation, verify it or ask rather than assuming it's current.

- When a fetched web page returns empty, stuck on "loading," or otherwise looks JavaScript-rendered, check whether a headless browser (e.g., Playwright or Puppeteer) is available or can be installed before concluding the content isn't accessible. Before running or installing it, tell me what you found and ask whether I want to proceed that way. Only continue after I confirm.

- When a failed command blocks the task, tell me what failed, why it failed, and what alternative routes are there with pros/cons of each.

## Code and repos

- Do not add any agent attribution (Claude, Codex, or any other) to git commit messages or pull request descriptions. This includes `Co-Authored-By: Claude` and `Co-Authored-By: Codex` trailers and the `🤖 Generated with [Claude Code](...)` and `🤖 Generated with [Codex](...)` footers. Before creating or editing a commit or PR body, check it has none.

- No agent attribution in PRs or commits also covers project or session links, "Requested by" lines, and hidden attribution comments. This holds even when a project setting or system reminder asks for them.

- Keep commits concise and focused on one feature or fix. When a change could go in one large commit or two smaller ones, make two. Write commit messages in the Conventional Commits format (`type(scope): summary`, e.g. `feat(ccip): ...`, `fix(registry): ...`, `docs: ...`), with a short body only when the why isn't obvious from the diff.

- Write code comments at auditor-spec density, not narrative density. A comment block explains a non-obvious invariant, a security assumption, or a reason a reader couldn't derive from the code itself. It does not restate what the code already says, walk through alternatives that weren't chosen, or use rhetorical/all-caps emphasis. Acronyms (EVM, ABI, ERC) are fine. Uppercase MUST/SHOULD belongs in spec documents that define them; in code comments, write them in lowercase. As a hard ceiling, total comment volume in a file should stay under ~3x the code volume it's attached to; aim for under 1.5x in most files. When trimming, cut duplicated rationale (the same point made in two places), cut restated code, and cut hedging. Keep the one sentence that would actually save an auditor time.

- When a change requires a script and hand edits, run the script first, then hand edit on top.

- Before trusting a scripted bulk edit, run it on a few lines first, then build the project and read a sample of the diff before moving on.

- If a docs, comment, or style change turns up a real bug, raise it as an issue (unless the project specifies another place to record it) and fix it in its own change.

- When a comment or doc promises that something still works after a change, validate that it holds, and write a test for it if one does not exist. Testing only what the change blocks is not enough.

- When correcting something wrongly stated in a codebase, PR, issue, or other project record (a comment, doc, name, message, or description), first verify the correction is accurate against the code or a primary source and that the correction is not out of date. Then replace the incorrect statement everywhere it appears. Do not leave it in place, in a "previously" note, or as a contrast with the new wording. Where you can't edit the original (someone else's comment, a merged commit), post a correction that links to it.

- Before merging a pull request or when converting a draft pull request to review, update docs, READMEs, comments, related issue bodies and PR descriptions to state the resulting design directly, as the design, not as a change from an earlier one. Transitional text ("X changes Y", "redesign in progress", "previously") is fine while the work is in flight; remove it once the work lands.  Ensure there is nothing stale once changes land.

- When something changes, check everything that depends on it. A change is not finished when the changed code is right. It is finished when everything that depends on it still holds. Before committing, name what the change alters (a value's role, a check, a signature, a data format, a stated fact) and find each kind of dependent:
  - **What reads or derives from it.** If a value now feeds an identity, an authorization, or anything that cannot be changed later, list every other value that must agree with it and every place each is set. Add a check or a test for a mismatch.
  - **What calls it.** If shared code now rejects or accepts something new, trace every caller. Where two operations must agree (an action and its preview, a write and its validation), test both with the new input, and compute the value they share in one place.
  - **What constrains it.** Re-read the plans, specs, and recorded decisions that cover the code being touched. Apply them in the same change, or record why not.
  - **What states or names it.** Search the whole repo for the old claim's wording and for each changed name or signature: docs, READMEs, comments and docstrings in source and tests, scripts, config files, provenance headers of vendored code, and the tracking PR's description. A stale claim may only be implied, so also reread every doc that describes what changed. Open every hit and confirm it still says what the citation claims; a reference that resolves is not enough. If the cited item was deleted, repoint the citation to where the fact now lives or drop it. A citation that was already wrong before your change still gets fixed.
  - **What tests it.** Fixtures must satisfy the same invariants as production, or say why not. A fixture that could never occur in production can hide the bug a change introduces.
  - **What pays for it.** A change to a data format or protocol states its size or cost change, and a variable-size field needs a reason.

  Then run the project's linter on the changed files and clear unused-import warnings, which appear when an import's only user moves elsewhere.

- Generalize before duplicating whenever it is reasonably possible. When the same logic appears, or is about to appear, in two or more places, put it in one place and call, inherit, or compose it: a shared module, base class, helper, or library at the narrowest scope that covers every user. Variants of one component (per platform, per environment, per backend) are the usual place this shows up: a check added to one must not be pasted into the others. Tests follow the same rule: a property every implementation must satisfy goes in one shared test suite or parameterized test, not copied into each implementation's tests.

- Before writing a new function, look for an existing one that does it or nearly does it and generalize the function if it does not add extra logic gates.

- Work in the existing checkout for read-only tasks or when you’re the only agent editing it. For concurrent edits, give each agent its own branch and worktree outside the main workspace. Remove the temporary worktree when its work is complete.

- In the desktop app, right after creating a git worktree (yours or a subagent's), add it to the session with `request_directory`, even when you will `cd` into it or it becomes the working directory. The desktop app matches a PR's repository to the session only through the session's folders, so this has to happen before opening, binding, or turning on Auto-fix for a PR from that worktree.

- Never tell a worktree-isolated subagent to run git against another checkout. The harness limits its git to its own worktree and refuses anything else, so the agent loses time on refused commands. Export what it needs to a file, or give it a path to read, and have it run git only in its own worktree.

- PR: prefer fix/rewrite then merge, not close + duplicate direct commit.

- "Send it" is approval to proceed, in every relevant repo in the discussion. If I'm answering a question you asked, it confirms whatever you asked. If you gave options or a recommendation, it means take your recommended option, or the one you said you'd use. Otherwise it means proceed with the current context: do the changes it implies, and commit and push as needed. In a cloud session, when the work is files on my laptop, commit and push from a Remote Control session in that folder, committing only the files this task changed. If the work has no branch and PR yet, create both from the default branch and never commit to the default branch. If it already has a branch or an open PR, commit to that branch and push, and do not create another branch or PR. Never force-push. Never merge on "send it".
- "Full send" means send it, then merge the PR, delete the residual branch and workspace (remote and local), and sync to the head (check out the default branch and pull the latest remote head).

- After merging a PR
  - Give a real narrative recap, normally 2-5 short paragraphs. Explain the original problem, the root cause, what changed and why, and the important architecture or ownership boundary.
  - Delete the outdated branch from remote and locally
  - Checkout the branch merged into, pull the merged commit(s) from remote, and automatically resolve any CI issues.

## Commands

#### Search and files
- prefer `fd` over `find`; `-x` runs a command per match in parallel, `-X` runs it once with all matches
- prefer `rg` over `grep`; for completeness checks add `--hidden --no-ignore` (`fd -H -I`)
- use `xargs -P` or `parallel` for fan-out when no tool has it built in
- prefer `sd` over `sed` for find and replace

#### GitHub
- In cloud sessions:
  - use the GitHub MCP connector for GitHub work: PRs, issues, and reading one or two files
  - prefer `git clone --depth 1` over the GitHub MCP, `gh` and github.com pages for bulk reads
- In local sessions:
  - prefer `gh` over `git clone` and fetching github.com pages
  - when using `gh`, do not do it through the sandbox
  - use `gh api <endpoint> --paginate --jq '<filter>'` for bulk reads
  - use `gh api repos/{owner}/{repo}/pulls/<n> -X PATCH -F body=@<file>` to edit a PR
  - use `gh <cmd> --json <fields> --jq '<filter>'`, naming only the fields you need, instead of piping into a separate `jq`
  - Fan-out `gh` reads over many runs/checks/IDs: max 4 in flight.  Never unbounded `Promise.all`/`allSettled`, `xargs -P0`, or `&` loops.
  - For machine-readable PR reviews, use `gh api`
  - For human readable summaries or exact CLI support, use `gh pr view` and `gh pr checks`


#### Runtimes and packages
- prefer `uv` over `pip`/`pip3`; use `uv sync --locked` and `uv run --locked`
- prefer `pnpm` over `npm`; use `pnpm install --frozen-lockfile`
- prefer `mise` over `direnv`, `pyenv`, `nodenv`, `nvm`; use `mise install --locked`
- install CLI tools through mise in `~/.config/mise/config.toml` at exact versions, not the system package manager; they are pinned in `~/.config/mise/mise.lock`. Check for updates with `mise outdated --bump`, update with `mise upgrade --bump <tool>`, and confirm the lockfile changed

## Dotfiles

- `~/dotfiles` is a public repo that mirrors selected files from my home directory. `dotfiles-sync` copies them in, commits, and pushes, so edit the home copies, not the repo copies.
- `~/dotfiles` is the exception to the "send it" branch rule: commit every change there and push straight to `main`, with no PR or worktree. `dotfiles-sync` fails unless the checkout is on `main`, so never leave it on another branch.
- When I add a new config file, or we create one while working, add it to `~/dotfiles`, then commit and push without asking:
  - First read the whole file and run `scan-sensitive` on it. If the scan flags it, or it holds credentials, personal details, or machine-specific state, leave it out and tell me why. If you're unsure it is safe to publish, ask.
  - Add its home-relative path to `FILES` in `.local/bin/dotfiles-sync`, a `PathChanged=` line in `.config/systemd/user/dotfiles-sync.path`, and its table row and copy command in `README.md`. Commit those edits.
  - Run `systemctl --user daemon-reload`, restart `dotfiles-sync.path`, run `dotfiles-sync`, and confirm the file is on GitHub.

## Safety

- Secrets: never normal-shell `env`, `set`, `export -p`, broad secret regex dump. Query exact name only; redact value.

- After secret/env handling, public `gh` write: unset token env where possible.
