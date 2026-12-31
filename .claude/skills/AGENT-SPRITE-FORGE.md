# Agent Sprite Forge

Las cinco carpetas de skills de esta carpeta vienen de Agent Sprite Forge:

- Origen: https://github.com/0x0funky/agent-sprite-forge
- Commit copiado: b04eff2 (ASF 1.2.1)
- Licencia: MIT, ver `AGENT-SPRITE-FORGE-LICENSE`
- Dependencias de Python de sus scripts: `agent-sprite-forge-requirements.txt` (numpy, Pillow, scipy)

Skills incluidas: `generate2dsprite`, `generate2dmap`, `generate2dmedia`, `video2dsprite` y `codeart2d`.
Se copiaron tal cual, sin cambios.

Para generar arte nuevo hace falta una clave de OpenAI, Gemini, xAI, BytePlus o fal.ai,
o el CLI de Codex, Grok o Antigravity. Sin eso, las skills solo pueden empaquetar,
recortar y animar arte que ya exista, o dibujar arte por código con `codeart2d`.
Esta rama no configura ninguna clave.
