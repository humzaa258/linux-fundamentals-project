# Viva Preparation — Linux Fundamentals Project

The viva is **10 marks, about 8–10 minutes**. The examiner wants to see that **you** understand every file. Read Part 1 until you can say it in your own words. Practise Part 2 on the real server. Use Part 3 to test yourself.

---

## Part 1 — The whole project in simple words

> "I built a small version of what real robotics and AI companies do with their software.
>
> **The website.** I made a portfolio of four HTML pages (Home, About, Projects, Contact) with one shared CSS file and a `health.txt` file containing `OK`.
>
> **The server.** On AWS I launched an EC2 virtual machine running Ubuntu LTS. I log in only as the normal user `ubuntu`, with my private SSH key. The key file has permission 400. The AWS security group is a firewall in front of the server. It lets in SSH only from my IP and HTTP on port 80 from everyone.
>
> **The container.** Instead of installing a web server directly, I put the site in a Docker image. My Dockerfile starts from `nginx:alpine`, a tiny Linux with the nginx web server, and copies my `site/` folder into nginx's web folder. I build it as `mysite:1.0` and run it as a container named `portfolio-web`, with `-p 80:80` so the server's port 80 goes to the container's port 80. `--restart unless-stopped` brings it back after a reboot.
>
> **The scripts.** `deploy.sh` rebuilds the image, replaces the old container and then runs `healthcheck.sh`. `healthcheck.sh` uses curl to ask for `/health.txt`. If the answer is HTTP 200, it exits with 0; otherwise it exits with 1. It writes a log line either way. `backup.sh` makes a dated `.tar.gz` of the site in `~/backups` and keeps only the newest three. Cron runs the health check every 5 minutes and the backup every night at 02:00.
>
> **The hardening.** I updated the system and turned on automatic security updates. I disabled root login and password login for SSH. I enabled UFW with deny-incoming, allowing only SSH and HTTP. I checked open ports with `ss`. I removed things I don't need. I counted failed logins with grep, awk, sort and uniq. I used least-privilege permissions. Finally, I audited the server with Lynis and applied one of its suggestions.
>
> **Git.** Everything except secrets is in GitHub. `.gitignore` blocks `.pem`, `.env` and logs, and `.dockerignore` keeps them out of the image."

---

## Part 2 — Live demo script (practise this exactly)

**Live demo (2 marks): the portfolio answers from outside, and you start, stop and check the container**
```bash
ssh -i hamza-key.pem ubuntu@PUBLIC_IP
docker ps                         # container is Up, 0.0.0.0:80->80/tcp
# show http://PUBLIC_IP on your phone
docker stop portfolio-web         # site goes down (refresh phone -> error)
docker start portfolio-web        # site comes back
docker logs --tail 5 portfolio-web
curl -I http://localhost
```

**Docker with a live change (2 marks)**
```bash
cd ~/linux-fundamentals-project
cat Dockerfile                    # explain the 3 lines
nano site/about.html              # change one sentence
./scripts/deploy.sh               # build -> stop -> rm -> run -> health check
echo $?                           # 0
```

**Hardening (2 marks)**
```bash
sudo ufw status verbose
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'
sudo ss -tulpn
```

**Scripts and cron (2 marks)**
```bash
docker stop portfolio-web
./scripts/healthcheck.sh; echo $?     # 1
./scripts/deploy.sh; echo $?          # 0
crontab -l
tail -5 ~/logs/healthcheck.log
ls -l ~/backups
```

---

## Part 3 — Questions and answers

### A. Linux fundamentals (permissions, users, processes, logs, commands)

**1. What does `chmod 750 deploy.sh` mean?**
Three digits = owner, group, others. r=4, w=2, x=1. 7 = rwx for the owner, 5 = r-x for the group, 0 = nothing for others. `ls -l` shows `-rwxr-x---`.

**2. Why must the key be 400?**
400 = only the owner can read it, and nobody can write or execute it. SSH refuses a private key that other users can read ("UNPROTECTED PRIVATE KEY FILE"), because anyone who copies it can log in as you.

