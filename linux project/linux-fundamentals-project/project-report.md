---
title: "Deploy and Harden Your Portfolio Website on AWS"
subtitle: "Linux Fundamentals: Semester Project Report"
author: "Hamza Ghafoor · Roll No. [FILL: ROLL NUMBER]"
date: "[FILL: submission date]"
---

<!--
  HOW TO USE THIS TEMPLATE (delete this comment before submitting)
  - Replace every [FILL: ...] with your real value.
  - Replace every [SCREENSHOT: ...] box with your real screenshot from evidence/.
  - Do not write that something worked until you have actually done it and seen it.
  - Export as PDF named ROLLNUMBER_project_report.pdf (4–6 pages).
-->

| | |
|---|---|
| **Student** | Hamza Ghafoor |
| **Roll number** | [FILL] |
| **Program** | BS Robotics & AI (BSRAI), 4th Semester |
| **Department** | Department of Intelligent Systems, Faculty of Information Technology, The University of Lahore |
| **Course** | Linux Fundamentals |
| **Instructor** | Umaira Ahmad Sial |
| **GitHub repository** | [FILL: https://github.com/humzaa258/linux-fundamentals-project-ROLLNUMBER] |
| **Public IP at submission** | [FILL: x.x.x.x] |

# 1. Introduction

In robotics and AI teams, dashboards and websites almost never run on a laptop. They run on Linux servers in the cloud, packaged in containers, protected by firewalls and maintained by scripts. In this project I did this whole job on a small scale. I launched an Ubuntu server on AWS EC2, ran my personal portfolio website inside a Docker container, hardened the server, and automated deployment, health checks and backups with Bash scripts and cron.

# 2. Project Objectives

1. Launch an AWS EC2 Linux server and connect to it securely with an SSH key and a security group.
2. Package a static portfolio website in a Docker image (`mysite:1.0`) and run it in a container.
3. Harden the server: updates, SSH settings, firewall, open ports, minimal services, login monitoring, least privilege and an audit.
4. Write Bash scripts with input checks and exit codes, and schedule them with cron.
5. Keep the project in Git and GitHub with clear documentation and no secrets.

# 3. Portfolio Website

The website introduces me as a future Robotics and AI engineer. It is built with static HTML and one shared CSS file, with no frameworks and no JavaScript.

| Page | Content |
|------|---------|
| `index.html` (Home) | Name, headline "Future Robotics & AI Engineer", short introduction, focus areas, skills list |
| `about.html` (About) | Education timeline, current coursework, interests, skills table |
| `projects.html` (Projects) | Three project cards with description, image and tools |
| `contact.html` (Contact) | Email, GitHub and LinkedIn links; no phone number or address |

- **Skills section:** Linux, Bash, Git & GitHub, Docker, nginx, AWS EC2, Python, HTML & CSS (8 skills).
- **Images:** an SVG logo, a robotic-arm illustration and a project diagram in `site/images/`.
- **Responsive design:** CSS Grid and media queries. On phones the navigation becomes a menu button, built with pure CSS.
- **health.txt:** contains `OK` and is read by `healthcheck.sh`.

[SCREENSHOT: 08-browser-public-ip.png: the Home page opened at http://PUBLIC_IP]

# 4. AWS EC2 Deployment (R1)

| Setting | Value |
|---------|-------|
| AMI | [FILL: e.g. Ubuntu Server 24.04 LTS] |
| Instance type | [FILL: e.g. t3.micro (free-tier eligible)] |
| Region | [FILL] |
| Key pair | [FILL: name].pem, permission 400, never shared |
| Security group | SSH 22 from my IP only ([FILL: x.x.x.x/32]), HTTP 80 from anywhere, nothing else |
| Login user | `ubuntu` (with sudo), not root |

```bash
chmod 400 key.pem
ssh -i key.pem ubuntu@[FILL: PUBLIC_IP]
```

[SCREENSHOT: 01-ec2-instance.png and 02-security-group.png]

[SCREENSHOT: 03-ssh-login.png and 04-key-permissions.png]

# 5. Docker Implementation (R2)

Docker was installed from the Ubuntu repositories. The service was enabled, and the `ubuntu` user was added to the `docker` group:

```bash
sudo apt install -y docker.io
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu
```

**Dockerfile.** The image starts from the small `nginx:alpine` image and copies `site/` into nginx's web folder:

```dockerfile
FROM nginx:alpine
COPY site/ /usr/share/nginx/html/
EXPOSE 80
```

**.dockerignore** keeps `.git`, `*.pem`, `.env`, logs, scripts and documentation out of the image.

```bash
docker build -t mysite:1.0 .
docker run -d --name portfolio-web --restart unless-stopped -p 80:80 mysite:1.0
curl -I http://localhost
```

`--restart unless-stopped` starts the container again after a reboot or crash, unless I stopped it myself. `-p 80:80` publishes only port 80.

[SCREENSHOT: 05-docker-build.png, 06-docker-images-ps.png, 07-curl-localhost.png]

# 6. Bash Scripts and cron Automation (R3)

All scripts are in `scripts/`. Each has a `#!/bin/bash` shebang, comments, input validation, error messages on stderr and permission `750`.

| Script | Main steps | Exit codes |
|--------|------------|------------|
| `deploy.sh` | check Docker and files → `docker build` → stop and remove old container → `docker run` → `healthcheck.sh` (5 tries) | 0 ok, 1 usage, 2 build, 3 stop/rm, 4 run, 5 health |
| `healthcheck.sh` | `curl -s -o /dev/null -w '%{http_code}'` on `/health.txt` → log line with date and result | 0 = HTTP 200, 1 = failure, 2 = usage |
| `backup.sh` | `tar -czf ~/backups/site-backup-<timestamp>.tar.gz` → verify with `tar -tzf` → delete all but newest 3 | 0 ok, 1 usage, 2 tar, 3 broken archive |

**Failure test:** with the container stopped, `./scripts/healthcheck.sh; echo $?` printed `[FILL: real value]`.

**cron jobs** (`crontab -l`):

```cron
*/5 * * * * /home/ubuntu/linux-fundamentals-project/scripts/healthcheck.sh >> /home/ubuntu/logs/cron-healthcheck.log 2>&1
0 2 * * * /home/ubuntu/linux-fundamentals-project/scripts/backup.sh >> /home/ubuntu/logs/cron-backup.log 2>&1
```

Full paths are used because cron runs with a very small `PATH` and does not start in my project folder.

[SCREENSHOT: 11-deploy-run.png, 13-healthcheck-fail.png, 14-backup.png, 15-crontab.png, 16-logs.png]

# 7. Server Hardening (R4)

**Safe order used:** I kept one SSH session open, tested key login in a second session, ran `sshd -t` before every reload, and allowed SSH in UFW before enabling it.

| # | Measure | Command(s) | Result / evidence |
|---|---------|------------|-------------------|
| 1 | Updates + unattended-upgrades | `apt upgrade`, `dpkg-reconfigure -plow unattended-upgrades` | [FILL: both values "1" in 20auto-upgrades] |
| 2 | SSH hardening | `/etc/ssh/sshd_config.d/00-hardening.conf`, `sshd -t`, `systemctl reload ssh` | [FILL: `sshd -T` shows permitrootlogin no, passwordauthentication no] |
| 3 | UFW firewall | `ufw default deny incoming`, `allow outgoing`, `allow OpenSSH`, `allow 80/tcp`, `enable` | [FILL: status verbose output] |
| 4 | Only needed ports | `ss -tulpn`, `docker ps` | [FILL: 22 and 80 public; 53/323 only on localhost] |
| 5 | Remove/disable | [FILL: e.g. disabled multipathd (no SAN storage), purged telnet (unencrypted)] | [FILL: before/after service count] |
| 6 | Login monitoring | `grep … auth.log \| awk … \| sort \| uniq -c \| sort -rn` | [FILL: top source IPs / user names] |
| 7 | Least privilege | `chmod 400 key.pem`, `chmod 750 scripts/*.sh`, `.gitignore`, `.dockerignore` | [FILL: ls -l output] |
| 8 | Lynis | `lynis audit system`; applied [FILL: e.g. SSH-7408: MaxAuthTries 3, X11Forwarding no] | Hardening index [FILL: before] → [FILL: after] |

**Why Docker matters for the firewall:** ports published with `-p` get their own iptables rules, which are checked before UFW's rules. So I publish only port 80, and the AWS security group is a second layer.

[SCREENSHOT: 21-sshd, 22-ufw, 23-ports, 25-failed-logins, 27-lynis (one per item, cropped)]

# 8. Git and GitHub (R5)

The repository contains `site/`, `Dockerfile`, `.dockerignore`, `scripts/`, `config/`, `docs/`, `README.md` and `.gitignore` (with `*.pem`, `.env`, `*.log`). I made [FILL: number] commits over the week.

[SCREENSHOT: 30-git-log.txt: `git log --oneline` and `git status`]

# 9. Problems Encountered and Solutions

> Write only problems you really met. Some examples of common ones are given below. Keep the ones that happened, add your own, and delete the rest.

| Problem | Cause | Solution |
|---------|-------|----------|
| [FILL e.g. `docker: permission denied … docker.sock`] | user not yet in the docker group in the current session | `sudo usermod -aG docker ubuntu`, then log out and in |
| [FILL e.g. SSH timed out from another network] | security group allows SSH only from my old IP | updated the inbound rule to "My IP" |
| [FILL e.g. `UNPROTECTED PRIVATE KEY FILE`] | key permissions too open | `chmod 400 key.pem` |
| [FILL] | [FILL] | [FILL] |

# 10. Conclusion and Learning Outcomes

[FILL: write 5–8 sentences in your own words. Suggested points: what you can now do on a Linux server, the most important security lesson (for example the safe order for SSH and the firewall), why containers make deployment repeatable, how exit codes let scripts and cron work together, and what you would improve next (for example HTTPS with a domain name).]
