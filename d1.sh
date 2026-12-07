#!/bin/bash
# Диагностика транскрибатора: ищем код, службу, логи. Отчёт кладём в static сайта под случайным именем.
R=/tmp/diag-report.txt
red() { sed -E 's/(sk-[A-Za-z0-9_-]{6})[A-Za-z0-9_-]+/\1***/g; s/((KEY|TOKEN|SECRET|PASSWORD|PASS)[A-Za-z_]*[=:][[:space:]]*["'\'']?)[^"'\''[:space:]]{4}[^"'\''[:space:]]*/\1****/Ig'; }
{
echo "=== date"; date -u
echo "=== uptime"; uptime
echo "=== app.js locations"; find / -xdev -name app.js -path '*static*' 2>/dev/null | head -20
echo "=== files mentioning api/transcribe"; grep -rIl --exclude-dir={node_modules,.git,venv,.venv,proc,sys} -e 'api/transcribe' -e '/transcribe' /root /home /opt /srv /var/www 2>/dev/null | head -30
echo "=== services (running)"; systemctl list-units --type=service --state=running --no-pager 2>/dev/null
echo "=== listening"; ss -ltnp 2>/dev/null
echo "=== processes"; ps aux --sort=-%mem | head -30
echo "=== nginx supplybridge"; grep -rn -A15 'supplybridge' /etc/nginx 2>/dev/null | head -80
echo "=== pm2"; command -v pm2 && pm2 ls 2>/dev/null
echo "=== docker"; command -v docker && docker ps 2>/dev/null
echo "=== crontab"; crontab -l 2>/dev/null
} 2>&1 | red > "$R"
# найти static-папку сайта задач
S=$(dirname "$(grep -rl --include=app.js 'api/transcribe' / 2>/dev/null | grep static | head -1)")
N=d$(head -c 8 /dev/urandom | od -An -tx1 | tr -d ' \n').txt
if [ -n "$S" ] && [ -d "$S" ]; then cp "$R" "$S/$N"; chmod 644 "$S/$N"; echo "REPORT: $S/$N"; echo "URLNAME: $N"; else echo "static not found"; cat "$R" | head -60; fi
