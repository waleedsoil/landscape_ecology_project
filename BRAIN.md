# Group 4 | Shared project memory

**Team** · amatulifa, Waleed, Pramodya and Muhammad. Waleed owns the repository. The designated final analysis laptop belongs to amatulifa. See [the working agreement](TEAM.md).

## Live state

[Latest shared changes](https://github.com/waleedsoil/landscape_ecology_project/commits/main/) · [All branches](https://github.com/waleedsoil/landscape_ecology_project/branches/all) · [Open reviews](https://github.com/waleedsoil/landscape_ecology_project/pulls) · [Tasks](https://github.com/waleedsoil/landscape_ecology_project/issues) · [Results history](https://github.com/waleedsoil/landscape_ecology_project/commits/main/output/)

Every push updates its branch on GitHub. Main shows integrated work. Click a commit to see its file changes. For an up-to-date report across branches, open Git Bash at the repository root and run:

```sh
bash scripts/brain.sh
```

The report refreshes remote references and reads Git history on demand. It leaves local files and your current branch alone. It lists recent changes, pending branch work and analysis inputs changed since the latest marked final run. For full reachable history use `git log --all --name-status`. Keep meaningful commits when merging if individual changes matter. Deleted branches, rewritten history and unpushed work can leave gaps.

## Scientific baseline at d1761c3

Four plots in Göttingen combine north/south aspect with coniferous/deciduous forest. The six R scripts import 28 loggers, calculate daily statistics, process soil measurements, compare plots, draw figures and build [the master data files](output/master/). Daily comparisons cover 27 November through 9 December 2026. See TEAM.md for time conversions and file ownership.

The existing workbook predates this handoff system. Its presence does not certify a final laptop run. Confirm clear days with weather data, calibrate TOMST moisture before reporting physical units, and verify the south conifer species. Document resolution of these questions here with evidence.

## How to hand off a task

Claim files in an issue or the group chat. Publish the task branch early. Use the commit subject to say what changed and the body to record why, checks and what remains. A push records changes automatically. Decisions made in conversation need a written summary. Update this page only for durable decisions or changed scientific assumptions.

For an assistant with repository access, start with “Read AGENTS.md, BRAIN.md and TEAM.md, refresh the branch report and check open PRs. Tell me what changed, what overlaps my task and what still needs testing.” If it cannot access GitHub, provide these files and the report.
