#!/bin/bash
# Применить патч, перезапустить службы транскрибатора, проверить Whisper через ключ работающей службы.
clear
cd /opt/transkribe || exit 1
/opt/transkribe/.venv/bin/python /root/p1.py || exit 1
systemctl restart taskboard transkribe
sleep 4
systemctl is-active taskboard transkribe | paste -sd ' ' | sed 's/^/службы: /'
PID=$(systemctl show -p MainPID --value taskboard)
echo "переменные с ключами (только имена):"; tr '\0' '\n' < /proc/$PID/environ | grep -oE '^[A-Z_]*(KEY|MODEL|URL)[A-Z_]*' | paste -sd ' '
while IFS= read -r -d '' l; do export "$l"; done < /proc/$PID/environ
ffmpeg -y -hide_banner -loglevel error -f lavfi -i "sine=frequency=440:duration=3" -ac 1 -ar 16000 /tmp/wtest.mp3
/opt/transkribe/.venv/bin/python - <<'EOF'
import asyncio, os, sys, time
sys.path.insert(0, "/opt/transkribe")
from openai import AsyncOpenAI
import transcribe as t
key = os.getenv("OPENROUTER_API_KEY") or os.getenv("OPENAI_API_KEY") or ""
c = AsyncOpenAI(base_url=os.getenv("OPENROUTER_BASE_URL", "https://openrouter.ai/api/v1"), api_key=key)
s = time.time()
try:
    txt = asyncio.run(t._transcribe_chunk_whisper(c, "/tmp/wtest.mp3"))
    print("WHISPER OK за %.1fs, модель %s, текст: %r" % (time.time() - s, t.WHISPER_MODEL, txt[:60]))
except Exception as e:
    print("WHISPER ОШИБКА:", type(e).__name__, str(e)[:300])
EOF
