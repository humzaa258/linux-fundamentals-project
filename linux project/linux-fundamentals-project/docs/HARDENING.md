# Server Hardening (R4) — Commands, Order and Evidence

All commands run on the EC2 server as the normal user **ubuntu** (with `sudo` where needed).
For every item, save the command **and its output** into `evidence/` (screenshot or text file).

> **Do not lock yourself out.** Follow the order on this page exactly.
>
> 1. Keep your **current SSH session open** the whole time.
> 2. Before any SSH or firewall change, open a **second terminal** and log in again. That proves key login works.
> 3. **Allow SSH in UFW before you enable UFW.**
> 4. Run `sudo sshd -t` (test the config) **before** `systemctl reload ssh`.
> 5. After each change, test a **new** login in a third window before you close the old ones.
>
> If something goes wrong, the old session is still open and you can undo the change.

Tip: save output to a file and view it, for example
`sudo ufw status verbose | tee ~/linux-fundamentals-project/evidence/03-ufw-status.txt`

---

## Item 1 — System updates and automatic security updates

```bash
sudo apt update                       # download the latest package lists
apt list --upgradable                 # EVIDENCE (before): what can be updated
sudo apt upgrade -y                   # install all updates
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades   # choose "Yes"
cat /etc/apt/apt.conf.d/20auto-upgrades           # EVIDENCE: both values should be "1"
systemctl status unattended-upgrades --no-pager   # EVIDENCE: active (running)
apt list --upgradable                              # EVIDENCE (after): list is (almost) empty
```

Expected content of `20auto-upgrades`:

```
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
```

If `apt upgrade` installed a new kernel, the server will ask for a restart. Use `sudo reboot`, wait one minute, then connect again.

**Why:** most attacks use known bugs that already have a fix. Updates close those holes automatically.

---

## Item 2 — SSH: no root login, no passwords

**Step 2a – prove key login works (do this first).**
You are already logged in with `ssh -i key.pem ubuntu@PUBLIC_IP`, so your key works.
Open a **second** terminal and log in again the same way. Keep both open.

**Step 2b – look at the current settings.**

```bash
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'   # EVIDENCE (before)
ls /etc/ssh/sshd_config.d/
```

**Step 2c – create our hardening file.** sshd uses the **first** value it reads. Files in `sshd_config.d/` are read in alphabetical order, so `00-` is read before Ubuntu's `50-`/`60-` files.

```bash
sudo tee /etc/ssh/sshd_config.d/00-hardening.conf > /dev/null <<'EOF'
# SSH hardening - Linux Fundamentals project
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
EOF
```

**Step 2d – test, then reload.**

```bash
sudo sshd -t && echo "config OK"        # MUST print "config OK". If it shows an error, fix the file first.
sudo systemctl reload ssh               # apply the new settings (existing sessions stay open)
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'   # EVIDENCE (after)
```

Expected:

```
permitrootlogin no
passwordauthentication no
```

**Step 2e – test a NEW login** from a third terminal on your laptop: `ssh -i key.pem ubuntu@PUBLIC_IP`.
Only close the old sessions after this works.

**Why:** `root` is the name every attacker tries first. Passwords can be guessed, but a private key file cannot.

---

## Item 3 — UFW firewall

**The order is important: allow SSH first, then enable.**

```bash
sudo ufw status                          # probably "inactive"
sudo ufw default deny incoming           # block everything coming in...
sudo ufw default allow outgoing          # ...but allow the server to reach out (updates, GitHub)
sudo ufw allow OpenSSH                   # port 22  <-- BEFORE enabling!
sudo ufw allow 80/tcp                    # port 80 for the website
sudo ufw show added                      # check: you must see OpenSSH and 80/tcp
sudo ufw enable                          # answer "y"
sudo ufw status verbose                  # EVIDENCE
```

Expected (`ufw status verbose`):

```
Status: active
Default: deny (incoming), allow (outgoing), deny (routed)
To                         Action      From
--                         ------      ----
22/tcp (OpenSSH)           ALLOW IN    Anywhere
80/tcp                     ALLOW IN    Anywhere
...the same two rules for (v6)
```

