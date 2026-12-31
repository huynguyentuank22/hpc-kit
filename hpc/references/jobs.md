# Running Jobs, Handling Failures, and Handover

## 1. Status File (So the Next Session Isn't Blind)

`<project_dir>/STATUS.md`. `hpc.sh submit` appends a row automatically; you fill in purpose, status, and results. Update **right after submitting** and after every check—do not wait until the end of the session.

| Run | Purpose | Job ID | Status | Output location | Next step |
|---|---|---|---|---|---|

When resuming mid-project, read this file first, then cross-check `squeue -u $USER` and `sacct`. If the file is missing, query by job name and date instead of dumping full history:
`sacct -u $USER -S <date> -X --name=<name> -o JobID,JobName,State,Submit,WorkDir%80`

## 2. Parallelism Without Waste

- Run independent experiments in parallel using a job array `--array=1-N%K`, keeping `K` within cluster limits and leaving headroom for the user's other work.
- Run 1 smoke-test task first, measure runtime and memory, then request resources for the full array. Match `OMP_NUM_THREADS` to `--cpus-per-task`.
- If a job is shorter than the cluster's sampling interval (typically 30s), `MaxRSS` is inaccurate; measure inside the script (`/usr/bin/time -v`).
- Never assume the cluster kills jobs exceeding `--mem`; some clusters do not enforce it.
- Batch very short, numerous tasks into fewer jobs.
- Stuck `PENDING`? Check the reason with `squeue -j <id> -o "%i %T %r"` before changing anything.

## 3. Failed Jobs

Inspect per-task status: `sacct -j <id> -X -o JobID,State,ExitCode,Elapsed,Timelimit,ReqMem`, then read the log of the specific failed task.

| State | Likely cause | Action |
|---|---|---|
| `TIMEOUT` | Insufficient time | Increase `--time` or add checkpointing |
| `OUT_OF_MEMORY`, `Killed` in log | Insufficient RAM | Increase `--mem` based on measured usage |
| `FAILED` | Code, data, or env error | Read the traceback |
| `NODE_FAIL` | Node failure | Rerun the task |

- Rerun only the failed tasks (`--array=3,7`) in a new directory `<run>_rerun<n>/`, copying the exact script, code, and config used.
- You may fix issues (resources, environment, code) yourself and report back. Record in `run.md`: what failed, what changed (diff), and which tasks ran with which version.
- If a fix changes the **meaning of results** (experiment parameters, data, seed, formula), highlight it at the top of your report. If a code fix affects already-completed tasks, rerun the whole batch. If the right value cannot be inferred, ask instead of guessing.
- A task is done only when `COMPLETED` **and** its output is valid. Empty or truncated files do not count.
- When merging results, record which directory each task came from.

## 4. GPU Training & Long Runs

- Save checkpoints periodically and auto-resume on startup. Test resuming once before launching a long run.
- For runs exceeding walltime, chain jobs with `sbatch --dependency=afterany:<id>` and stop once the target step is reached.
- Write checkpoints to a temporary file and atomically rename so a mid-write kill does not corrupt the checkpoint.

## 5. Environments

1. Check the Software section in cluster notes and reuse an existing environment if available.
2. If creating a new one, check `module avail`, Python, and CUDA versions **on a compute node** (they may differ from the login node).
3. Use one environment per project with pinned versions (lock file or `requirements.txt`).
4. Verify with a short job on the target node type: test library imports and GPU visibility.
5. Record working setup commands in the cluster notes. If two attempts fail, report to the user.

## 6. Large Data

- Many small files on network storage are slow: archive them, copy to node-local storage (`$TMPDIR` or `/tmp`), and copy results back before the job exits.
- Never have multiple jobs write to the same output file concurrently.
