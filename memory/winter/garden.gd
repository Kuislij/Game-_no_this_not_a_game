extends Node3D
func build(park):
	preload("res://memory/winter/grove/orchard.gd").plant(self,park)
	preload("res://memory/winter/boulevard/avenue.gd").furnish(self,park)
