# 🚀 Three-Tier Node.js App – Complete Setup Guide

---

## 📁 FILE STRUCTURE

```
my-app/
├── .github/
│   └── workflows/
│       └── deploy.yml          ← GitHub Actions (auto-deploy on push)
├── public/
│   ├── index.html              ← Sign In / Sign Up page (Frontend)
│   ├── dashboard.html          ← Page shown after login
│   └── style.css               ← All styles
├── src/
│   ├── app.js                  ← Main Express server
│   ├── db.js                   ← MySQL connection + table creation
│   └── routes/
│       └── auth.js             ← Signup / Login / Logout / Check APIs
├── scripts/
│   └── deploy.sh               ← Runs on EC2 to extract + restart app
├── .env.example                ← Sample environment variables
├── .gitignore
├── ecosystem.config.js         ← PM2 process manager config
└── package.json
```

---

## PART 1 – PUSH CODE TO GITHUB (Git Bash on your PC)

```bash
# Step 1: Go to the folder where your files are
cd my-app

# Step 2: Initialize git
git init

# Step 3: Connect to your GitHub repo
git remote add origin https://github.com/rajith1298/Git-hub-action-project-.git

# Step 4: Add all files
git add .

# Step 5: Commit
git commit -m "initial: three-tier node app"

# Step 6: Push to main branch
git push -u origin main
```

> ✅ After this push, GitHub Actions will trigger automatically — but it will FAIL
> because your EC2 is not set up yet. That's OK. Set up EC2 first (Part 2).

---

## PART 2 – EC2 ONE-TIME SETUP

Connect to your EC2:
```bash
ssh -i your-key.pem ubuntu@YOUR_EC2_IP
```

### 2.1  Install Node.js 20
```bash
sudo apt update && sudo apt upgrade -y
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt install -y nodejs
node --version    # should show v20.x.x
```

### 2.2  Install PM2
```bash
sudo npm install -g pm2
pm2 startup systemd
# ⚠️ IMPORTANT: Copy the command PM2 prints and run it!
# It looks like: sudo env PATH=... pm2 startup ...
```

### 2.3  Install MySQL
```bash
sudo apt install -y mysql-server
sudo systemctl start mysql
sudo systemctl enable mysql
```

### 2.4  Create MySQL Database and User
```bash
sudo mysql
```
Inside MySQL prompt, run these commands:
```sql
CREATE DATABASE myappdb;
CREATE USER 'appuser'@'localhost' IDENTIFIED BY 'yourpassword';
GRANT ALL PRIVILEGES ON myappdb.* TO 'appuser'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```
> 💡 You can change 'yourpassword' to anything you want.
> Just remember to update it in ecosystem.config.js too.

### 2.5  Create App Directories
```bash
sudo mkdir -p /var/www/my-node-app
sudo chown -R ubuntu:ubuntu /var/www/my-node-app
mkdir -p ~/deployments
```

### 2.6  Install Nginx (Reverse Proxy – port 80 → 3000)
```bash
sudo apt install -y nginx

# Create config file
sudo nano /etc/nginx/sites-available/my-node-app
```
Paste this into the file (replace YOUR_EC2_IP with your actual IP):
```nginx
server {
  listen 80;
  server_name YOUR_EC2_IP;

  location / {
    proxy_pass         http://localhost:3000;
    proxy_http_version 1.1;
    proxy_set_header   Upgrade $http_upgrade;
    proxy_set_header   Connection 'upgrade';
    proxy_set_header   Host $host;
    proxy_cache_bypass $http_upgrade;
  }
}
```
Then run:
```bash
sudo ln -s /etc/nginx/sites-available/my-node-app /etc/nginx/sites-enabled/
sudo nginx -t          # should say "test is successful"
sudo systemctl restart nginx
```

---

## PART 3 – UPDATE ecosystem.config.js WITH YOUR DB PASSWORD

Open the file on your LOCAL PC and change this section:
```js
env: {
  DB_PASSWORD: 'yourpassword',    // ← put the password you used in MySQL
  JWT_SECRET:  'make_this_long_and_random_123!',   // ← change this
}
```
Then push again:
```bash
git add ecosystem.config.js
git commit -m "update db credentials"
git push origin main
```

---

## PART 4 – ADD GITHUB SECRETS

Go to: GitHub repo → Settings → Secrets and variables → Actions → New repository secret

Add these 3 secrets:

| Secret Name  | Value                              |
|-------------|-------------------------------------|
| EC2_HOST    | Your EC2 Public IP (e.g. 13.x.x.x) |
| EC2_USER    | ubuntu                              |
| EC2_SSH_KEY | Full contents of your .pem file     |

### How to get the .pem key content (run on your local PC):
```bash
cat ~/.ssh/your-key.pem
# Copy EVERYTHING including -----BEGIN RSA PRIVATE KEY----- and -----END-----
```

---

## PART 5 – AWS EC2 SECURITY GROUP RULES

In AWS Console → EC2 → Security Groups → Inbound Rules, add:

| Port | Type       | Source    | Why                        |
|------|------------|-----------|----------------------------|
| 22   | SSH        | 0.0.0.0/0 | GitHub Actions SSH access  |
| 80   | HTTP       | 0.0.0.0/0 | Public web traffic         |
| 443  | HTTPS      | 0.0.0.0/0 | SSL (later)                |
| 3000 | Custom TCP | Your IP   | Direct testing (optional)  |

---

## PART 6 – TRIGGER DEPLOY

Make any small change and push:
```bash
# On your local PC
git add .
git commit -m "trigger deploy"
git push origin main
```

Then go to: GitHub repo → Actions tab → watch the workflow run ✅

---

## PART 7 – TEST YOUR APP

```bash
# On EC2 – check PM2 is running
pm2 list
pm2 logs my-node-app

# Health check
curl http://YOUR_EC2_IP/health

# Open in browser
http://YOUR_EC2_IP
```

You should see the Sign In / Sign Up page! 🎉

---

## HOW THE APP WORKS

```
Browser                  Node.js (EC2:3000)          MySQL
  │                            │                        │
  ├─ GET /          ──────────>│ serve index.html        │
  │                            │                        │
  ├─ POST /api/auth/signup ───>│ hash password          │
  │                            ├── INSERT user ────────>│
  │                            │                        │
  ├─ POST /api/auth/login ────>│ check password         │
  │                            ├── SELECT user ────────>│
  │                            │ create JWT cookie       │
  │                            │                        │
  ├─ GET /dashboard.html ─────>│ serve dashboard        │
  ├─ GET /api/auth/check ─────>│ verify JWT cookie      │
  │                            │                        │
  ├─ POST /api/auth/logout ───>│ clear cookie           │
```

---

## DAY-TO-DAY FLOW (after setup)

```bash
# Make code changes on your PC
git add .
git commit -m "your message"
git push origin main
# ↑ GitHub Actions auto-deploys to EC2 — done!
```
