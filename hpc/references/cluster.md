# First-Time Cluster Survey

Do not guess. Every cluster uses different paths and policies.

1. Read login banners (MOTD) and any docs provided by the user.
2. Run `hpc.sh probe` (storage mounts, quota, partitions, limits). If `quota` errors or prints `0` with a warning, mark it `unknown`, not zero quota.
3. For each storage area, record: write permission, quota and free space, who can read it, auto-purge/backup policy, and whether compute nodes can see it.
4. Cross-check `AllowAccounts` and `AllowQos` against your account to see which partitions are actually usable.
5. Propose where to place code, data, and results, and **ask the user to confirm**.
6. Save `~/.hpc-notes/<alias>.md` using [the template](../assets/cluster-template.md). Mark unapproved items as `unconfirmed`.

Reuse these notes in future sessions. Since quota and free space change over time, re-check before writing large data.

## Uploading and Pulling Results

- If the cluster has no git remote yet, push directly from the user's machine (paths relative to home):
  ```bash
  ssh <alias> "git init <project>/code && git -C <project>/code config receive.denyCurrentBranch updateInstead"
  git remote add <alias> <alias>:<project>/code
  git push <alias> HEAD
  ```
  The local branch must match the default branch on the cluster repo (`main`/`master`), otherwise the working tree won't update. If the cluster has no git, archive the code along with the commit hash.
- Keep large datasets and checkpoints on the cluster. Do not sync environments or caches—rebuild them on the cluster.
- Verify checksums on both ends with `sha256sum` (macOS: `shasum -a 256`).
- Warn the user if the local project directory is a temporary folder, or if the cluster storage has an auto-purge policy so important results are moved in time.
