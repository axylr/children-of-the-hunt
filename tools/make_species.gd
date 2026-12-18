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
	boar.hunt_loot = {"Couro de javali": 1, "Presa": 1, "Carne crua": 1}
	boar.tame_method = "food"
	boar.tame_item = "Frutas"
	boar.tame_role = "mount"
	boar.cub_food = "Frutas"
	boar.tame_loot = {"Musgo macio": 1}
	boar.active_period = "day"
	boar.anomaly_loot = {"Presa ao luar": 1}
	boar.element = "terra"
	boar.peak_seasons.assign([0, 2])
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
	crow.hunt_loot = {"Pena negra": 2}
	crow.tame_method = "affection"
	crow.food_to_tame = 3
	crow.tame_role = "support"
	crow.support_functions = PackedStringArray(["track", "collect"])
	crow.cub_food = "Frutas"
	crow.tame_loot = {"Pena de tempestade": 1}
	crow.active_period = "both"
	crow.element = "eletrico"
	crow.peak_seasons.assign([1])
	ResourceSaver.save(crow, "res://resources/creatures/corvo_tempestade.tres")

	var wolf := CreatureSpecies.new()
	wolf.display_name = "Lobo-da-névoa"
	wolf.shape = "wolf"
	wolf.color = Color(0.55, 0.58, 0.66)
	wolf.max_hp = 50.0
	wolf.speed = 190.0
	wolf.damage = 12.0
	wolf.attack_range = 65.0
	wolf.attack_cooldown = 1.1
	wolf.aggressive_chance = 0.65
	wolf.fight_back_chance = 0.6
	wolf.flee_chance = 0.5
	wolf.active_period = "night"
	wolf.hunt_loot = {"Pele de névoa": 1, "Carne crua": 1}
	wolf.tame_method = "food"
	wolf.tame_item = "Carne crua"
	wolf.food_to_tame = 2
	wolf.tame_role = "fighter"
	wolf.cub_food = "Carne crua"
	wolf.tame_loot = {"Tufo de pelo prateado": 1}
	wolf.anomaly_loot = {"Olho solar": 1}
	wolf.element = "agua"
	wolf.peak_seasons.assign([3])
	ResourceSaver.save(wolf, "res://resources/creatures/lobo_da_nevoa.tres")

	var fox := CreatureSpecies.new()
	fox.display_name = "Raposa-das-dunas"
	fox.shape = "wolf"
	fox.size = 0.8
	fox.color = Color(0.86, 0.62, 0.3)
	fox.max_hp = 40.0
	fox.speed = 230.0
	fox.damage = 9.0
	fox.attack_range = 55.0
	fox.aggressive_chance = 0.35
	fox.fight_back_chance = 0.3
	fox.flee_chance = 0.8
	fox.food_to_tame = 2
	fox.migratory = true
	fox.hunt_loot = {"Pelo de areia": 1}
	fox.tame_method = "food"
	fox.tame_item = "Frutas"
	fox.tame_role = "support"
	fox.support_functions = PackedStringArray(["lure", "collect", "track", "carry"])
	fox.cub_food = "Carne crua"
	fox.tame_loot = {"Cauda dourada": 1}
	fox.element = "areia"
	fox.peak_seasons.assign([1, 2])
	ResourceSaver.save(fox, "res://resources/creatures/raposa_das_dunas.tres")

	print("Espécies salvas em resources/creatures/")
	quit()
