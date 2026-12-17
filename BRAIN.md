# Group 4 | Shared project memory

## Team rules for people and assistants

| Member | GitHub | Responsibility |
|---|---|---|
| Amatulifa | @amatulifa | Integrates work and publishes official results from the designated laptop |
| Waleed | @waleedsoil | Owns the repository and manages access |
| Pramodya | @PMK96SL | Leads all data analysis and R development |
| Muhammad | @Abakar946 | Sources weather records and independently reviews evidence |

Everyone can develop, test and review. Use your own account. These are team agreements. GitHub permissions alone do not identify a laptop or enforce who publishes results.

1. **Use one shared brain.** The reference is `waleedsoil/landscape_ecology_project` on `main`. Read [AGENTS.md](AGENTS.md), this page and [TEAM.md](TEAM.md) each session. Refresh the report and check open PRs before editing. Report stale or unavailable information.
2. **Coordinate edits.** Claim the task and files first. Start a personal task branch from updated main. Take turns on overlapping scripts. Preserve local changes, stop on conflicts and never force push.
3. **Protect the inputs.** Never edit or resave `data/raw/`. Change source scripts to correct analyses. Test in isolation and never hand-edit generated files.
4. **Review before merging.** Push task branches and use pull requests into main. Ask a teammate for review. Assistants need the user's authorization to commit or publish. Keep credentials, private chats and sensitive data out of this public repository.
5. **Use one final analysis laptop.** Only Amatulifa publishes `output/` and `data/results.js` from that laptop. Follow the [final run procedure](TEAM.md#final-run-on-amatulifas-laptop), record the tested commit, checks and warnings, and rerun if inputs change. Everyone else pulls the merged results.
6. **Leave a handoff.** Record what changed, why, tests, limitations and the next step in commits and the PR. Update this page through review when a durable decision changes. Git records pushed work. It cannot see private conversations or unpushed edits.

## Poster assignments

17 December 2026 · Match your GitHub login to your section. Check existing work and PRs before starting. Use the named branch from current main or resume it if it exists. These are responsibilities, not proof of completion.

**Current handoff** · [Weather review](docs/evidence_review.md) and [16 soil profiles](docs/soil-profiles/README.md) are available. Pramodya can now evaluate a weather-only rule. The provisional DWD record shows afternoon clearing on 5 December. Do not label the full day clear from that alone. Only seven profiles have both thickness measurements and none are paired in S-C. Keep the 13-day baseline. Review [the poster draft](docs/poster.html) against the methods and both results documents before the official run.

### Waleed · waleedsoil · waleed/methods-final
- Deliver `docs/methods.md` with poster introduction, questions, H1 and H2, design, methods and sources. Verify sensor counts, positions, depths, time conversions and comparison dates against the R scripts.
- Reconcile the two canopy calculations, check the south conifer species against field records and flag uncertainty. Check predictions and the causal map against what was actually measured.
- Own corrections to `methods.html`, `predictions.html`, `assets/js/predictions.js`, `assets/js/causal-map.js` and `README.md`. Preview changed pages and confirm the distinction between all days and clear days.

### Pramodya · PMK96SL · pramodya/analysis-final
- Lead all data analysis. Resume existing soil work if started. Keep prior edits. Open `group4.Rproj` in RStudio and read [the R starting guide](docs/analysis-start.md).
- Codex, start with her questions and ideas. Discuss the evidence, alternatives and assumptions together. Let her choose the approach and pace. Offer small runnable R steps and interpret output with her. The suggestions below are optional. Keep brainstorming private unless she chooses to share it.
- Own the R pipeline (`R/`, `analysis/01` through `06`, `run_all.R`). Cover import, sensor quality, clocks, daily statistics, weather subsets, canopy, light, temperature, humidity, moisture, pH, texture, organic layers, contrasts, figures and workbook validation. Coordinate shared changes before editing.
- Ideas to discuss include comparing daily south minus north differences within each forest, checking how temperature ranges change with depth, pairing pH by sample, and checking how missing layers affect totals. Keep moisture in raw counts until calibrated. Report the clear-day question as unresolved if weather evidence is missing.
- Deliver `docs/soil_results.md` and `docs/microclimate_results.md` with numbers, units, sample counts, H1/H2 interpretation, exceptions, limitations and short poster captions. Test code in isolation. Hand Amatulifa reviewed source and findings. Keep generated outputs local.

### Muhammad · Abakar946 · muhammad/evidence-review
- The station evidence is in `docs/evidence_review.md`. Check the draft poster and forthcoming results against the source, coverage, units, time zone and gaps. The sunshine archive ends before the project window.
- Independently check claims, units, citations and limitations. Flag discrepancies to Pramodya. Preserve any previous work and hand it over before continuing. Leave R changes and both results documents to her.

### Amatulifa · amatulifa · amatulifa/poster-final
- Check the assignment brief, dimensions and submission format. Own the poster, layout, captions and synthesis. Review the six figures with Pramodya and request any analytical changes from her. Check conclusions with Muhammad.
- Review the three handoffs, reconcile numbers and units, merge approved work, then pause merges. From clean updated main run `git final-run --check` and `git final-run` on the designated laptop. Follow TEAM.md for review and publication.
- Check final tables, workbook, figures and website against the poster. Proofread with everyone, export, back up and submit according to the brief.

### Everyone
Work in parallel. Compare findings together before merging. One plot per combination means descriptive contrasts only. Sensors and days do not replicate plots. Document missing evidence. Ask before committing or pushing, open a PR with checks and blockers, and tell Amatulifa when ready. Only Amatulifa publishes generated results. Check merged work before repeating a task.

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
