class_name Textos
## Textos del juego en español e inglés.
##
## Se registran en el `TranslationServer` de Godot al arrancar (`Textos.registrar()`),
## así que en los nodos funciona `tr("CLAVE")` y fuera de ellos `Textos.t("CLAVE")`.
## El idioma se detecta del sistema la primera vez y luego se guarda en la
## configuración. Para añadir un idioma basta con otra columna en `TABLA`.

const IDIOMAS: Array[String] = ["es", "en"]

## clave → [español, inglés]. Los %s / %d se rellenan con `Textos.t(clave, [args])`.
const TABLA := {
	# Menú principal
	"SUBTITULO": ["Prototipo", "Prototype"],
	"CAMPEONES": ["Campeones", "Champions"],
	# Rediseño de menús (v0.7.1)
	"DIFICULTAD_SUB": ["Más difícil, más experiencia para el pase", "Harder means more pass XP"],
	"ELIGE_SUB": ["Toca un campeón para ver su ficha", "Tap a champion to see its details"],
	"MAPA_SUB": ["Cada isla tiene su viento y su relieve", "Every island has its own wind and terrain"],
	"LISTO": ["Listo", "Done"],
	# Clasificatoria (v0.7.2)
	"CLASIFICATORIA": ["Clasificatoria", "Ranked"],
	"ONLINE_BUSCAR_LIGA": ["Buscar rival de liga", "Find ranked match"],
	"CLASIFICATORIA_DESC": ["Empareja por puntos y sube de liga", "Matched by points: climb the leagues"],
	"COLOCACION": ["Colocación: %d/%d partidas", "Placement: %d/%d matches"],
	"PL_CAMBIO": ["%s%d PL · %s (%d)", "%s%d LP · %s (%d)"],
	"SUBES_A": ["¡Subes a", "Promoted to"],
	"BAJAS_A": ["Bajas a", "Demoted to"],
	"PL_N": ["%d PL", "%d LP"],
	"VICTORIAS_N": ["%d victorias de %d", "%d wins of %d"],
	"LIGA_BRONCE": ["Bronce", "Bronze"],
	"LIGA_PLATA": ["Plata", "Silver"],
	"LIGA_ORO": ["Oro", "Gold"],
	"LIGA_PLATINO": ["Platino", "Platinum"],
	"LIGA_DIAMANTE": ["Diamante", "Diamond"],
	"LIGA_MAESTRO": ["Maestro", "Master"],
	# Pase de temporada (v0.7.1)
	"PASE": ["Pase", "Pass"],
	"TIENDA": ["Tienda", "Shop"],
	"TIENDA_TITULO": ["Tienda de chispas", "Spark shop"],
	"TIENDA_SUB": ["Solo cosmético: cambia cómo se ve tu partida, nunca cómo se juega", "Cosmetic only: changes how your match looks, never how it plays"],
	"CAT_rastro": ["Rastros", "Trails"],
	"CAT_explosion": ["Explosiones", "Explosions"],
	"CAT_titulo": ["Títulos", "Titles"],
	"CAT_marco": ["Marcos", "Frames"],
	"CAT_emblema": ["Emblemas", "Emblems"],
	"EQUIPADO": ["Equipado", "Equipped"],
	"EQUIPAR": ["Equipar", "Equip"],
	"COMPRAR_N": ["¿Comprar? %d", "Buy? %d"],
	"DEL_PASE": ["Pase · nivel %d", "Pass · level %d"],
	"DE_SERIE": ["De serie", "Default"],
	"FALTAN_CHISPAS": ["Te faltan %d chispas", "You need %d more sparks"],
	"COMPRADO": ["¡Comprado y equipado!", "Bought and equipped!"],
	"RETOS": ["Retos", "Challenges"],
	"RETOS_TITULO": ["Retos del pase", "Pass challenges"],
	"RETOS_SUB": ["Cada reto da XP del pase. Cuentan las partidas contra la IA y online", "Each challenge gives pass XP. Matches vs the AI and online count"],
	"DIARIOS": ["Diarios", "Daily"],
	"SEMANALES": ["Semanales", "Weekly"],
	"CAMBIAN_HORAS": ["Cambian en %d h", "New ones in %d h"],
	"CAMBIAN_DIAS": ["Cambian en %d días", "New ones in %d days"],
	"RETO_HECHO": ["Reto completado: %s  +%d XP", "Challenge done: %s  +%d XP"],
	"PASE_TITULO": ["Pase de temporada", "Season pass"],
	"PASE_SUB": ["Juega partidas para ganar XP y desbloquear cosméticos", "Play matches to earn XP and unlock cosmetics"],
	"XP_POR": ["+%d XP por victoria", "+%d XP per win"],
	"CHISPAS_N": ["%d chispas", "%d sparks"],
	"TEMPORADA_N": ["Temporada %d", "Season %d"],
	"NIVEL_N": ["Siguiente: nivel %d", "Next: level %d"],
	"PASE_COMPLETO": ["¡Pase completo!", "Pass complete!"],
	"PASE_DORADO": ["Pase Dorado", "Golden Pass"],
	"PASE_DORADO_DESC": ["Más aspectos y marcos. Solo cosmético.", "More skins and frames. Cosmetic only."],
	"PROXIMAMENTE": ["Próximamente", "Coming soon"],
	"LIBRE": ["Libre", "Free"],
	"DORADO": ["Dorado", "Golden"],
	"RECLAMAR": ["¡Reclamar!", "Claim!"],
	"XP_GANADA": ["+%d XP de pase", "+%d pass XP"],
	"SUBE_NIVEL": ["¡Nivel %d del pase!", "Pass level %d!"],
	"ALEATORIO_DESC": ["Te toca uno al azar.", "You get a random one."],
	"RECARGA": ["recarga %d turnos", "recharges in %d turns"],
	"RESUMEN": ["Resumen", "Summary"],
	"DANO_HECHO": ["Daño hecho", "Damage dealt"],
	"ACIERTOS": ["Aciertos", "Hits"],
	"MAYOR_GOLPE": ["Mayor golpe", "Biggest hit"],
	"TURNOS_N": ["%d turnos", "%d turns"],
	"JUGAR_IA": ["Contra la IA", "Versus AI"],
	"JUGAR_LOCAL": ["2 jugadores en este móvil", "2 players on this phone"],
	"AJUSTES": ["Ajustes", "Settings"],
	"COMO_JUGAR": ["Cómo jugar", "How to play"],
	"VOLVER": ["Volver", "Back"],
	"SIGUIENTE": ["Siguiente", "Next"],
	"EMPEZAR": ["¡A jugar!", "Let's play!"],
	# Dificultad
	"DIFICULTAD": ["Dificultad de la IA", "AI difficulty"],
	"FACIL": ["Fácil", "Easy"],
	"NORMAL": ["Normal", "Normal"],
	"DIFICIL": ["Difícil", "Hard"],
	"FACIL_DESC": ["Apunta a ojo y falla a menudo.", "Eyeballs its shots and misses often."],
	"NORMAL_DESC": ["Calcula el viento, pero no siempre acierta.", "Reads the wind, but doesn't always hit."],
	"DIFICIL_DESC": ["Casi no falla y usa bien los ítems.", "Rarely misses and uses items well."],
	# Selección
	"ELIGE_PERSONAJE": ["Elige personaje", "Choose your character"],
	"ELIGE_PERSONAJE_J": ["Jugador %d: elige personaje", "Player %d: choose your character"],
	"ELIGE_RIVAL": ["Elige al rival de la IA", "Choose the AI's character"],
	"ELIGE_MAPA": ["Elige mapa", "Choose a map"],
	"ALEATORIO": ["Aleatorio", "Random"],
	"VIDA": ["Vida", "Health"],
	"MOVILIDAD": ["Movilidad", "Mobility"],
	"BLINDAJE": ["Blindaje", "Armor"],
	"DISPARO": ["Disparo", "Shot"],
	"ESPECIAL": ["Especial", "Special"],
	# HUD
	"TURNO": ["TURNO", "TURN"],
	"VIENTO": ["VIENTO", "WIND"],
	"POTENCIA": ["POTENCIA", "POWER"],
	"ANT": ["ANT.", "PREV."],
	"DISPARAR": ["DISPARAR", "FIRE"],
	"JUGADOR_N": ["Jugador %d", "Player %d"],
	"IA_NOMBRE": ["IA", "AI"],
	"TURNO_DE": ["Turno de %s", "%s's turn"],
	"PENSANDO": ["La IA está pensando…", "The AI is thinking…"],
	"TURNO_RIVAL": ["Turno del rival…", "Opponent's turn…"],
	"TU": ["Tú", "You"],
	"RIVAL": ["Rival", "Opponent"],
	"RIVAL_SE_FUE": ["El rival se desconectó: ¡ganas!", "Your opponent left: you win!"],
	"DESINCRONIZADO": ["Partida desincronizada", "Match out of sync"],
	"CONEXION_PERDIDA": ["Perdiste la conexión: partida anulada", "You lost connection: match voided"],
	"RIVAL_SIN_RESPUESTA": ["El rival no responde: partida anulada", "Opponent not responding: match voided"],
	"ESPERANDO_RIVAL": ["Esperando al rival…", "Waiting for opponent…"],
	"JUGAR_ONLINE": ["Online", "Online"],
	"ONLINE": ["Partida online", "Online match"],
	"ONLINE_RAPIDA": ["Partida rápida", "Quick match"],
	"ONLINE_CREAR": ["Crear sala", "Create room"],
	"ONLINE_UNIRSE": ["Unirse", "Join"],
	"ONLINE_CODIGO": ["Código de sala", "Room code"],
	"ONLINE_CON": ["Juegas con %s", "You play as %s"],
	"ONLINE_CAMBIAR": ["Cambiar campeón", "Change champion"],
	"ONLINE_CONECTANDO": ["Conectando…", "Connecting…"],
	"ONLINE_BUSCANDO": ["Buscando rival…", "Looking for an opponent…"],
	"ONLINE_ESPERANDO": ["Sala %s: comparte el código y espera a tu rival", "Room %s: share the code and wait for your opponent"],
	"ONLINE_SALUDANDO": ["Entrando en la sala…", "Joining the room…"],
	"ONLINE_SIN_CONEXION": ["Sin conexión con el servidor", "Can't reach the server"],
	"ONLINE_SIN_CONFIG": ["El modo online no está configurado (data/online.json)", "Online mode isn't set up (data/online.json)"],
	"ONLINE_SALA_LLENA": ["Esa sala ya está llena", "That room is already full"],
	"ONLINE_VERSION": ["Tu rival tiene otra versión del juego", "Your opponent has a different game version"],
	"ONLINE_CANCELAR": ["Cancelar", "Cancel"],
	"TIEMPO_AGOTADO": ["¡Se acabó el tiempo!", "Time's up!"],
	"AL_VACIO": ["¡Al vacío!", "Into the void!"],
	"KO": ["¡K.O.!", "K.O.!"],
	"EMPATE": ["¡Empate!", "Draw!"],
	"GANA": ["¡Gana %s!", "%s wins!"],
	"REVANCHA": ["Revancha", "Rematch"],
	"MENU": ["Menú", "Menu"],
	"PAUSA": ["Pausa", "Paused"],
	"SEGUIR": ["Seguir", "Resume"],
	"ABANDONAR": ["Salir al menú", "Quit to menu"],
	"BLOQUEADO": ["¡Bloqueado!", "Blocked!"],
	"CURA": ["+%d", "+%d"],
	"RAFAGA": ["RÁFAGA", "GUST"],
	"MUNDO_cristal": ["¡Los cristales devuelven los tiros!", "Crystals bounce your shots!"],
	"MUNDO_pradera": ["¡Cada turno sopla una ráfaga!", "A gust blows every turn!"],
	"MUNDO_ceniza": ["¡La lava sube cada turno!", "The lava rises every turn!"],
	"CRISTAL_ROTO": ["¡Cristal roto!", "Crystal shattered!"],
	"QUEMA": ["¡Quema!", "Burning!"],
	"LAVA_SUBE": ["¡Empieza a subir la lava!", "The lava starts rising!"],
	"DOBLE_LISTO": ["¡Doble disparo!", "Double shot!"],
	"ESCUDO_LISTO": ["¡Escudo!", "Shield!"],
	"ULTI_LISTA": ["¡ULTI lista!", "ULTI ready!"],
	"ULTI": ["Ulti", "Ultimate"],
	# Ítems
	"ITEM_curacion": ["Curación", "Heal"],
	"ITEM_doble": ["Doble", "Double"],
	"ITEM_escudo": ["Escudo", "Shield"],
	"ITEM_salto": ["Salto", "Leap"],
	"ITEM_espejo": ["Espejo", "Mirror"],
	"ITEM_vampiro": ["Vampiro", "Leech"],
	"ITEM_calma": ["Calma", "Calm"],
	"ITEMD_curacion": ["Recupera un cuarto de tu vida al momento.", "Restore a quarter of your health instantly."],
	"ITEMD_doble": ["Tu próximo disparo sale dos veces.", "Your next shot fires twice."],
	"ITEMD_escudo": ["Absorbe 200 de daño hasta tu turno.", "Absorbs 200 damage until your turn."],
	"ITEMD_salto": ["Tu disparo te lleva a donde explote.", "Your shot carries you to where it lands."],
	"ITEMD_espejo": ["Devuelve el primer disparo rival que te alcance.", "Sends back the first enemy shot that reaches you."],
	"ITEMD_vampiro": ["Tu disparo te cura la mitad del daño que haga.", "Your shot heals you for half its damage."],
	"ITEMD_calma": ["Quita el viento en este turno.", "No wind this turn."],
	"POTENCIADORES": ["Potenciadores", "Power-ups"],
	"TOCA_CAMBIAR": ["Toca para cambiarlos", "Tap to change"],
	"ELIGE_POTENCIADORES": ["Elige tres: llevas %d de %d", "Pick three: %d of %d chosen"],
	"ESPEJO_REBOTE": ["¡Devuelto!", "Reflected!"],
	"SALTO_LISTO": ["¡Salto!", "Leap!"],
	"ESPEJO_LISTO": ["¡Espejo!", "Mirror!"],
	"VAMPIRO_LISTO": ["¡Vampiro!", "Leech!"],
	"CALMA_LISTA": ["¡Sin viento!", "No wind!"],
	# Ajustes
	"IDIOMA": ["Idioma", "Language"],
	"MUSICA": ["Música", "Music"],
	"EFECTOS": ["Efectos", "Sound effects"],
	"SI": ["Sí", "On"],
	"NO": ["No", "Off"],
	"VER_TUTORIAL": ["Ver el tutorial otra vez", "Show the tutorial again"],
	"CINEMATICAS": ["Cinemáticas", "Cutscenes"],
	"CINE_SIEMPRE": ["siempre", "always"],
	"CINE_PRIMERA": ["la 1ª vez", "first time"],
	"CINE_NUNCA": ["nunca", "never"],
	"JUGAR": ["Jugar", "Play"],
	"CONTRA_LA_IA": ["contra la IA", "vs. AI"],
	"DOS_JUGADORES": ["2 jugadores", "2 players"],
	"TOCA_SALTAR": ["Toca para saltar", "Tap to skip"],
	# Tutorial (una página por clave)
	"TUTO_1_T": ["Mueve y apunta", "Move and aim"],
	"TUTO_1": ["◀ ▶ mueven a tu personaje (gastan combustible, la barra amarilla).\n▲ ▼ cambian el ángulo del cañón.",
			"◀ ▶ move your character (uses fuel, the yellow bar).\n▲ ▼ change the cannon angle."],
	"TUTO_2_T": ["Carga y dispara", "Charge and fire"],
	"TUTO_2": ["Mantén DISPARAR para cargar la potencia y suelta para tirar.\nLa marca ANT. recuerda tu último tiro.",
			"Hold FIRE to charge power and release to shoot.\nThe PREV. mark remembers your last shot."],
	"TUTO_3_T": ["Lee el viento", "Read the wind"],
	"TUTO_3": ["El viento cambia cada turno y desvía los proyectiles.\nLa flecha de arriba indica hacia dónde y cuánto.",
			"The wind changes every turn and pushes projectiles.\nThe arrow at the top shows its direction and strength."],
	"TUTO_4_T": ["Especial, ulti e ítems", "Special, ultimate and items"],
	"TUTO_4": ["El botón redondo activa tu especial (luego necesita recargarse).\nLa ULTI (violeta) se carga al hacer y recibir daño: cuando está llena, ¡úsala!\nÍtems a la izquierda: curación, doble disparo y escudo. Uno por turno.",
			"The round button arms your special (it needs to recharge afterwards).\nThe ULTI (purple) charges as you deal and take damage: when it's full, use it!\nItems on the left: heal, double shot and shield. One per turn."],
	"TUTO_5_T": ["Cuidado con el vacío", "Mind the void"],
	"TUTO_5": ["Si caes de las islas, quedas eliminado.\nLas caídas largas también hacen daño. ¡Suerte!",
			"If you fall off the islands, you're out.\nLong falls also hurt. Good luck!"],
	"TUTO_OK": ["¡Entendido!", "Got it!"],
}


