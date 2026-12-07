#!/bin/bash
# Только чтение. bash d4.sh where | show FILE N | envs
red() { sed -E 's/(sk-[A-Za-z0-9_-]{4})[A-Za-z0-9_-]+/\1***/g; s/((KEY|TOKEN|SECRET|PASSWORD)[A-Za-z_]*=).+/\1****/I'; }
clear
case "$1" in
  where)
    ls /opt/transkribe /opt/transkribe/web | head -30
    echo "== нераспознан:"; grep -rn --include=*.py 'распознан' /opt/transkribe 2>/dev/null | cut -c1-120 | head -8
    echo "== env-файлы:"; systemctl cat transkribe 2>/dev/null | grep -iE 'EnvironmentFile|ExecStart|WorkingDirectory'
    ;;
  show) sed -n "${3:-1},$(( ${3:-1} + 44 ))p" "$2" | red | cut -c1-125 ;;
  envs) for f in $(systemctl cat transkribe 2>/dev/null | sed -n 's/^EnvironmentFile=-\{0,1\}//p') /opt/transkribe/.env /opt/transkribe/web/.env; do [ -f "$f" ] && { echo "== $f"; red < "$f"; }; done ;;
esac
