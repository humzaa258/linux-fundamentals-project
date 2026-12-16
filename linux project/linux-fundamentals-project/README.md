# Deploy and Harden a Portfolio Website on AWS

**Linux Fundamentals: Semester Project**
Hamza Ghafoor · BS Robotics & AI (4th semester) · Department of Intelligent Systems, The University of Lahore
Instructor: Umaira Ahmad Sial

My personal portfolio website (4 static HTML pages) runs in an **nginx Docker container** on an **AWS EC2 Ubuntu LTS server**. The server is hardened with SSH keys only, a UFW firewall, automatic updates, least privilege and a Lynis audit. Routine work is automated with **Bash scripts** and **cron**.

```
Internet user
   │
[AWS security group: SSH 22 from my IP only, HTTP 80]
   │
[EC2 Ubuntu LTS: UFW firewall, SSH keys only, automatic updates]
   │
[Docker container "portfolio-web": nginx:alpine serving site/ on port 80]
[cron + Bash: deploy.sh, healthcheck.sh (every 5 min), backup.sh (02:00)]
```

## Repository structure

```
linux-fundamentals-project/
├── site/                    # the website (copied into the Docker image)
│   ├── index.html           # Home: name, headline, introduction, skills
│   ├── about.html           # About: education, interests, skills table
│   ├── projects.html        # Projects: 3 project cards
│   ├── contact.html         # Contact: email, GitHub, LinkedIn
│   ├── style.css            # the one shared stylesheet
│   ├── health.txt           # contains "OK", read by healthcheck.sh
│   └── images/              # logo and illustrations (SVG)
├── scripts/
│   ├── deploy.sh            # build image, replace container, run health check
│   ├── healthcheck.sh       # curl /health.txt, expect HTTP 200, log result
│   └── backup.sh            # tar.gz of site/ into ~/backups, keep last 3
├── config/
│   ├── sshd-hardening.conf  # SSH settings (goes to /etc/ssh/sshd_config.d/)
│   └── crontab.txt          # the two cron jobs
├── docs/
│   └── HARDENING.md         # all 8 hardening steps with commands
├── evidence/                # screenshots and command outputs (no secrets)
├── Dockerfile
├── .dockerignore
├── .gitignore
├── README.md
└── project-report.md
```

## Build and run the container (any machine with Docker)

```bash
docker build -t mysite:1.0 .                     # build the image from the Dockerfile
docker run -d --name portfolio-web \
  --restart unless-stopped -p 80:80 mysite:1.0   # start the container
curl -I http://localhost                         # expect: HTTP/1.1 200 OK
curl http://localhost/health.txt                 # expect: OK
```

Or simply run `./scripts/deploy.sh`, which does all of this and the health check.

Useful container commands:

```bash
docker ps                      # running containers
docker logs portfolio-web      # nginx access/error log
docker stop portfolio-web      # stop the site
docker start portfolio-web     # start it again
docker images                  # list images (mysite:1.0)
```

## Deploy on AWS EC2 (Ubuntu LTS)

1. Launch an Ubuntu Server LTS instance (free-tier-eligible type, e.g. `t3.micro`) with a key pair.
   Security group inbound rules: **SSH 22 from My IP**, **HTTP 80 from anywhere**. Nothing else.
2. On your laptop: `chmod 400 key.pem` and `ssh -i key.pem ubuntu@PUBLIC_IP`
3. On the server:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y docker.io git curl
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu          # then log out and in again
git clone https://github.com/humzaa258/linux-fundamentals-project-ROLLNUMBER.git linux-fundamentals-project
cd linux-fundamentals-project
chmod 750 scripts/*.sh
./scripts/deploy.sh                     # build + run + health check
```

4. Open `http://PUBLIC_IP` in a browser.
5. Cron (`crontab -e`, lines from `config/crontab.txt`):

```cron
*/5 * * * * /home/ubuntu/linux-fundamentals-project/scripts/healthcheck.sh >> /home/ubuntu/logs/cron-healthcheck.log 2>&1
0 2 * * * /home/ubuntu/linux-fundamentals-project/scripts/backup.sh >> /home/ubuntu/logs/cron-backup.log 2>&1
```

## Scripts

| Script | What it does | Exit codes |
|--------|--------------|------------|
| `deploy.sh [TAG]` | builds `mysite:TAG` (default 1.0), stops + removes `portfolio-web`, runs the new container with `--restart unless-stopped -p 80:80`, then runs `healthcheck.sh` | 0 ok · 1 usage/prerequisite · 2 build failed · 3 stop/remove failed · 4 run failed · 5 health check failed |
| `healthcheck.sh [BASE_URL]` | `curl` reads the HTTP status of `/health.txt` and writes one line to `~/logs/healthcheck.log` | 0 = HTTP 200 · 1 = anything else · 2 = wrong usage |
| `backup.sh [FOLDER]` | `~/backups/site-backup-YYYYMMDD-HHMMSS.tar.gz`, checks the archive, keeps the newest 3 | 0 ok · 1 usage/source missing · 2 tar failed · 3 archive broken |

Every script has a shebang, explanatory comments, input checks, errors on stderr (`>&2`) and permission `750`.

Test a failure: `docker stop portfolio-web; ./scripts/healthcheck.sh; echo $?` prints `1`.

## Hardening measures (details in `docs/HARDENING.md`)

1. **Updates:** `apt upgrade` and `unattended-upgrades` install security updates automatically.
2. **SSH:** `PermitRootLogin no`, `PasswordAuthentication no` (key-only), set in `/etc/ssh/sshd_config.d/00-hardening.conf`, tested with `sshd -t` before reload.
3. **UFW:** default deny incoming, allow outgoing, allow only OpenSSH (22) and 80/tcp.
4. **Open ports:** checked with `ss -tulpn`. Docker publishes only port 80, because Docker can bypass UFW.
5. **Minimal system:** unused services disabled and unneeded packages removed (listed in the report).
6. **Login monitoring:** `grep | awk | sort | uniq -c` over `/var/log/auth.log` shows failed logins per source IP.
7. **Least privilege:** key `400`, scripts `750`, no secrets in Git (`.gitignore`) or in the image (`.dockerignore`).
8. **Lynis audit:** hardening index recorded; SSH-7408 applied (`MaxAuthTries 3`, `X11Forwarding no`).

## Security notes

- No `.pem` file, password, AWS key or `.env` file is committed. See `.gitignore`.
- The website contains only public information (no phone number or address).