## Crea las traducciones y las registra. Llamar una vez al arrancar.
static func registrar() -> void:
	for i in IDIOMAS.size():
		var t := Translation.new()
		t.locale = IDIOMAS[i]
		for clave in TABLA:
			t.add_message(clave, TABLA[clave][i])
		TranslationServer.add_translation(t)


## Idioma del sistema si está soportado; si no, inglés.
static func idioma_sistema() -> String:
	var l := OS.get_locale_language()
	return l if l in IDIOMAS else "en"


static func cambiar_idioma(idioma: String) -> void:
	TranslationServer.set_locale(idioma)


static func idioma() -> String:
	var l := TranslationServer.get_locale().substr(0, 2)
	return l if l in IDIOMAS else "en"


## Traduce una clave (y rellena %s / %d si se pasan argumentos).
static func t(clave: String, args: Array = []) -> String:
	var texto := String(TranslationServer.translate(clave))
	return texto % args if not args.is_empty() else texto


## Campo traducible de los JSON: {"es": "...", "en": "..."} o un texto suelto.
static func de_datos(valor: Variant) -> String:
	if valor is Dictionary:
		return str(valor.get(idioma(), valor.get("es", "")))
	return str(valor)


## Nombre del disparo o especial de un personaje en el idioma actual.
static func nombre_ataque(datos: Dictionary) -> String:
	if idioma() == "en" and datos.has("nombre_en"):
		return str(datos["nombre_en"])
	return str(datos.get("nombre", ""))


## Nombre de un mapa en el idioma actual.
static func nombre_mapa(mapa: Dictionary) -> String:
	if idioma() == "en" and mapa.has("nombre_en"):
		return str(mapa["nombre_en"])
	return str(mapa.get("nombre", ""))
