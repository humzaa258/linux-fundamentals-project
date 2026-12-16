# Step-by-Step Deployment Guide (for complete beginners)

**Project:** Deploy and Harden Your Portfolio Website on AWS
**Student:** Hamza Ghafoor · BS Robotics & AI · Linux Fundamentals

This guide follows the 7-day timeline from your assignment. Each **phase** ends with a checkpoint. **Do not start the next phase until the checkpoint is true.**

How to read the commands:
- Lines in grey boxes are commands. Type them (or paste them) and press **Enter**.
- `PUBLIC_IP` means **your** server's IP address, for example `13.234.10.20`. Never type the word `PUBLIC_IP` itself.
- Text after `#` is a comment for you. The computer ignores it.
- `$` at the start of a prompt means a normal user. Commands with `sudo` run as administrator.

---

## Phase 0 — Before you start (on your laptop, 30 minutes)

1. **Fill in your placeholders.** Open the files in `site/` with a text editor (Notepad++ or VS Code) and search for `placeholder`, `[`, `YOUR-` and `example.com`. Replace them with your **real** information:
   - `about.html`: start year, college and school names.
   - `projects.html`: two real course or lab projects (title, 2–3 sentences, tools). You may delete the 3rd card. Two projects is the minimum.
   - `contact.html`: your email, GitHub username and LinkedIn link.
   - **Never** add a phone number, home address or CNIC. The site is public.
   - After you replace a placeholder, also delete the `<span class="placeholder">` and `</span>` around it, so the yellow dashed box goes away.
2. Open `site/index.html` by double-clicking it. Check that the site looks right in your browser.
3. **Do not unzip and re-zip on Windows** before uploading. Upload the original ZIP (Phase 2). Windows can lose the Linux "executable" permission of the scripts. If that happens, `chmod 750` fixes it anyway.

---

## Phase 1 — Day 1: AWS account, EC2 server and SSH

### 1.1 Create an AWS account

1. Go to **aws.amazon.com** and click **Create an AWS Account**.
2. Enter your email and an account name (e.g. `hamza-linux-project`). Verify the email code.
3. Set a **strong root password**. Write it in a safe place, not in the project.
4. Choose the **Free plan** if you are asked to choose between Free and Paid. New accounts get credits, and the Free plan cannot charge you beyond them.
5. Enter your contact details, then a **debit/credit card**. Pakistani cards must have **international/online transactions enabled**. AWS may make a small temporary verification charge.
6. Verify your phone number (SMS or call).
7. Sign in to the **AWS Management Console** as the root user.
8. **Safety (recommended):**
   - Top-right menu → **Security credentials** → turn on **MFA** (use an authenticator app).
   - Search **Budgets** → **Create budget** → *Zero spend budget* (sends an email if anything costs money).

### 1.2 Choose a region

Top-right corner of the console: choose a region near Pakistan, for example **Asia Pacific (Mumbai) ap-south-1**. Everything you create lives in this region, so always check it shows Mumbai.

### 1.3 Launch the EC2 instance

1. Search **EC2** → open it → orange button **Launch instance**.
2. **Name:** `portfolio-server`
3. **Application and OS Images (AMI):** click **Ubuntu** → choose **Ubuntu Server 24.04 LTS** (it says *Free tier eligible*). If only 26.04 LTS is offered, that is also fine.
4. **Instance type:** pick one marked **Free tier eligible**, e.g. **t3.micro** (2 vCPU, 1 GB RAM).
5. **Key pair (login):** **Create new key pair**
   - Name: `hamza-key`
   - Type: **ED25519** (or RSA)
   - Format: **.pem**
   - Click **Create key pair**. The browser downloads `hamza-key.pem`. **This is the only copy.** Keep it safe, never email it, and never put it in the project folder or on GitHub.
6. **Network settings** → **Edit**:
   - *Create security group*, name `portfolio-sg`
   - Rule 1: Type **SSH**, Port 22, Source type **My IP** (it fills in your IP like `39.x.x.x/32`).
   - **Add security group rule** → Rule 2: Type **HTTP**, Port 80, Source type **Anywhere** (`0.0.0.0/0`).
   - Make sure there is **no** other rule (no HTTPS, no "SSH from anywhere").