Now open a new SSH session to confirm you can still log in.

**Why two firewalls?** The AWS security group filters traffic **before** it reaches the server. UFW filters **on** the server. This is "defence in depth": if one is misconfigured, the other still protects you.

---

## Item 4 — Only the needed ports are open

```bash
sudo ss -tulpn                                  # EVIDENCE: list of listening ports
docker ps --format 'table {{.Names}}\t{{.Ports}}'   # EVIDENCE: only 0.0.0.0:80->80/tcp
```

What you should see in `ss`:

| Port | Program | Why it is OK |
|------|---------|--------------|
| 22   | sshd / systemd (ssh.socket) | remote login with keys |
| 80   | docker-proxy | our website container |
| 53 on 127.0.0.53 | systemd-resolved | DNS, local only (127.x), not reachable from outside |
| 323 on 127.0.0.1 / ::1 | chronyd | time sync, local only |
| 68 (UDP) | systemd-networkd | DHCP client to get the IP address |

**Docker can bypass UFW.** When you publish a port with `-p`, Docker writes its own iptables rules, and those rules are checked **before** UFW's. A container published on, for example, `-p 8080:80` would be reachable from the internet even though UFW never allowed 8080. The protection is to publish **only** port 80 (which we allow anyway) and to keep the AWS security group limited to 22 and 80.

---

## Item 5 — Remove unnecessary packages and disable unused services

```bash
systemctl list-units --type=service --state=running > ~/services-before.txt
cat ~/services-before.txt                       # EVIDENCE (before)
```

Read the list. The table below shows typical candidates on an Ubuntu EC2 server. **Only act on the ones that appear in your list.**

| Candidate | Why it is not needed here | Command |
|-----------|---------------------------|---------|
| `multipathd` | manages multipath storage (SAN). Our EC2 instance has one simple EBS disk. | `sudo systemctl disable --now multipathd.service multipathd.socket` |
| `ModemManager` | controls mobile/3G modems. A cloud server has no modem. | `sudo systemctl disable --now ModemManager` |
| `udisks2` | auto-mounts USB disks for desktops. No USB on a cloud server. | `sudo systemctl disable --now udisks2` |

Packages: remove old clients that send data **unencrypted**, and leftovers.

```bash
dpkg -l | grep -E '^ii\s+(telnet|inetutils-telnet|ftp|tnftp|rsh-client)\s'   # which are installed?
sudo apt purge telnet ftp          # only names that were listed above
sudo apt autoremove --purge -y     # remove packages nobody needs anymore
```

> When `apt purge` shows "The following packages will be REMOVED", read the list. If it wants to remove many packages or `ubuntu-server`, answer **n** and skip that package.

```bash
systemctl list-units --type=service --state=running > ~/services-after.txt
diff ~/services-before.txt ~/services-after.txt  # EVIDENCE (after): what changed
```

In your report, write down **what** you removed or disabled and **why**, using the table above.

**Why:** every running program is a possible way in. If a service is not running, it cannot be attacked.

---

## Item 6 — Monitor failed SSH logins

To have something to analyse, make a few failed attempts **from your laptop**. Use a user name that does not exist:

```bash
ssh -i key.pem hacker@PUBLIC_IP     # will be refused - that's the point
ssh -i key.pem admin@PUBLIC_IP
```

Then on the server:

```bash
# 1) all failed / invalid login lines
sudo grep -E 'Failed password|Invalid user' /var/log/auth.log

# 2) EVIDENCE: the source IP addresses with the most failed attempts
sudo grep -E 'Failed password|Invalid user' /var/log/auth.log \
  | awk '{for (i = 1; i <= NF; i++) if ($i == "from") print $(i+1)}' \
  | sort | uniq -c | sort -rn | head -10

# 3) EVIDENCE: which user names attackers tried
sudo grep 'Invalid user' /var/log/auth.log \
  | awk '{for (i = 1; i <= NF; i++) if ($i == "user") print $(i+1)}' \
  | sort | uniq -c | sort -rn | head -10
```

