#!/usr/bin/env bash
# Run on cluster: ssh <alias> "tr -d '\r' | bash -s -- <cmd> ..." < hpc.sh
# Shortcut: Slurm only and no spaces in arguments; add qsub support for PBS clusters.
set -u
die() { echo "hpc: $*" >&2; exit 1; }

case "${1:-}" in
probe)
  echo "## host";      hostname; id -un
  echo "## storage";   timeout 20 findmnt -t nfs,nfs4,lustre,gpfs,beegfs -o TARGET,FSTYPE
                       timeout 20 df -h 2>&1
  echo "## quota";     timeout 20 quota -s 2>&1
  echo "## partition"; timeout 20 sinfo -o "%P %a %l %D %c %m %G" 2>&1
                       timeout 20 scontrol show partition 2>&1 | grep -E "PartitionName|Allow"
  echo "## account";   timeout 20 sacctmgr -n -P show assoc user="$(id -un)" format=account,qos 2>&1
  echo "## qos";       timeout 20 sacctmgr -P show qos format=name,maxwall,maxjobspu,maxsubmitpu 2>&1
  echo "## software";  command -v git python3 apptainer module; python3 -V 2>&1
  ;;
new)
  [ $# -eq 3 ] || die "new <project> <name>"
  run="$2/runs/$(id -un)/$(date +%Y%m%d)_$3"
  [ -e "$run" ] && die "$run already exists, pick another name"
  mkdir -p "$run/logs" || die "failed to create $run"
  [ -f "$2/STATUS.md" ] || printf '%s\n' \
    "| Run | Purpose | Job ID | Status | Output location | Next step |" \
    "|---|---|---|---|---|---|" > "$2/STATUS.md"
  echo "$run"
  ;;
submit)
  [ $# -ge 3 ] || die "submit <run_dir> <script> [sbatch args]"
  run=$(cd "$2" && pwd) || die "missing $2"
  script=$3; shift 3
  project=${run%/runs/*}
  [ -f "$project/STATUS.md" ] || die "missing $project/STATUS.md, create run dir with 'new'"
  id=$(sbatch --parsable --chdir="$run" "$@" "$run/$script") || die "sbatch failed, not submitted"
  id=${id%%;*}
  commit=$(git -C "$project/code" rev-parse --short HEAD 2>/dev/null || echo "no-git")
  echo "- $(date '+%F %T') job $id: sbatch $* $script (commit $commit)" >> "$run/run.md"
  echo "| ${run#"$project"/} | pending-desc | $id | SUBMITTED | ${run#"$project"/} | check |" >> "$project/STATUS.md"
  echo "$id"
  ;;
status)
  [ $# -eq 2 ] || die "status <project>"
  f="$2/STATUS.md"
  [ -f "$f" ] || die "missing STATUS.md"
  ids=$(awk -F'|' '{gsub(/ /,"",$4); if ($4 ~ /^[0-9]+$/) print $4}' "$f")
  for id in $ids; do
    # job array: "COMPLETED:3 FAILED:1"
    st=$(sacct -X -n -P -j "$id" -o State | awk '{n[$1]++} END {for (s in n) printf (NR>1 ? "%s:%d " : "%s "), s, n[s]}')
    [ -n "$st" ] || continue
    awk -F'|' -v OFS='|' -v id="$id" -v st="${st% }" '{k=$4; gsub(/ /,"",k); if (k==id) $5=" " st " "} 1' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  done
  cat "$f"
  [ -n "$ids" ] && sacct -X -j "$(echo $ids | tr ' ' ,)" -o JobID,JobName%20,State,ExitCode,Elapsed
  ;;
*) die "usage: probe | new | submit | status" ;;
esac
