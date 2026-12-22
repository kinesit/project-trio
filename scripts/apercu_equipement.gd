extends Node2D
## Maquette : ce que changent les objets équipés sur l'illustration d'un héros.

const BASE := ["Sans objet", "Ton image, telle quelle", {}]
const TENUES := {
	"chevalier_mage": [BASE,
		["Objets rares", "Cimeterre de givre, écharpe azur", {"arme": Color("3aa8ff"), "cape": Color("2f86e8")}],
		["Objets légendaires", "Lame du néant, cape et tenue de nuit", {"arme": Color("b03cff"), "cape": Color("7d2be0"), "tenue": Color("585080"), "contour": Color("b45aff", 0.9)}]],
	"mage": [BASE,
		["Objets rares", "Bâton des bois, écharpe émeraude", {"arme": Color("35e08a"), "cape": Color("1fae6a")}],
		["Objets légendaires", "Bâton solaire, écharpe et robe de braise", {"arme": Color("ffab2e"), "cape": Color("f0621a"), "tenue": Color("c0402a"), "contour": Color("ff9a3c", 0.9)}]],
	"guerrier": [BASE,
		["Objets rares", "Sabres de givre, écharpe azur", {"arme": Color("3aa8ff"), "cape": Color("2f86e8")}],
		["Objets légendaires", "Sabres du néant, écharpe et kimono de nuit", {"arme": Color("b03cff"), "cape": Color("8a35f0"), "tenue": Color("5a3cc0"), "contour": Color("b45aff", 0.9)}]],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var classe := args[3] if args.size() > 3 else "chevalier_mage"
	var fond := Sprite2D.new()
	fond.texture = load("res://images/fonds/menu.webp")
	fond.centered = false
	fond.scale = Vector2.ONE * 1280.0 / fond.texture.get_width()
	add_child(fond)
	for i in 3:
		var x := 215.0 + i * 425
		var h := Heros2D.creer(classe, 540)
		h.position = Vector2(x, 612)
		add_child(h)
		for p in TENUES[classe][i][2]:
			h.porter(p, TENUES[classe][i][2][p])
		for l in [[TENUES[classe][i][0], 26, Style.OR, true, 630], [TENUES[classe][i][1], 18, Style.CLAIR, false, 670]]:
			var t := Style.label(l[0], l[1], l[2], l[3])
			t.size.x = 420
			t.position = Vector2(x - 210, l[4])
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(t)
