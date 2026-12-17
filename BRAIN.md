# Group 4 | Shared project memory

## Team rules for people and assistants

| Member | GitHub | Responsibility |
|---|---|---|
| Amatulifa | @amatulifa | Integrates work and publishes official results from the designated laptop |
| Waleed | @waleedsoil | Owns the repository and manages access |
| Pramodya | @PMK96SL | Develops, tests and reviews |
| Muhammad | @Abakar946 | Develops, tests and reviews |

Everyone can develop, test and review. Use your own account. These are team agreements. GitHub permissions alone do not identify a laptop or enforce who publishes results.

1. **Use one shared brain.** The reference is `waleedsoil/landscape_ecology_project` on `main`. Read [AGENTS.md](AGENTS.md), this page and [TEAM.md](TEAM.md) each session. Refresh the report and check open PRs before editing. Report stale or unavailable information.
2. **Coordinate edits.** Claim the task and files first. Start a personal task branch from updated main. Take turns on overlapping scripts. Preserve local changes, stop on conflicts and never force push.
3. **Protect the inputs.** Never edit or resave `data/raw/`. Change source scripts to correct analyses. Test in isolation and never hand-edit generated files.
4. **Review before merging.** Push task branches and use pull requests into main. Ask a teammate for review. Assistants need the user's authorization to commit or publish. Keep credentials, private chats and sensitive data out of this public repository.
5. **Use one final analysis laptop.** Only Amatulifa publishes `output/` and `data/results.js` from that laptop. Follow the [final run procedure](TEAM.md#final-run-on-amatulifas-laptop), record the tested commit, checks and warnings, and rerun if inputs change. Everyone else pulls the merged results.
6. **Leave a handoff.** Record what changed, why, tests, limitations and the next step in commits and the PR. Update this page through review when a durable decision changes. Git records pushed work. It cannot see private conversations or unpushed edits.

## Check that laptops agree

See [public check-ins on issue #2](https://github.com/waleedsoil/landscape_ecology_project/issues/2) or run `git brain --view` for all four accounts. Each row represents the last successful report from that account. Multiple laptops using one account share one row. Missing or old reports leave current status unknown.

| Command | Effect |
|---|---|
| `git brain --enable` | Publish now and enable automatic check-ins in this clone for the signed-in account. |
| `git brain` | Fetch, compare and show team status. If enabled, update your own public comment. |
| `git brain --view` | Fetch and show the dashboard without posting. |
| `git brain --local` | Fetch and show the original report without accessing the issue. |
| `git brain --off` | Disable future posts in this clone. Existing comments remain on GitHub. |

Use the same flags with `bash scripts/brain.sh` if the alias is missing. Enable only with the laptop user's consent. The public comment includes the account, check time, fetched main commit, brain comparison and whether HEAD includes that commit. GitHub may retain comment edit history. No private branch names, paths, local commit IDs or file contents are posted.

Read the **Received** timestamp first. **OLD REVISION** means main has changed since that check, so the results refer to an earlier revision. **MATCH** compares AGENTS.md, BRAIN.md, TEAM.md and both reporting scripts. **DIFFERENT** can mean a draft edit or an older checkout. **INCLUDES** means the checked-out commit contains the reported main revision, including on a task branch. **BEHIND** means it lacks that revision. **UNKNOWN** can occur with shallow history. Preserve drafts and review differences before syncing. These checks do not certify a clean working tree, a particular physical device or a successful analysis.

## Live state

[Latest shared changes](https://github.com/waleedsoil/landscape_ecology_project/commits/main/) · [All branches](https://github.com/waleedsoil/landscape_ecology_project/branches/all) · [Open reviews](https://github.com/waleedsoil/landscape_ecology_project/pulls) · [Tasks](https://github.com/waleedsoil/landscape_ecology_project/issues) · [Results history](https://github.com/waleedsoil/landscape_ecology_project/commits/main/output/)

Every push updates its branch on GitHub. Main shows integrated work. Click a commit to see its file changes. For an up-to-date report across branches, open Git Bash at the repository root and run:

```sh
bash scripts/brain.sh
```

The report fetches remote references without merging. After opt-in it also updates issue #2. It lists recent changes, pending branch work and analysis inputs changed since the latest marked final run. For full reachable history use `git log --all --name-status`. Deleted branches, rewritten history and unpushed work can leave gaps.

## Scientific baseline at d1761c3

Four plots in Göttingen combine north/south aspect with coniferous/deciduous forest. The six R scripts import 28 loggers, calculate daily statistics, process soil measurements, compare plots, draw figures and build [the master data files](output/master/). Daily comparisons cover 27 November through 9 December 2026. See TEAM.md for time conversions and file ownership.

The existing workbook predates this handoff system. Its presence does not certify a final laptop run. Confirm clear days with weather data, calibrate TOMST moisture before reporting physical units, and verify the south conifer species. Document resolution of these questions here with evidence.

## How to hand off a task

Claim files in an issue or the group chat. Publish the task branch early. Use the commit subject to say what changed and the body to record why, checks and what remains. A push records changes automatically. Decisions made in conversation need a written summary. Update this page only for durable decisions or changed scientific assumptions.

For an assistant with repository access, start with “Read AGENTS.md, BRAIN.md and TEAM.md, refresh the branch report and check open PRs. Tell me what changed, what overlaps my task and what still needs testing.” If it cannot access GitHub, provide these files and the report.
