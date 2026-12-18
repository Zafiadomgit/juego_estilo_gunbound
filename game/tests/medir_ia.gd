extends SceneTree
## Mide la IA: partidas IA contra IA en los 3 niveles y mapas; imprime turnos, ganador
## y el tiempo máximo que la IA usa en un tick. Uso (desde game/):
##   godot --headless -s res://tests/medir_ia.gd
func _init() -> void:
	for nivel in 3:
		for c in [["lumen","coral","pradera_flotante"],["coral","raiz","canon_ceniza"],["lumen","brasa","bosque_cristal"]]:
			var p := Datos.partida(900 + nivel, c[2], [c[0], c[1]])
			var ias := [IA.new(nivel, 0, 1), IA.new(nivel, 1, 2)]
			var t_max := 0
			var t_total := 0
			for t in 60 * 60 * 40:
				var e := {}
				if p.fase == Partida.Fase.APUNTAR:
					var t0 := Time.get_ticks_usec()
					e = ias[p.activo].entrada(p)
					var dt := Time.get_ticks_usec() - t0
					t_max = maxi(t_max, dt)
					t_total += dt
				p.paso(e)
				if p.fase == Partida.Fase.FIN:
					break
			print("nivel %d %s: turnos %d, ganador %d, vidas %d/%d, max tick IA %.1f ms, total %.0f ms" % [nivel, str(c), p.turno, p.ganador, p.jugadores[0].vida, p.jugadores[1].vida, t_max/1000.0, t_total/1000.0])
	quit()
