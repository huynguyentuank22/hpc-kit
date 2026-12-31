# Cross-Cluster Lessons Learned

- 2026-12-30 [ssh]: `$HOME` inside a double-quoted `ssh "..."` command expands on the local machine -> wrap in single quotes or escape as `\$HOME`
- 2026-12-31 [curl]: `curl` without timeouts can hang for minutes on an unresponsive host, blocking download queues -> always pass `--connect-timeout` and `--speed-limit`/`--speed-time`
- 2026-12-31 [storage]: Before downloading large public datasets, check shared/read-only dataset directories on the cluster first to avoid duplicating data in home
- 2026-12-31 [powershell]: For remote shell loops from PowerShell, pass SSH commands in a single-quoted here-string (`@' ... '@ | ssh ...`); interpolating remote `$variables` in double quotes corrupts the command
- 2026-12-31 [powershell]: PowerShell `-match`/`-notmatch` on captured SSH output arrays returns filtered elements rather than a scalar boolean -> join the output (`-join "\n"`) before checking job state
- 2026-12-31 [nfs]: `df` reports total filesystem space, not per-user NFS quota -> probe writable space with `dd if=/dev/zero of=probe bs=1M count=100 && rm probe` (fallocate fails with "Operation not supported" on the NFS home /home/huynguyentuan; evidence: fallocate test 2026-12-31)
- 2026-12-31 [python]: prepared.parquet timestamps are timestamp[us] under pandas 3.1; astype('int64') returns microseconds, so /1e9 gives a value 1000x too small (submit_epoch 1614524.4 for 2021-02-28 15:00 UTC) -> use (ts - pd.Timestamp(0, tz='UTC')) // pd.Timedelta(1, 'us') for epoch integers (evidence: srun schema/value check 2026-12-31)
- 2026-12-31 [ssh]: an ssh call that exceeds the tool timeout returns no output; a `sleep` of 600 in one tool call also gets killed -> poll with sleep <=90 and `timeout 50 ssh` (evidence: job 20526 polling)
- 2026-12-31 [ssh]: `pkill -f <pattern>` run inside `ssh host '...'` matches the remote shell's own command line and kills the ssh session (exit 255) -> find PIDs with `pgrep -u $USER -f "bash script.sh"` and kill them by PID, or check `ps -u $USER -o pid,args | grep script`(evidence: stopping submit_matrix.sh on gitc, 2026-12-31)