**3. What is the difference between `root` and `ubuntu` with `sudo`?**
Root can do everything with no checks. `ubuntu` is a normal user. It runs only specific commands as administrator with `sudo`, and each one is logged in `/var/log/auth.log`. That way mistakes are less likely and actions are traceable.

**4. How do you see which users and groups you belong to?**
`whoami` shows the user name, `id` shows the UID, GID and groups, and `groups` shows the groups only. Users are listed in `/etc/passwd`, groups in `/etc/group`.

**5. What is a process? How do you see and stop one?**
A process is a running program with a PID. `ps aux` lists them, `top` or `htop` shows them live, `kill PID` sends SIGTERM (polite stop), and `kill -9 PID` sends SIGKILL (forced).

**6. What is systemd and `systemctl`?**
systemd is the first process (PID 1). It starts and manages services. `systemctl status|start|stop|restart|enable|disable NAME` controls a service. *enable* means "start at boot", and `--now` also starts it immediately.

**7. Where are logs on Ubuntu?**
In `/var/log/`, for example `auth.log` (logins and sudo) and `syslog` (general). The systemd journal is read with `journalctl -u ssh`. My own logs are in `~/logs/`.

**8. Explain `grep`, `awk`, `sort`, `uniq -c`.**
`grep` keeps lines matching a pattern. `awk` splits a line into fields and prints the ones you want. `sort` orders lines. `uniq -c` counts identical neighbouring lines, which is why we sort first. Together they turn a log into a "top attackers" list.

**9. What do `>`, `>>`, `2>&1` and `|` do?**
`>` overwrites a file with the output, and `>>` appends. `2>&1` sends errors (stream 2) to the same place as normal output (stream 1). `|` (pipe) feeds one command's output into the next command.

**10. What is the difference between an absolute and a relative path?**
An absolute path starts at `/` (e.g. `/home/ubuntu/logs`). A relative path starts from the current folder (e.g. `scripts/deploy.sh`). Cron needs absolute paths.

**11. What is `apt`?**
Ubuntu's package manager. `apt update` refreshes the package list, `apt upgrade` installs newer versions, `apt install` adds a package, and `apt purge` removes it with its config.

### B. Docker

**12. What is the difference between an image and a container?**
An image is a read-only template (like a class or a recipe). A container is a running instance of it (like an object or a cooked dish). `mysite:1.0` is my image; `portfolio-web` is my container.

**13. Explain the Dockerfile line by line.**
`FROM nginx:alpine` starts from the small nginx image. `COPY site/ /usr/share/nginx/html/` puts my pages where nginx serves files from. `EXPOSE 80` documents that the container listens on port 80.

**14. Why `nginx:alpine`?**
Alpine Linux is very small (~20 MB image). A smaller image downloads faster and has fewer programs, so there are fewer security holes.

**15. What does `-p 80:80` mean?**
`HOST_PORT:CONTAINER_PORT`. Traffic arriving at the EC2 server on port 80 is forwarded to port 80 inside the container.

**16. What does `--restart unless-stopped` do?**
If the container crashes or the server reboots, Docker starts it again automatically. It does not restart only if I stopped it myself with `docker stop`.

**17. What is `.dockerignore`?**
A list of files that are **not** sent to Docker during the build. It keeps secrets (`*.pem`, `.env`), `.git` and logs out of the image.

**18. Why can Docker bypass UFW?**
When a port is published, Docker adds its own iptables rules (the DOCKER chain), which are checked before UFW's rules. A published port is therefore open even if UFW does not allow it. That is why I publish only port 80.

**19. Why is the docker group powerful?**
Members can control the Docker daemon, which runs as root, so docker group = almost root. Only trusted users should be in it.

**20. Why does `deploy.sh` stop and remove the old container?**
Two containers cannot have the same name or both use port 80. The old one must be removed before the new one starts.

### C. AWS and EC2

**21. What is EC2? What is an AMI?**
EC2 = Elastic Compute Cloud, virtual servers you rent from AWS. AMI = Amazon Machine Image, the template the server's disk starts from (here Ubuntu LTS).

