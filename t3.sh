#!/bin/bash
clear
PID=$(systemctl show -p MainPID --value taskboard)
while IFS= read -r -d '' l; do export "$l"; done < /proc/$PID/environ
grep -nE 'max_tokens|reasoning' /opt/transkribe/meeting.py /opt/transkribe/extract.py 2>/dev/null | cut -c1-110
/opt/transkribe/.venv/bin/python - <<'EOF'
import os, time
from openai import OpenAI
c = OpenAI(base_url=os.getenv("OPENROUTER_BASE_URL", "https://openrouter.ai/api/v1"), api_key=os.getenv("OPENROUTER_API_KEY", ""))
m = os.getenv("OPENROUTER_MODEL")
q = [{"role": "user", "content": "Кратко, 2 пункта: о чём договорились? Текст: Иван: давай созвонимся в пятницу и обсудим КП. Анна: ок, пришлю цены до четверга."}]
for extra in ({}, {"reasoning": {"enabled": False}}):
    s = time.time()
    try:
        r = c.chat.completions.create(model=m, messages=q, max_tokens=600, extra_body=extra)
        print("%s %s %.1fs: %r" % (m, extra or "default", time.time() - s, (r.choices[0].message.content or "")[:150]))
    except Exception as e:
        print("ОШИБКА", extra, type(e).__name__, str(e)[:200])
EOF
