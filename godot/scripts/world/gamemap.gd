@tool
class_name GameMap extends Node2D
## Wurzel jeder Karte. „Boden“ = Gelände-Kacheln, „Flut“ = ab welcher Flutstufe (1–3) eine Kachel überspült wird.
@export var title := ""
@export var music := ""
@export var ambient := ""
@export_enum("outdoor", "indoor", "dungeon") var place := "outdoor"
@export var base_light := Color(0.3, 0.33, 0.42)
@export var fog := 0.0
@export var fog_color := Color(0.2, 0.25, 0.3)
@export var rooms: Array[Rect2i] = []     ## Kameraräume in Kacheln
@export var size := Vector2i(24, 14)
@export var dungeon := ""
