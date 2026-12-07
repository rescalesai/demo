#!/bin/bash
# 1) fail2ban для SSH. 2) Подготовка репозитория транскрибатора: .gitignore, git init, deploy-ключ.
clear
echo "== fail2ban"
rpm -q epel-release >/dev/null 2>&1 || dnf install -y -q epel-release >/dev/null 2>&1
rpm -q fail2ban >/dev/null 2>&1 || dnf install -y -q fail2ban >/dev/null 2>&1
cat > /etc/fail2ban/jail.d/sshd.local <<'EOF'
[sshd]
enabled = true
backend = systemd
maxretry = 5
findtime = 10m
bantime = 1h
EOF
systemctl enable --now fail2ban >/dev/null 2>&1; systemctl restart fail2ban; sleep 3
fail2ban-client status sshd 2>&1 | grep -E 'Currently|Total' | sed 's/^[ |`-]*//'

echo "== /opt/transkribe/deploy:"; ls -la /opt/transkribe/deploy 2>/dev/null | head -8
echo "== git: $(git --version 2>/dev/null || echo нет)"; [ -d /opt/transkribe/.git ] && echo "уже git-репозиторий" && git -C /opt/transkribe remote -v

command -v git >/dev/null || dnf install -y -q git >/dev/null 2>&1
cd /opt/transkribe
cat > .gitignore <<'EOF'
.env
.env.*
*.bak*
*.db
*.db-*
__pycache__/
.venv/
venv/
bin/
data/
uploads/
*.log
web/static/*.txt
EOF
[ -d .git ] || git init -q -b main
git config user.name "transkribe-server"; git config user.email "server@supplybridge.ru"
git add -A
echo "== в репозиторий попадёт:"; git status --short | head -40

mkdir -p /root/.ssh; chmod 700 /root/.ssh
[ -f /root/.ssh/transkribe_deploy ] || ssh-keygen -q -t ed25519 -N "" -C "transkribe-server-deploy" -f /root/.ssh/transkribe_deploy
cp /root/.ssh/transkribe_deploy.pub /opt/transkribe/web/static/deploy.pub; chmod 644 /opt/transkribe/web/static/deploy.pub
echo "== публичный ключ выложен в static/deploy.pub"
