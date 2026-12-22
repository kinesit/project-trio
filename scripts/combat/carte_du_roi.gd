class_name CarteDuRoi
extends Node2D
## Une carte du Roi des Cartes, avec les deux faces dessinées par Yacine : le chat noir et or, la lune rouge.

const RECTO := preload("res://images/effets/carte_du_roi.png")
const VERSO := preload("res://images/effets/carte_du_roi_verso.png")

var _image := Sprite2D.new()


## Ajoute l'image, de « hauteur » pixels. À appeler une fois.
func preparer(hauteur := 100.0) -> void:
	_image.texture = RECTO
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_image.scale = Vector2.ONE * hauteur / RECTO.get_height()
	add_child(_image)


## Fait pivoter la carte sur elle-même : 0 = recto de face, PI = verso de face.
func tourner(angle: float) -> void:
	var c := cos(angle)
	_image.texture = RECTO if c >= 0 else VERSO
	_image.scale.x = _image.scale.y * maxf(absf(c), 0.04)
