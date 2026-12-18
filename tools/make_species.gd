# Ferramenta de manutenção: recria as fichas de espécies do protótipo.
# Uso: godot --headless --path . --script res://tools/make_species.gd
extends SceneTree


func _init() -> void:
	var boar := CreatureSpecies.new()
	boar.display_name = "Javali-de-musgo"
	boar.shape = "boar"
	boar.color = Color(0.42, 0.36, 0.22)
	boar.max_hp = 60.0
	boar.speed = 150.0
	boar.damage = 14.0
	boar.attack_range = 70.0
	boar.aggressive_chance = 0.45
	boar.fight_back_chance = 0.5
	boar.flee_chance = 0.6
	boar.food_to_tame = 3
	boar.hunt_loot = {"Couro de javali": 1, "Presa": 1}
	boar.tame_loot = {"Musgo macio": 1}
	ResourceSaver.save(boar, "res://resources/creatures/javali_de_musgo.tres")

	var crow := CreatureSpecies.new()
	crow.display_name = "Corvo-tempestade"
	crow.shape = "bird"
	crow.flies = true
	crow.color = Color(0.16, 0.17, 0.24)
	crow.max_hp = 35.0
	crow.speed = 210.0
	crow.damage = 10.0
	crow.attack_range = 50.0
	crow.attack_cooldown = 1.8
	crow.aggressive_chance = 0.55
	crow.fight_back_chance = 0.3
	crow.flee_chance = 0.7
	crow.food_to_tame = 2
	crow.hunt_loot = {"Pena negra": 2}
	crow.tame_loot = {"Pena de tempestade": 1}
	ResourceSaver.save(crow, "res://resources/creatures/corvo_tempestade.tres")
	print("Espécies salvas em resources/creatures/")
	quit()