How the pipeline works:

| Part | What it does |
|------|--------------|
| `grep -E '...'` | keeps only lines about failed logins |
| `awk '{...}'` | finds the word `from` in each line and prints the next word (the IP address) |
| `sort` | puts equal IPs next to each other |
| `uniq -c` | counts each group of equal lines |
| `sort -rn` | sorts by that count, biggest first (`-n` numeric, `-r` reverse) |
| `head -10` | shows the top 10 |

Alternative source (systemd journal): `sudo journalctl -u ssh --no-pager | grep -E 'Failed password|Invalid user'`

---

## Item 7 — Least privilege permissions

On **your laptop** (where the key lives):

```bash
chmod 400 key.pem        # owner can read, nobody else can do anything
ls -l key.pem            # EVIDENCE: -r-------- 1 you you ... key.pem
```

On the **server**:

```bash
cd ~/linux-fundamentals-project
chmod 750 scripts/*.sh   # owner rwx, group r-x, others nothing
ls -l scripts/           # EVIDENCE: -rwxr-x--- ... deploy.sh
cat .gitignore           # EVIDENCE: *.pem, .env, *.log are listed
cat .dockerignore        # EVIDENCE: .git, *.pem, .env, *.log are listed
git ls-files | grep -Ei '\.pem$|\.env$|\.key$' || echo "no secrets tracked by git"   # EVIDENCE
docker run --rm mysite:1.0 find /usr/share/nginx/html -type f   # EVIDENCE: only website files in the image
```

What the numbers mean: `r = 4`, `w = 2`, `x = 1`. Each digit adds these up for **owner / group / others**.
- `400` → owner `r--`, group `---`, others `---`
- `750` → owner `rwx`, group `r-x`, others `---`

SSH refuses to use a private key that other users can read. That is why `400` is required.

---

## Item 8 — Security audit with Lynis

```bash
sudo apt install -y lynis
sudo lynis audit system | tee ~/lynis-before.txt              # takes 1-2 minutes
sudo grep hardening_index /var/log/lynis-report.dat           # EVIDENCE: e.g. hardening_index=6x
sudo grep '^suggestion' /var/log/lynis-report.dat | head -30  # list of suggestions
```

**Apply at least one suggestion.** Suggestion **SSH-7408** is almost always on the list for Ubuntu. Here is how to apply part of it:

```bash
sudo tee -a /etc/ssh/sshd_config.d/00-hardening.conf > /dev/null <<'EOF'
# Lynis SSH-7408 suggestions
MaxAuthTries 3
X11Forwarding no
EOF
sudo sshd -t && sudo systemctl reload ssh
sudo sshd -T | grep -E 'maxauthtries|x11forwarding'           # EVIDENCE: maxauthtries 3, x11forwarding no
```

Then test a **new** SSH login again, and run Lynis a second time:

```bash
sudo lynis audit system | tee ~/lynis-after.txt
sudo grep hardening_index /var/log/lynis-report.dat           # EVIDENCE: compare with before
```

Other easy suggestions you can choose instead:
- **BANN-7126 / BANN-7130**: add a legal warning banner to `/etc/issue` and `/etc/issue.net`.
- **PKGS-7370**: `sudo apt install debsums` (checks installed files for changes).

Write the **suggestion ID**, the **change** you made and the **index before/after** in your report.
Do not copy `/var/log/lynis-report.dat` into Git, because it describes your server in detail.

---

## Final check (run before the viva)

```bash
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'
sudo ufw status verbose
sudo ss -tulpn
docker ps
crontab -l
tail -5 ~/logs/healthcheck.log
ls -l ~/backups
```
## Additional Security Measures

- Disabled unnecessary multipathd service.
- Configured automatic security updates.
- Restricted SSH login attempts to 3.
- Disabled X11 forwarding.
- Enabled UFW firewall with default deny incoming policy.
- Allowed only required SSH and HTTP traffic.
- Reviewed open network ports using ss.
