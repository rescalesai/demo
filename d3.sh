#!/bin/bash
# Только чтение. bash d3.sh code N — показать app.py с строки N; bash d3.sh logs — последние ошибки службы.
F=/opt/transkribe/web/app.py
red() { sed -E 's/(sk-[A-Za-z0-9_-]{4})[A-Za-z0-9_-]+/\1***/g'; }
clear
case "$1" in
  find) grep -nE 'не распознан|def |model|MODEL|chunk|openrouter|audio' "$F" | red | cut -c1-110 | head -45 ;;
  code) sed -n "${2:-1},$(( ${2:-1} + 44 ))p" "$F" | red | cut -c1-120 ;;
  logs) journalctl -u transkribe --no-pager -n 400 2>/dev/null | grep -iE 'error|exception|status|40[0-9]|50[0-9]|traceback|fail' | red | cut -c1-150 | tail -40 ;;
  env) systemctl cat transkribe 2>/dev/null | grep -vE 'KEY|TOKEN|SECRET' | head -25; ls -la /opt/transkribe/web | head -15 ;;
esac
