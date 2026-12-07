#!/bin/bash
# Только чтение: где лежит транскрибатор и как он запущен. Вывод — на экран консоли, никуда не отправляется.
clear
echo "== app.js с api/transcribe:"
grep -rl --include=app.js 'api/transcribe' /root /home /opt /srv /var/www 2>/dev/null | head -3
echo "== службы (не системные):"
systemctl list-units --type=service --state=running --no-pager --no-legend 2>/dev/null | awk '{print $1}' | grep -vE '^(systemd|dbus|sshd|crond|chronyd|NetworkManager|polkit|rsyslog|auditd|irqbalance|tuned|getty|serial-getty|qemu-guest-agent|firewalld|gssproxy|sssd|atd|kdump|lvm2|user@)' | head -12
echo "== слушают порты:"
ss -ltnp 2>/dev/null | awk 'NR>1{print $4, $6}' | sed -E 's/users:\(\("([^"]+)".*/\1/' | head -10
echo "== модели/провайдеры в коде (без ключей):"
D=$(dirname "$(dirname "$(grep -rl --include=app.js 'api/transcribe' /root /home /opt /srv /var/www 2>/dev/null | head -1)")")
grep -rnoE --include=*.py --include=*.js --include=*.env --exclude-dir={node_modules,venv,.venv,static} '(openrouter|groq|gemini|deepseek|whisper|openai)[a-zA-Z0-9/._:-]{0,40}' "$D" 2>/dev/null | sort -u | head -15
echo "== папка: $D"