**22. What is a security group?**
A virtual firewall at AWS level, in front of the instance. Mine allows 22 from my IP only and 80 from anywhere. Everything else is blocked by default.

**23. What is a key pair?**
AWS keeps the public key on the server (`~/.ssh/authorized_keys`), and I keep the private key (`.pem`). Logging in proves I own the private key, so no password is sent.

**24. Why can the public IP change?**
A normal public IP is released when the instance is stopped and a new one is assigned at start. A fixed IP needs an Elastic IP.

**25. How do you keep costs at zero?**
Use a free-tier-eligible instance type, stop the instance when it is not in use, set a budget alert, and terminate it after the viva.

### D. Bash scripting

**26. What is a shebang?**
The first line, `#!/bin/bash`. It tells Linux which program should run the script.

**27. What is an exit code? How do you see it?**
Every command ends with a number: 0 = success, anything else = error. `echo $?` shows the last one. My healthcheck returns 0 for HTTP 200 and 1 otherwise, and `deploy.sh` uses that result.

**28. How does `healthcheck.sh` get only the status code?**
`curl -s -o /dev/null -w '%{http_code}' URL`: `-s` silent, `-o /dev/null` throws away the page body, and `-w` prints only the status code. If no server answers, the code is `000`.

**29. How does `backup.sh` keep only 3 backups?**
`ls -1t` lists backups newest first, and `tail -n +4` takes everything from the 4th line onward, which is the old ones. Those are deleted with `rm`.

**30. Why `>&2`? Why `set -u` and `set -o pipefail`?**
`>&2` writes error messages to stderr, so they are separated from normal output. `set -u` stops the script if an unset variable is used, for example a typo. `pipefail` makes a pipeline fail if any part fails.

**31. Explain `*/5 * * * *` and `0 2 * * *`.**
The fields are minute, hour, day of month, month, day of week. `*/5` in the minute field = every 5 minutes. `0 2 * * *` = minute 0 of hour 2, every day = 02:00.

**32. Why full paths in cron?**
Cron runs with a minimal environment: a short `PATH`, the home folder as the working directory, and no terminal. Relative paths or programs outside its PATH would not be found.

### E. Security and firewall

**33. Why disable root login and password login?**
`root` exists on every Linux system, so attackers try it first. Passwords can be guessed by brute force. A private key (thousands of random bits) cannot realistically be guessed.

**34. In what order do you do the dangerous steps, and why?**
(1) Keep a session open. (2) Prove key login in a second session. (3) Change sshd, run `sshd -t`, then reload. (4) `ufw allow OpenSSH` **before** `ufw enable`. Otherwise you lock yourself out, and a locked-out cloud server cannot be repaired from the keyboard.

**35. What does `default deny incoming, allow outgoing` mean?**
Nothing can start a connection *to* the server unless a rule allows it. The server itself can still connect out, for updates, Docker Hub and GitHub.

**36. Why use both a security group and UFW?**
Defence in depth. If one layer is misconfigured, the other still blocks traffic.

**37. What does `ss -tulpn` show?**
`t` TCP, `u` UDP, `l` listening, `p` process, `n` numeric ports. Together they show every port the server is listening on and which program owns it.

**38. What are unattended-upgrades?**
A service that installs security updates automatically every day, so known holes are closed even when I forget.

**39. What is Lynis? What did you change?**
A security auditing tool. It checks hundreds of settings and gives a hardening index and suggestions. I applied [say your real one, e.g. SSH-7408: `MaxAuthTries 3`, `X11Forwarding no`] and the index went from [X] to [Y].

**40. What is least privilege?**
Every user, file and program gets only the permissions it really needs: key 400, scripts 750, work as `ubuntu`, not root, and only ports 22/80 open.

---

## Part 4 — Tips for the viva

- Start the instance **30 minutes before** the viva, check the **new public IP**, and update the SSH rule to **My IP** at the university.
- Have the key file ready and the SSH command written down.
- If something fails live, don't panic. Read the error message aloud and explain what it means. Examiners give marks for understanding.
- Answer in your own words. "I don't know, but I would check `man ss`" is better than guessing.
