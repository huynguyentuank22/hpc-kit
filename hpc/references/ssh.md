# Keeping SSH Connections Reliable on HPC

Two separate concerns: keeping the **SSH connection** alive, and keeping **work** alive if the connection drops.

## 1. General Config (Windows, Linux, macOS)

File: `~/.ssh/config` (Windows: `%USERPROFILE%\.ssh\config`). Add missing blocks or lines after user approval; never overwrite existing values.

```
Host <alias>
    HostName <address>
    Port <port>
    User <username>
    IdentityFile ~/.ssh/id_ed25519_<cluster>
    IdentitiesOnly yes
    ServerAliveInterval 60
    ServerAliveCountMax 3
    ConnectTimeout 15
```

Generate key: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_<cluster>` (**use a passphrase**). Upload `.pub` as required by the cluster. The user enters passwords and passphrases themselves.

## 2. By OS

### Linux, macOS: Connection Multiplexing

Add to the `Host` block, then `mkdir -p ~/.ssh/cm`:

```
    ControlMaster auto
    ControlPath ~/.ssh/cm/%C
    ControlPersist 10m
```

The first connection authenticates normally; subsequent commands reuse the socket almost instantly.
- Check: `ssh -O check <alias>`
- Stuck socket: `ssh -O exit <alias>` and reconnect.

Cache passphrase: Linux `ssh-add ~/.ssh/id_ed25519_<cluster>`; macOS `ssh-add --apple-use-keychain ~/.ssh/id_ed25519_<cluster>`.

### Windows

Built-in Windows OpenSSH **does not support `ControlMaster`**—do not add those lines.
- Batch multiple commands into a single SSH call.
- For commands with complex quoting, write a script and pipe via stdin:
  ```powershell
  Get-Content check.sh -Raw -Encoding UTF8 | ssh <alias> "tr -d '\r' | bash -s"
  ```
  PowerShell 5.1 defaults pipes to ASCII: for non-ASCII scripts, pass `-Encoding UTF8` when reading and set `$OutputEncoding = [Text.UTF8Encoding]::new($false)` beforehand.
- Cache passphrase (run once in an elevated PowerShell): `Set-Service ssh-agent -StartupType Automatic; Start-Service ssh-agent`, then run `ssh-add` as your regular user.

## 3. Keeping Work Alive Across Disconnects

| Task | How |
|---|---|
| Experiments, training, heavy compute | `sbatch` (PBS: `qsub`), never inside an interactive SSH session |
| Interactive shell on a compute node | `tmux` on the login node, then `salloc` (if allowed) |
| Large file transfers | `rsync -a --partial --info=progress2` (rerun to resume) |
| Long lightweight tasks on login node (downloads, env setup) | `tmux`, or `nohup <cmd> > log 2>&1 < /dev/null &` |

Older macOS `rsync` lacks `--info=progress2`; use `--progress`. Windows has no built-in `rsync`; use WSL or Git's `scp` (not resumable).

## 4. Rules for Agents

- Always pass `-o BatchMode=yes` in automated commands so SSH never hangs on a password prompt.
- Never run `srun` or interactive shells inside a one-shot SSH command; the session can hang.
- On connection failure: retry at most twice, at least 30 seconds apart, then report to the user. Rapid retries can trigger an IP ban.
- If the cluster asks for a password, 2FA, or VPN: stop and ask the user. Never bypass or store passwords.
- Never disable host key checking. If a host key changes, warn the user; never delete `known_hosts` on your own.
- Never copy private keys to another machine without explicit user consent.
