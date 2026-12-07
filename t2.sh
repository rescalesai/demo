#!/bin/bash
# Тест Whisper через ключ работающей службы + какая модель была задана раньше (без ключа).
clear
PID=$(systemctl show -p MainPID --value taskboard)
tr '\0' '\n' < /proc/$PID/environ | grep -E '^(OPENROUTER_MODEL|TRANSCRIBE_MODEL|EXTRACT_MODEL|OPENROUTER_BASE_URL)='
while IFS= read -r -d '' l; do export "$l"; done < /proc/$PID/environ
FF=$(ls /opt/transkribe/bin/ffmpeg* 2>/dev/null | head -1); echo "ffmpeg: $FF"
"$FF" -y -hide_banner -loglevel error -f lavfi -i "sine=frequency=440:duration=3" -ac 1 -ar 16000 /tmp/wtest.mp3 && ls -la /tmp/wtest.mp3
/opt/transkribe/.venv/bin/python - <<'EOF'
import asyncio, os, sys, time
sys.path.insert(0, "/opt/transkribe")
from openai import AsyncOpenAI
import transcribe as t
c = AsyncOpenAI(base_url=os.getenv("OPENROUTER_BASE_URL", "https://openrouter.ai/api/v1"), api_key=os.getenv("OPENROUTER_API_KEY", ""))
s = time.time()
try:
    txt = asyncio.run(t._transcribe_chunk_whisper(c, "/tmp/wtest.mp3"))
    print("WHISPER OK за %.1fs, модель %s, текст: %r" % (time.time() - s, t.WHISPER_MODEL, txt[:60]))
except Exception as e:
    print("WHISPER ОШИБКА:", type(e).__name__, str(e)[:300])
m = os.getenv("TRANSCRIBE_MODEL") or os.getenv("OPENROUTER_MODEL")
s = time.time()
try:
    txt = asyncio.run(t._transcribe_chunk_chat(c, m, "/tmp/wtest.mp3", "ru"))
    print("СТАРАЯ МОДЕЛЬ OK за %.1fs: %r" % (time.time() - s, txt[:60]))
except Exception as e:
    print("СТАРАЯ МОДЕЛЬ ОШИБКА:", type(e).__name__, str(e)[:300])
EOF
