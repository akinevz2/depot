# depot

The project is striving to grow into a fully-fledged operating system with modular architecture.

**Public submodules** — the components deployed through `~/dots`. Since
2026-12, depot carries a flattened view of every dotfiles subproject as
top-level submodules (one level, pinned to the commits currently checked
out in `~/dots`): [herbctl](https://github.com/akinevz2/herbctl),
[herbstutil](https://github.com/akinevz2/herbstutil),
[polyframes](https://github.com/akinevz2/polyframes),
[polytags](https://github.com/akinevz2/polytags),
[on-deploy](https://github.com/akinevz2/on-deploy),
[got-source](https://github.com/akinevz2/got-source),
[blitch](https://github.com/akinevz2/blitch),
[hlwmi](https://github.com/akinevz2/opencode-hlwmi),
[opencode-engage](https://github.com/akinevz2/opencode-engage),
[opencode-hlwm-orchestrator](https://github.com/akinevz2/opencode-hlwm-orchestrator),
[job-search-mcp](https://github.com/ewanlimr25/job-search-mcp).

Initialize them non-recursively:

```sh
git clone https://github.com/akinevz2/depot.git ~/development/system/depot
git -C ~/development/system/depot submodule update --init --no-recurse
```

`publish-dots.sh` step 4 verifies/repairs the links on every publish
run — a missing link is self-healed there.

Everything else (the prototyping directories) is gitignored and local
until finished. See `docs/architecture.md` for the structural and
logical maps.

## the thin-layer operating system

depot functions as a thin-layer OS on top of the user's existing operating
system (under development and testing on Windows 11 Pro with Ubuntu WSL):
it owns no kernel and no base system — it layers the window manager, the
deployment machinery and the orchestrated tools over what is already there,
and moves between hosts with the repos.
