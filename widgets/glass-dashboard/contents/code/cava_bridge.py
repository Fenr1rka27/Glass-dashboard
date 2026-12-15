#!/usr/bin/env python3
"""Glass Dashboard audio bridge.

Runs cava and streams its bar levels to the widget over a local websocket
(ws://127.0.0.1:47811). cava only runs while a widget is connected, and the
bridge exits on its own after two minutes with no widget connected.
"""
import asyncio
import os
import shutil
import signal
import sys
import time

try:
    import websockets
except ImportError:
    sys.stderr.write("python-websockets is not installed\n")
    sys.exit(1)

HOST = "127.0.0.1"
PORT = int(os.environ.get("GLASSDASH_PORT", "47811"))
BARS = 64
IDLE_EXIT_SECONDS = 120

CONFIG = f"""[general]
framerate = 60
bars = {BARS}
autosens = 1

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10
channels = mono
"""

clients = set()
cava_proc = None
last_activity = time.monotonic()


def write_config():
    base = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
    path = os.path.join(base, "glassdash-cava.conf")
    with open(path, "w") as f:
        f.write(CONFIG)
    return path


async def pump(proc):
    """Forward every cava frame to all connected widgets."""
    while True:
        line = await proc.stdout.readline()
        if not line:
            break
        msg = line.decode(errors="ignore").strip()
        if not msg:
            continue
        for ws in list(clients):
            try:
                await ws.send(msg)
            except Exception:
                clients.discard(ws)


async def start_cava():
    global cava_proc
    if cava_proc is not None and cava_proc.returncode is None:
        return
    cava_proc = await asyncio.create_subprocess_exec(
        "cava", "-p", write_config(),
        stdin=asyncio.subprocess.DEVNULL,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.DEVNULL,
    )
    asyncio.create_task(pump(cava_proc))


def stop_cava():
    global cava_proc
    if cava_proc is not None and cava_proc.returncode is None:
        cava_proc.terminate()
    cava_proc = None


async def handler(ws, path=None):
    global last_activity
    clients.add(ws)
    last_activity = time.monotonic()
    await start_cava()
    try:
        async for _ in ws:
            pass
    except Exception:
        pass
    finally:
        clients.discard(ws)
        last_activity = time.monotonic()


async def watchdog(stop):
    while not stop.done():
        await asyncio.sleep(5)
        if clients:
            # Restart cava if it died while widgets are listening.
            if cava_proc is None or cava_proc.returncode is not None:
                await start_cava()
            continue
        stop_cava()  # nobody listening: don't use CPU
        if time.monotonic() - last_activity > IDLE_EXIT_SECONDS:
            stop.set_result(None)


async def main():
    if shutil.which("cava") is None:
        sys.stderr.write("cava is not installed\n")
        sys.exit(1)

    loop = asyncio.get_running_loop()
    stop = loop.create_future()
    for sig in (signal.SIGINT, signal.SIGTERM):
        loop.add_signal_handler(sig, lambda: stop.done() or stop.set_result(None))

    try:
        server = await websockets.serve(handler, HOST, PORT)
    except OSError:
        return  # another bridge is already running on this port

    watcher = asyncio.create_task(watchdog(stop))
    await stop
    watcher.cancel()
    server.close()
    stop_cava()


if __name__ == "__main__":
    asyncio.run(main())
