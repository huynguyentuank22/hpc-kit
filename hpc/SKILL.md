---
name: hpc
description: End-to-end workflow for working on HPC clusters (Slurm, PBS, etc.) over SSH—connecting, probing storage/partitions, syncing code and data, submitting and monitoring jobs, debugging failures, pulling results, and recording lessons learned. Use for any work on an HPC cluster over SSH (sbatch, qsub, login node, scratch, project storage). Do not use for regular servers or laptops accessed over SSH without a job scheduler.
---
# Working on HPC

You are authorized to carry out everything the user asks. In return, the user must always know what important actions are happening.

On the user's machine, `~/.hpc-notes/` stores what is already known:
- `<alias>.md`: cluster-specific notes (template: [assets/cluster-template.md](assets/cluster-template.md))
- `lessons.md`: lessons that apply across all clusters

## Workflow

Do not move to the next step until "Done when" is met.

| Step | What to do | Done when |
|---|---|---|
| 0. Intake | Read `lessons.md`, `<alias>.md`, and project `STATUS.md` | You know where things stand and what is still running |
| 1. Connect | Use existing SSH alias with `BatchMode=yes` ([ssh.md](references/ssh.md)) | Commands run cleanly; if asked for password, 2FA, or VPN, stop |
| 2. Probe | Only when `<alias>.md` does not exist ([cluster.md](references/cluster.md)) | User confirms storage paths and notes are saved |
| 3. Upload | Sync code via git; copy only data needed by the job ([cluster.md](references/cluster.md)) | Exact commit, matching checksums, no `.venv` or cache pushed |
| 4. Environment | Reuse existing env or build on the cluster ([jobs.md](references/jobs.md)) | Imports work on a compute node |
| 5. Smoke test | Run 1 task on a compute node; measure runtime and RAM | Output is valid; if code/config match the main run, count it and don't rerun |
| 6. Submit | Long jobs: ask how to report progress; run independent tasks in parallel | `STATUS.md` records the job ID |
| 7. Monitor | On failure: find root cause, fix, rerun only failed tasks ([jobs.md](references/jobs.md)) | All tasks `COMPLETED` with valid output |
| 8. Pull results | Pull tables, plots, summary logs to `results/<run>/` locally | Checksums match; never overwrite differing local files |
| 9. Handover | Update `STATUS.md`, record lessons learned, report to user | A fresh session can read it and continue |

If asked "how is the job doing?", run steps 0, 1, then 7. If asked to pull results, run 0, 1, 8, 9. If asked to clean up, check "Before deleting".

## Helper Script

[scripts/hpc.sh](scripts/hpc.sh) runs on the cluster via stdin with no installation needed (Slurm only; use absolute paths or paths relative to home):

```bash
ssh <alias> "tr -d '\r' | bash -s -- probe"                         < scripts/hpc.sh   # step 2
ssh <alias> "tr -d '\r' | bash -s -- new <project> <name>"           < scripts/hpc.sh   # prints run dir
ssh <alias> "tr -d '\r' | bash -s -- submit <run_dir> job.sbatch"    < scripts/hpc.sh   # submits & updates STATUS.md
ssh <alias> "tr -d '\r' | bash -s -- status <project>"               < scripts/hpc.sh   # steps 0, 7
```

PowerShell has no `<` redirection; use `Get-Content scripts/hpc.sh -Raw -Encoding UTF8 | ssh ...`.
`submit` expects the job script to already be inside the run directory—copy it there first. `status` updates the Status column automatically; you fill in Purpose, Output location, and Next step.

## Directory Layout

Do not work directly in the `home` root.

```
<agreed_storage>/<project>/
  README.md  STATUS.md  .venv/  code/  data/  results/
  runs/<user>/<YYYYMMDD>_<name>/   job script, run.md, logs/, outputs
```

When changing parameters or code, edit in `code/` and commit before copying to the run directory so the commit hash in `run.md` matches what actually ran. Append new rows to existing summary tables without removing old rows. Never overwrite previous runs. Ad-hoc one-off tasks only need a run directory. If a project already has its own layout, follow it. In shared storage, only write to and delete your own files.

## Reporting

Before a long job, ask: "Estimated runtime is X. Should I report progress every 15 min, 30 min, 1 hr, or only on failure and completion?" If your tools cannot schedule timers, say so clearly and provide the check command.

Always notify before: submitting large arrays; on any error (immediately); before `scancel`, overwriting files, or transferring large data. **Always wait for user confirmation before deleting.** Only say "done" after verifying both `sacct` and the output files.

## Recording Lessons

Record **immediately when it happens**—do not wait until the end of the session—whenever:
- a command fails and you find the working fix
- the user corrects or reminds you
- the cluster behaves differently from the notes
- something takes two or more attempts

If specific to one cluster, add it under "Pitfalls" in `<alias>.md`; if it applies across clusters, add it to `lessons.md`. One line per lesson:

`- <date> [<alias>]: <symptom> -> <working fix> (evidence: <job ID or command>)`

- If a similar line already exists, update it. Fix outdated or incorrect lines right away.
- Mark unverified facts as `unverified`. Never record passwords, tokens, or keys.
- If a lesson recurs a second time, or the user suggests it, **propose** adding it to the skill and wait for approval. Do not edit skill files on your own.

`~/.hpc-notes` is part of a git repo shared across machines (skip git steps if not a repo):
- Step 0: `git -C ~/.hpc-notes pull --rebase --autostash`
- After recording: `git -C ~/.hpc-notes add . && git -C ~/.hpc-notes commit -m "note: <summary>" && git -C ~/.hpc-notes push`
- If pull or push fails, continue working and inform the user.

## Before Deleting

Measure what is actually taking space. Read `README.md` and `STATUS.md` to check whether files are still in use, check running jobs, and verify whether a backup/copy actually exists. State what you plan to delete, how much space it frees, and whether it is recoverable, then wait for confirmation. Prioritize regenerable items (cache, `.venv`).
