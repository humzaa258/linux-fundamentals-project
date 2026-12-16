# Evidence folder

Put your **real** screenshots (`.png`) and command outputs (`.txt`) here.
**Never** put your `.pem` key, passwords or AWS access keys here.
Before you take a screenshot, blur or crop any secret.

Suggested file names (the number = order in the report):

| File | What to capture | Requirement |
|------|-----------------|-------------|
| `01-ec2-instance.png` | EC2 console: instance details (type, AMI, state, public IP) | R1 |
| `02-security-group.png` | Security group inbound rules (22 from My IP, 80) | R1 |
| `03-ssh-login.png` | `ssh -i key.pem ubuntu@PUBLIC_IP` working | R1 |
| `04-key-permissions.png` | `ls -l key.pem` showing `-r--------` | R1 / R4-7 |
| `05-docker-build.png` | `docker build` output | R2 |
| `06-docker-images-ps.png` | `docker images` and `docker ps` | R2 |
| `07-curl-localhost.png` | `curl -I http://localhost` | R2 |
| `08-browser-public-ip.png` | the site at `http://PUBLIC_IP` (laptop) | R2 |
| `09-phone.png` | the site on your phone | R2 |
| `10-scripts-ls.png` | `ls -l scripts/` (permissions 750) | R3 / R4-7 |
| `11-deploy-run.png` | `./scripts/deploy.sh; echo $?` | R3 |
| `12-healthcheck-ok.png` | `./scripts/healthcheck.sh; echo $?` → 0 | R3 |
| `13-healthcheck-fail.png` | `docker stop portfolio-web; ./scripts/healthcheck.sh; echo $?` → 1 | R3 |
| `14-backup.png` | `./scripts/backup.sh` and `ls -l ~/backups` (3 files) | R3 |
| `15-crontab.png` | `crontab -l` | R3 |
| `16-logs.png` | `tail ~/logs/healthcheck.log ~/logs/cron-*.log` | R3 |
| `20-updates.txt` | `apt list --upgradable`, `cat /etc/apt/apt.conf.d/20auto-upgrades` | R4-1 |
| `21-sshd.txt` | `sudo sshd -T \| grep -E 'permitrootlogin\|passwordauthentication'` | R4-2 |
| `22-ufw.txt` | `sudo ufw status verbose` | R4-3 |
| `23-ports.txt` | `sudo ss -tulpn` and `docker ps` | R4-4 |
| `24-services-before.txt` / `24-services-after.txt` | `systemctl list-units --type=service --state=running` | R4-5 |
| `25-failed-logins.txt` | grep/awk/sort/uniq pipeline output | R4-6 |
| `26-gitignore-dockerignore.txt` | `cat .gitignore .dockerignore` | R4-7 |
| `27-lynis-before.txt` / `27-lynis-after.txt` | hardening index and the change you applied | R4-8 |
| `30-git-log.txt` | `git log --oneline` and `git status` | R5 |

Example to save a command's output into a file:

```bash
sudo ufw status verbose | tee ~/linux-fundamentals-project/evidence/22-ufw.txt
```