7. **Storage:** keep the default 8 GB gp3.
8. Click **Launch instance** → **View all instances**. Wait until **Instance state = Running** and **Status check = 2/2 checks passed**.
9. Click the instance and copy the **Public IPv4 address**. That is your `PUBLIC_IP`.

> 📸 Screenshots now: `01-ec2-instance.png` (details tab) and `02-security-group.png` (Security tab → inbound rules).

### 1.4 Protect the key file (permission 400)

Move `hamza-key.pem` from Downloads to a safe folder, for example `C:\Users\Hamza\.ssh\` (Windows) or `~/.ssh/` (Linux/Mac).

**Linux / macOS / WSL terminal:**
```bash
chmod 400 ~/.ssh/hamza-key.pem   # owner read-only, nobody else anything
ls -l ~/.ssh/hamza-key.pem       # must start with -r--------
```

**Windows (PowerShell):** `chmod` does not exist, so use `icacls`, which does the same job:
```powershell
cd $HOME\.ssh
icacls hamza-key.pem /inheritance:r                    # remove inherited permissions
icacls hamza-key.pem /grant:r "$($env:USERNAME):(R)"   # only you: Read
icacls hamza-key.pem                                    # show the result (evidence)
```
To show the exact `ls -l` → `-r--------` evidence the assignment asks for, use **WSL (Ubuntu on Windows)**: copy the key with `cp /mnt/c/Users/<you>/.ssh/hamza-key.pem ~/.ssh/` and run the Linux commands above inside WSL.

### 1.5 Connect with SSH

```bash
ssh -i ~/.ssh/hamza-key.pem ubuntu@PUBLIC_IP
```
- `ssh` = secure shell (encrypted remote terminal)
- `-i` = "identity", the private key to use
- `ubuntu@PUBLIC_IP` = log in as user **ubuntu** on that server

The first time, it asks `Are you sure you want to continue connecting (yes/no)?` → type `yes`. This saves the server's fingerprint.

You are in when the prompt looks like `ubuntu@ip-172-31-x-x:~$`. Try:
```bash
whoami        # prints: ubuntu
hostname      # the server's name
lsb_release -a  # shows the Ubuntu version
exit          # log out
```

> 📸 `03-ssh-login.png`, `04-key-permissions.png`

**If SSH times out:** your home internet IP has probably changed (common in Pakistan). Go to EC2 → Security Groups → `portfolio-sg` → Edit inbound rules → SSH → Source **My IP** → Save. **Do this before your viva at the university, too**, because the university network has a different IP.

✅ **Checkpoint 1:** you can log in with `ssh -i ... ubuntu@PUBLIC_IP`.

---

## Phase 2 — Day 2: upload the project, install Docker, run the website

### 2.1 Upload the project (from your laptop)

In a terminal **on your laptop**, in the folder that has the ZIP:
```bash
scp -i ~/.ssh/hamza-key.pem linux-fundamentals-project.zip ubuntu@PUBLIC_IP:~
```
`scp` = secure copy over SSH. `:~` = into the ubuntu user's home folder on the server.

### 2.2 Prepare the server

```bash
ssh -i ~/.ssh/hamza-key.pem ubuntu@PUBLIC_IP
sudo apt update                          # refresh the list of available packages
sudo apt install -y unzip git curl       # tools we need (-y = answer yes automatically)
unzip linux-fundamentals-project.zip     # creates ~/linux-fundamentals-project and ~/student-guide
cd ~/linux-fundamentals-project          # go into the project folder
ls -la                                   # list all files, including hidden ones like .gitignore
chmod 750 scripts/*.sh                   # make scripts executable for owner/group only
```

### 2.3 Install Docker

```bash
sudo apt install -y docker.io            # Docker engine from Ubuntu's repository
sudo systemctl enable --now docker       # start Docker now AND at every boot
systemctl status docker --no-pager       # should say "active (running)"
sudo usermod -aG docker ubuntu           # add user ubuntu to the docker group
exit                                     # log out, because group changes apply at the next login
```
Log in again and check:
```bash
ssh -i ~/.ssh/hamza-key.pem ubuntu@PUBLIC_IP
groups                                   # must include "docker"
docker version                           # client and server versions, no permission error
```

### 2.4 Build and run the website (by hand first, to understand it)

```bash
cd ~/linux-fundamentals-project
docker build -t mysite:1.0 .             # build an image named mysite, tag 1.0, from the Dockerfile in "." (this folder)
docker images                            # mysite 1.0 is listed
docker run -d --name portfolio-web --restart unless-stopped -p 80:80 mysite:1.0
#   -d                        run in the background
#   --name portfolio-web      a meaningful name instead of a random one
#   --restart unless-stopped  restart after crash/reboot unless I stopped it
#   -p 80:80                  server port 80 -> container port 80
docker ps                                # STATUS "Up", PORTS 0.0.0.0:80->80/tcp
curl -I http://localhost                 # HTTP/1.1 200 OK
curl http://localhost/health.txt         # OK
```

Now open **http://PUBLIC_IP** in your laptop browser and on your **phone** (on mobile data). Use `http://`, not `https://`.

### 2.5 Now use the deploy script

```bash
./scripts/deploy.sh                      # builds, replaces the container, health-checks
echo $?                                  # 0 = success
```

> 📸 `05-docker-build.png`, `06-docker-images-ps.png`, `07-curl-localhost.png`, `08-browser-public-ip.png`, `09-phone.png`

✅ **Checkpoint 2:** the portfolio opens at `http://PUBLIC_IP` from your phone.

---

## Phase 3 — Day 3: hardening items 1–5

Follow **`docs/HARDENING.md`** in the project, items **1 to 5**, in order. The most important rules:

1. Keep one SSH window open all the time.
2. Before changing SSH: open a **second** window and log in. That proves your key works.
3. `sudo sshd -t` **before** `sudo systemctl reload ssh`.
4. `sudo ufw allow OpenSSH` **before** `sudo ufw enable`.
5. After each change, log in from a **new** window before closing the old ones.

Save each output into `evidence/` with `| tee evidence/NN-name.txt`.

✅ **Checkpoint 3:** `sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'` shows `no` / `no`; `sudo ufw status verbose` shows deny incoming + 22 and 80 only; you can still SSH in.

---

## Phase 4 — Day 4: scripts and exit codes

```bash
cd ~/linux-fundamentals-project
ls -l scripts/                           # -rwxr-x--- (750) for all three

./scripts/healthcheck.sh; echo $?        # "OK: ..." and 0
docker stop portfolio-web                # simulate a failure
./scripts/healthcheck.sh; echo $?        # "FAIL: ... HTTP 000" and 1
cat ~/logs/healthcheck.log               # one OK line and one FAIL line with dates
./scripts/deploy.sh; echo $?             # brings the site back; 0

./scripts/backup.sh; echo $?             # creates a backup; 0
for i in 1 2 3 4; do ./scripts/backup.sh > /dev/null; sleep 1; done
ls -l ~/backups                          # only 3 newest backups remain

./scripts/backup.sh /folder/that/does/not/exist; echo $?   # error on stderr; 1
```

> 📸 `10-scripts-ls.png` … `14-backup.png`

✅ **Checkpoint 4:** all three scripts run, and you have seen exit codes 0 and 1.

---

## Phase 5 — Day 5: cron, login monitoring, Lynis

### 5.1 Timezone (optional but recommended)
EC2 uses UTC, so 02:00 UTC = 07:00 in Pakistan. To make cron use Pakistan time:
```bash
sudo timedatectl set-timezone Asia/Karachi
sudo systemctl restart cron
timedatectl                              # check "Time zone: Asia/Karachi"
```

### 5.2 Cron jobs
```bash
mkdir -p ~/logs                          # cron writes its output here
crontab -e                               # first time: choose 1 (nano)
```
Paste these two lines at the bottom (also in `config/crontab.txt`):
```cron
*/5 * * * * /home/ubuntu/linux-fundamentals-project/scripts/healthcheck.sh >> /home/ubuntu/logs/cron-healthcheck.log 2>&1
0 2 * * * /home/ubuntu/linux-fundamentals-project/scripts/backup.sh >> /home/ubuntu/logs/cron-backup.log 2>&1
```
Save in nano: **Ctrl+O**, **Enter**, **Ctrl+X**. Then test:
```bash
crontab -l                               # shows both lines
# wait 5-10 minutes, then:
tail ~/logs/healthcheck.log              # new lines every 5 minutes
tail ~/logs/cron-healthcheck.log
grep CRON /var/log/syslog | tail         # proof that cron ran the job
```
To test the backup job without waiting until 02:00, temporarily add a line `*/2 * * * * ...backup.sh...`, check `~/logs/cron-backup.log` after 2 minutes, then **remove** that test line again.

### 5.3 Login monitoring and Lynis
Follow `docs/HARDENING.md`, items **6, 7 and 8**.

✅ **Checkpoint 5:** `crontab -l` shows both jobs, the logs grow, the Lynis index is saved, and one suggestion is applied.

---

## Phase 6 — Day 6: Git, GitHub, README, report

### 6.1 GitHub repository
1. On github.com → **New repository** → name: `linux-fundamentals-project-ROLLNUMBER` → **Private** (or Public) → do **not** add a README → **Create**.
2. Settings of the repo → **Collaborators** → add your instructor's GitHub account (if private).

### 6.2 Give the server its own GitHub key (never your AWS .pem!)
```bash
ssh-keygen -t ed25519 -C "ec2-portfolio-server"   # press Enter 3 times
cat ~/.ssh/id_ed25519.pub                          # copy this PUBLIC key
```
GitHub → your profile picture → **Settings** → **SSH and GPG keys** → **New SSH key** → paste → Save.
```bash
ssh -T git@github.com                              # "Hi USERNAME! You've successfully authenticated"
```

### 6.3 First commits (spread them over the week, as the assignment asks)
```bash
cd ~/linux-fundamentals-project
git config --global user.name "Hamza Ghafoor"
git config --global user.email "hghafoor610@gmail.com"
git init -b main                                   # create the repository
git status                                         # .pem/.log files must NOT appear here
git add .gitignore .dockerignore Dockerfile site/
git commit -m "Add portfolio website and Dockerfile based on nginx:alpine"
git remote add origin git@github.com:humzaa258/linux-fundamentals-project-ROLLNUMBER.git
git push -u origin main
```
Later days (one commit per day of real work):
```bash
git add scripts/ && git commit -m "Add deploy, healthcheck and backup scripts with exit codes"
git add config/ docs/ && git commit -m "Add SSH hardening config, crontab and hardening guide"
git add evidence/ && git commit -m "Add hardening and deployment evidence"
git add README.md project-report.md && git commit -m "Write README with build, deploy and hardening steps"
git add site/about.html && git commit -m "Update About page with education details"
git push
git log --oneline                                  # evidence: 5+ commits
```
**Before every push:** `git status` and `git diff --cached --name-only`. Make sure no `.pem`, `.env` or log file is listed.

### 6.4 Report
Open `project-report.md` (or `student-guide/project-report.docx`). Replace every `[FILL]` and `[SCREENSHOT]` with your real results, then export as **PDF** named `ROLLNUMBER_project_report.pdf`. Also put your screenshots and outputs into one PDF for submission.

---

## Phase 7 — Day 7: final check and viva practice

1. Start the instance if it is stopped. **The public IP may have changed**, so check it.
2. Update the security group SSH rule to **My IP** at the location of your viva.
3. Run the **Final check** at the end of `docs/HARDENING.md` and tick the self-check list in the assignment.
4. Practise the live change (2 marks in the viva):
   ```bash
   nano site/about.html          # change one sentence, Ctrl+O Enter Ctrl+X
   ./scripts/deploy.sh           # rebuild + redeploy + health check
   ```
   Refresh the browser and the change is visible.
5. Optional: record a 2-minute screen video as a backup.
6. Submit on SLATE: GitHub link, report PDF, evidence PDF, public IP.

### Costs
- **Stop** the instance when you are not working (EC2 → Instance state → Stop). Stopped instances do not use compute hours, but the disk and public IP may still count against your credits.
- **Terminate** it **after** the viva, once your screenshots are saved.
