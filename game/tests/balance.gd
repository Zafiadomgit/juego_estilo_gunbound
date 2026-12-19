extends SceneTree
## Balance: partidas IA contra IA (todos contra todos, en los dos lados y en los tres
## mapas) y tasa de victorias de cada campeón. Uso (desde game/):
##   godot --headless -s res://tests/balance.gd -- [nivel] [semillas]
## También cuenta, para Lumen, a qué distancia del rival queda tras el Destello.

const MAPAS := ["pradera_flotante", "canon_ceniza", "bosque_cristal"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var nivel: int = int(args[0]) if args.size() > 0 else 2
	var semillas: int = int(args[1]) if args.size() > 1 else 2
	var ganadas: Dictionary = {}
	var jugadas: Dictionary = {}
	var distancias: Array[int] = []
	var causas: Dictionary = {}
	var dano_hecho: Dictionary = {}
	var disparos: Dictionary = {}
	for id in Datos.PERSONAJES:
		ganadas[id] = 0
		jugadas[id] = 0
	var n := 0
	for a in Datos.PERSONAJES:
		for b in Datos.PERSONAJES:
			if a == b:
				continue
			for s in semillas:
				var mapa: String = MAPAS[(n + s) % MAPAS.size()]
				var semilla := 1000 + n * 17 + s
				var p := Datos.partida(semilla, mapa, [a, b])
				var ias := [IA.new(nivel, 0, semilla), IA.new(nivel, 1, semilla + 1)]
				for t in 60 * 60 * 40:
					var e := {}
					if p.fase == Partida.Fase.APUNTAR:
						e = ias[p.activo].entrada(p)
					for ev in p.paso(e):
						if ev["tipo"] == "tiempo_agotado":
							var lento: String = [a, b][int(ev["jugador"])]
							causas["tiempo_agotado " + lento] = int(causas.get("tiempo_agotado " + lento, 0)) + 1
						if ev["tipo"] == "muerte":
							var muerto: String = [a, b][int(ev["jugador"])]
							var clave := "%s<-%s:%s" % [muerto, [a, b][1 - int(ev["jugador"])], ev["causa"]]
							causas[clave] = int(causas.get(clave, 0)) + 1
						if ev["tipo"] == "dano" and ev["causa"] == "explosion" and p.activo != int(ev["jugador"]):
							var autor: String = [a, b][p.activo]
							dano_hecho[autor] = int(dano_hecho.get(autor, 0)) + int(ev["cantidad"])
						if ev["tipo"] == "dano":
							var victima: String = [a, b][int(ev["jugador"])]
							dano_hecho[victima + "_recibido"] = int(dano_hecho.get(victima + "_recibido", 0)) + int(ev["cantidad"])
							dano_hecho[victima + "_turnos"] = int(dano_hecho.get(victima + "_turnos", 0)) + (1 if p.activo != int(ev["jugador"]) else 0)
						if ev["tipo"] == "dano" and p.activo == int(ev["jugador"]):
							var yo: String = [a, b][p.activo]
							dano_hecho[yo + "_propio"] = int(dano_hecho.get(yo + "_propio", 0)) + int(ev["cantidad"])
						if ev["tipo"] == "disparo":
							var quien: String = [a, b][int(ev["jugador"])]
							disparos[quien] = int(disparos.get(quien, 0)) + 1
							var rival_de: String = [a, b][1 - int(ev["jugador"])]
							disparos[rival_de + "_rival"] = int(disparos.get(rival_de + "_rival", 0)) + 1
						if ev["tipo"] == "teletransporte":
							var yo := p.jugadores[int(ev["jugador"])]
							var otro := p.jugadores[1 - yo.id]
							distancias.append(absi(yo.x - otro.x) / Fijo.ESCALA)
					if p.fase == Partida.Fase.FIN:
						break
				jugadas[a] += 1
				jugadas[b] += 1
				if p.ganador >= 0:
					ganadas[[a, b][p.ganador]] += 1
			n += 1
	print("nivel %d, %d partidas por campeón" % [nivel, jugadas["lumen"]])
	for id in Datos.PERSONAJES:
		print("  %-6s %2d/%2d  (%d %%)" % [id, ganadas[id], jugadas[id], 100 * ganadas[id] / maxi(1, jugadas[id])])
	for id in Datos.PERSONAJES:
		print("  %-6s daño por disparo %d, daño propio total %d, recibido por disparo rival %d" % [id, int(dano_hecho.get(id, 0)) / maxi(1, int(disparos.get(id, 0))), int(dano_hecho.get(id + "_propio", 0)), int(dano_hecho.get(id + "_recibido", 0)) / maxi(1, int(disparos.get(id + "_rival", 0)))])
	var lista := causas.keys()
	lista.sort()
	for k in lista:
		print("  muerte %s x%d" % [k, causas[k]])
	if not distancias.is_empty():
		distancias.sort()
		print("  Destello: %d usos, distancia al rival mínima %d px, mediana %d px" % [distancias.size(), distancias[0], distancias[distancias.size() / 2]])
	quit()
