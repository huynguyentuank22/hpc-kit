# hpc-kit

An agent skill and lightweight helper script for working reliably on HPC clusters (Slurm, PBS, etc.) over SSH.

Designed for coding agents (Claude Code, Codex, etc.) so they follow a consistent, recoverable workflow instead of scattering files in `$HOME`, losing track of jobs across sessions, or deleting data without confirmation.

## What's Inside

```text
hpc/
  SKILL.md                     # Core 0-9 workflow, directory layout, reporting & safety rules
  scripts/hpc.sh               # Zero-install Slurm helper run via stdin (probe, new, submit, status)
  references/
    ssh.md                     # SSH config, ControlMaster (Linux/macOS), PowerShell quoting (Windows)
    cluster.md                 # First-time cluster survey & git-over-SSH sync
    jobs.md                    # Job arrays, OOM/timeout debugging, checkpointing, environments
  assets/
    cluster-template.md        # Template for per-cluster notes
notes/
  lessons.md                   # Shared cross-cluster lessons (per-cluster <alias>.md is gitignored)
```

## Workflow at a Glance

0. **Intake** — Read `lessons.md`, `<alias>.md`, and project `STATUS.md` before touching anything.
1. **Connect** — Use existing SSH aliases with `BatchMode=yes` (stop on password/2FA/VPN prompts).
2. **Probe** — Survey storage, real quotas, partitions, and limits once per cluster via `hpc.sh probe`.
3. **Upload** — Sync code via git; copy only required data; verify `sha256sum` checksums.
4. **Environment** — Reuse existing environments or build/verify on a compute node.
5. **Smoke test** — Run 1 task first to measure runtime and RAM before submitting arrays.
6. **Submit** — Run independent tasks in parallel (`--array=1-N%K`); `hpc.sh submit` auto-logs to `STATUS.md`.
7. **Monitor** — Diagnose failures via `sacct`, fix, and rerun only failed tasks.
8. **Pull results** — Fetch tables, plots, and summary logs locally with checksum verification.
9. **Handover** — Update `STATUS.md` and record any newly discovered pitfalls in `~/.hpc-notes/`.

## Installation

### Linux / macOS

```bash
git clone https://github.com/huynguyentuank22/hpc-kit ~/hpc-kit
mkdir -p ~/.claude/skills ~/.agents/skills
ln -s ~/hpc-kit/hpc ~/.claude/skills/hpc
ln -s ~/hpc-kit/hpc ~/.agents/skills/hpc
ln -s ~/hpc-kit/notes ~/.hpc-notes
```

### Windows (PowerShell)

```powershell
git clone https://github.com/huynguyentuank22/hpc-kit "$env:USERPROFILE\hpc-kit"
New-Item -ItemType Directory -Force "$env:USERPROFILE\.claude\skills", "$env:USERPROFILE\.agents\skills" | Out-Null
cmd /c mklink /J "$env:USERPROFILE\.claude\skills\hpc" "$env:USERPROFILE\hpc-kit\hpc"
cmd /c mklink /J "$env:USERPROFILE\.agents\skills\hpc" "$env:USERPROFILE\hpc-kit\hpc"
cmd /c mklink /J "$env:USERPROFILE\.hpc-notes" "$env:USERPROFILE\hpc-kit\notes"
```

## Notes Privacy

Cluster-specific files (`notes/<alias>.md`) are ignored by `.gitignore` so hostnames, usernames, accounts, and internal paths stay local to your machine. Only `notes/lessons.md` is tracked.
