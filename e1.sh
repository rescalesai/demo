#!/bin/bash
# Заменить отключённую google/gemini-2.5-flash: тексты (резюме, задачи) -> deepseek/deepseek-v4-flash,
# запасная аудио-модель -> google/gemini-3.1-flash-lite. С бэкапом, перезапуском и проверкой.
clear
TXT=deepseek/deepseek-v4-flash
AUD=google/gemini-3.1-flash-lite
FILES=$(for s in taskboard transkribe; do
  systemctl show -p FragmentPath -p DropInPaths -p EnvironmentFiles --value $s 2>/dev/null | tr ' ' '\n' | sed 's/^-//'
done | grep '^/' | sort -u)
FILES="$FILES /opt/transkribe/.env /opt/transkribe/web/.env"
ST=$(date +%Y%m%d-%H%M%S)
for f in $FILES; do
  [ -f "$f" ] || continue
  grep -qE 'gemini-2\.5-flash([^-]|$)' "$f" || continue
  cp -a "$f" "$f.bak.model-$ST"
  sed -i -E "s#(OPENROUTER_MODEL=)google/gemini-2\.5-flash([^-]|$)#\1$TXT\2#; s#(EXTRACT_MODEL=)google/gemini-2\.5-flash([^-]|$)#\1$TXT\2#; s#(TRANSCRIBE_MODEL=)google/gemini-2\.5-flash([^-]|$)#\1$AUD\2#" "$f"
  echo "== правка: $f"; grep -nE 'MODEL' "$f" | grep -vE 'KEY|TOKEN'
done
systemctl daemon-reload
systemctl restart taskboard transkribe; sleep 4
systemctl is-active taskboard transkribe | paste -sd ' ' | sed 's/^/службы: /'
PID=$(systemctl show -p MainPID --value taskboard)
tr '\0' '\n' < /proc/$PID/environ | grep -E '^(OPENROUTER_MODEL|TRANSCRIBE_MODEL|EXTRACT_MODEL)='
while IFS= read -r -d '' l; do export "$l"; done < /proc/$PID/environ
/opt/transkribe/.venv/bin/python - <<'EOF'
import os, time
from openai import OpenAI
c = OpenAI(base_url=os.getenv("OPENROUTER_BASE_URL", "https://openrouter.ai/api/v1"), api_key=os.getenv("OPENROUTER_API_KEY", ""))
m = os.getenv("OPENROUTER_MODEL")
s = time.time()
try:
    r = c.chat.completions.create(model=m, messages=[{"role": "user", "content": "Ответь одним словом: столица Франции?"}], max_tokens=20)
    print("ТЕКСТ OK %s за %.1fs: %r" % (m, time.time() - s, r.choices[0].message.content))
except Exception as e:
    print("ТЕКСТ ОШИБКА:", m, type(e).__name__, str(e)[:250])
EOF
