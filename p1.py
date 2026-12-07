"""Патч транскрибатора: расшифровка через Whisper (OpenRouter /audio/transcriptions),
при ошибке — старый путь через chat-модель (Gemini). Делает бэкап, проверяет синтаксис."""
import os, py_compile, shutil, sys, time

F = "/opt/transkribe/transcribe.py"
src = open(F, encoding="utf-8").read()

if "_transcribe_chunk_chat" in src:
    print("UZHE PROPATCHENO (already patched)"); sys.exit(0)

OLD = "async def _transcribe_chunk(\n"
if src.count(OLD) != 1:
    print("NE NASHEL _transcribe_chunk ROVNO 1 RAZ:", src.count(OLD)); sys.exit(1)

NEW = '''WHISPER_MODEL = os.getenv("WHISPER_MODEL", "openai/whisper-large-v3-turbo").strip()
WHISPER_LANGUAGE = os.getenv("WHISPER_LANGUAGE", "ru").strip()
WHISPER_PROMPT = os.getenv(
    "WHISPER_PROMPT",
    "REscales, TWIN, Твин, перехват заявок, голосовой робот, amoCRM, Битрикс24, OpenRouter",
).strip()


async def _transcribe_chunk_whisper(client, path: str) -> str:
    """Один кусок через Whisper (OpenRouter /audio/transcriptions), с повтором при 429."""
    last_exc = None
    for attempt, pause in enumerate((0, *_RATELIMIT_BACKOFF)):
        if pause:
            logger.warning("whisper 429 — жду %ds (попытка %d)", pause, attempt)
            await asyncio.sleep(pause)
        try:
            with open(path, "rb") as f:
                kwargs = {"model": WHISPER_MODEL, "file": f}
                if WHISPER_LANGUAGE:
                    kwargs["language"] = WHISPER_LANGUAGE
                if WHISPER_PROMPT:
                    kwargs["prompt"] = WHISPER_PROMPT
                resp = await client.audio.transcriptions.create(**kwargs)
            return (getattr(resp, "text", "") or "").strip()
        except Exception as exc:  # noqa: BLE001
            if _is_rate_limit(exc):
                last_exc = exc
                continue
            raise
    raise last_exc


async def _transcribe_chunk(
    client, model: str, path: str, language: str, temperature: float = 0.0
) -> str:
    """Сначала Whisper; если он упал — старый путь через chat-модель."""
    if WHISPER_MODEL:
        try:
            return await _transcribe_chunk_whisper(client, path)
        except Exception:  # noqa: BLE001
            logger.exception(
                "whisper упал на %s — пробую %s", os.path.basename(path), model
            )
    return await _transcribe_chunk_chat(client, model, path, language, temperature)


async def _transcribe_chunk_chat(
'''

stamp = time.strftime("%Y%m%d-%H%M%S")
bak = F + ".bak.whisper-" + stamp
shutil.copy2(F, bak)
open(F, "w", encoding="utf-8").write(src.replace(OLD, NEW, 1))
try:
    py_compile.compile(F, doraise=True)
except Exception as e:
    shutil.copy2(bak, F)
    print("OSHIBKA SINTAKSISA, VERNUL BEKAP:", e); sys.exit(1)
print("OK: propatcheno, bekap:", bak)
