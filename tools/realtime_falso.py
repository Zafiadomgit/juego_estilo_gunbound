#!/usr/bin/env python3
"""Servidor falso de Supabase Realtime para probar el modo online sin internet.

Habla el mismo protocolo Phoenix (vsn 1.0.0) que usa `game/red/realtime.gd`:
  - phx_join / phx_leave y la respuesta phx_reply
  - heartbeat del canal "phoenix"
  - broadcast: reenvía el mensaje al resto de suscriptores del canal (self: false)
  - presence: track → presence_state al que entra y presence_diff a todos;
    al cerrarse la conexión, presence_diff con "leaves"

Uso:  python3 tools/realtime_falso.py [puerto]   (por defecto 4011)
Necesita el paquete `websockets` (pip install websockets).
"""
import asyncio
import json
import sys
from collections import defaultdict

import websockets

# canal → {conexión: {"clave": str, "join_ref": str, "meta": dict | None}}
canales: dict = defaultdict(dict)
contador_ref = 0


def nuevo_ref() -> str:
    global contador_ref
    contador_ref += 1
    return f"F{contador_ref}"


async def mandar(ws, topic, event, payload, ref=None, join_ref=None):
    try:
        await ws.send(json.dumps({"topic": topic, "event": event, "payload": payload,
                                  "ref": ref, "join_ref": join_ref}))
    except websockets.ConnectionClosed:
        pass


def estado_presencia(topic):
    estado = {}
    for info in canales[topic].values():
        if info["meta"] is not None:
            estado.setdefault(info["clave"], {"metas": []})["metas"].append(info["meta"])
    return estado


async def avisar_diff(topic, joins, leaves):
    for ws in list(canales[topic]):
        await mandar(ws, topic, "presence_diff", {"joins": joins, "leaves": leaves})


async def salir(ws, topic):
    info = canales[topic].pop(ws, None)
    if info and info["meta"] is not None:
        await avisar_diff(topic, {}, {info["clave"]: {"metas": [info["meta"]]}})


async def atender(ws):
    suscrito = set()
    try:
        async for texto in ws:
            m = json.loads(texto)
            topic, event, payload = m.get("topic"), m.get("event"), m.get("payload") or {}
            ref, join_ref = m.get("ref"), m.get("join_ref")
            if topic == "phoenix" and event == "heartbeat":
                await mandar(ws, "phoenix", "phx_reply", {"status": "ok", "response": {}}, ref)
            elif event == "phx_join":
                clave = payload.get("config", {}).get("presence", {}).get("key", "")
                canales[topic][ws] = {"clave": clave, "join_ref": join_ref, "meta": None}
                suscrito.add(topic)
                await mandar(ws, topic, "phx_reply",
                             {"status": "ok", "response": {"postgres_changes": []}}, ref, join_ref)
                await mandar(ws, topic, "presence_state", estado_presencia(topic), None, join_ref)
            elif event == "phx_leave":
                suscrito.discard(topic)
                await salir(ws, topic)
                await mandar(ws, topic, "phx_reply", {"status": "ok", "response": {}}, ref, join_ref)
            elif event == "broadcast" and ws in canales[topic]:
                for otro in list(canales[topic]):
                    if otro is not ws:
                        await mandar(otro, topic, "broadcast", payload)
            elif event == "presence" and ws in canales[topic]:
                if payload.get("event") == "track":
                    info = canales[topic][ws]
                    meta = dict(payload.get("payload") or {})
                    meta["phx_ref"] = nuevo_ref()
                    info["meta"] = meta
                    await avisar_diff(topic, {info["clave"]: {"metas": [meta]}}, {})
    except websockets.ConnectionClosed:
        pass
    finally:
        for topic in list(suscrito):
            await salir(ws, topic)


async def main():
    puerto = int(sys.argv[1]) if len(sys.argv) > 1 else 4011
    async with websockets.serve(atender, "127.0.0.1", puerto):
        print(f"Realtime falso escuchando en ws://127.0.0.1:{puerto}", flush=True)
        await asyncio.Future()


if __name__ == "__main__":
    asyncio.run(main())
