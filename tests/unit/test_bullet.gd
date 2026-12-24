extends "res://tests/support/ship_test.gd"


func test_normal_round_inherits_velocity_and_starts_at_muzzle() -> void:
	ship.velocity = Vector2(75, 20)
	var bullet = fire()
	assert_eq(bullet.global_position, ship.muzzle.global_position)
	assert_eq(bullet.velocity, Vector2(75, -630))
	assert_eq(bullet.damage, 10)
	assert_eq(bullet.pierces_left, 0)


func test_normal_round_expires_at_one_and_a_half_seconds() -> void:
	var bullet = fire()
	bullet._physics_process(1.49)
	assert_true(not bullet.is_queued_for_deletion(), "Early expiration")
	bullet._physics_process(0.02)
	assert_true(bullet.is_queued_for_deletion(), "Normal round survived past 1.5 s")


func test_penetration_stacks_without_extending_lifetime_again() -> void:
	for stack in 100:
		items.collect(ItemCatalog.PENETRATION)
	var bullet = fire()
	assert_eq(bullet.pierces_left, 100)
	assert_eq(bullet.lifetime, 2.5)


func test_collecting_penetration_only_modifies_new_rounds() -> void:
	var original = fire()
	items.collect(ItemCatalog.PENETRATION)
	var upgraded = fire()
	assert_eq([original.pierces_left, original.lifetime], [0, 1.5])
	assert_eq([upgraded.pierces_left, upgraded.lifetime], [1, 2.5])


func test_shotgun_fires_six_piercing_pellets_in_a_fan() -> void:
	items.collect(ItemCatalog.PENETRATION)
	fire("shotgun")
	assert_eq(world.get_child_count() - 1, 6)
	for index in 6:
		var pellet = world.get_child(index + 1)
		assert_eq([pellet.damage, pellet.pierces_left, pellet.lifetime], [4, 1, 2.5])
		assert_almost_eq(rad_to_deg(pellet.rotation), -22.5 + 9.0 * index, 0.0001)


func test_explosive_round_scales_damage() -> void:
	ship.bullet_damage = 14
	var bullet = fire("explosive")
	assert_eq(bullet.damage, 21)
	assert_eq(bullet.projectile_kind, "explosive")


func test_temporary_rounds_use_current_damage_and_speed() -> void:
	var original = fire("poison")
	ship.bullet_damage = 30
	ship.bullet_speed = 1150.0
	var poison = fire("poison")
	assert_eq([original.damage, original.poison_damage_per_second], [3, 2.0])
	assert_eq([poison.damage, poison.poison_damage_per_second], [9, 6.0])
	assert_eq(poison.velocity.length(), 1150.0)
	var explosive = fire("explosive")
	assert_eq(explosive.damage, 45)
	assert_eq(explosive.velocity.length(), 1150.0)
	fire("shotgun")
	for index in 6:
		var pellet = world.get_child(-1 - index)
		assert_eq(pellet.damage, 11)
		assert_almost_eq(pellet.velocity.length(), 1150.0, 0.001)


func test_weapon_fire_intervals() -> void:
	assert_eq(ship._get_current_fire_interval(), 0.2)
	var intervals := {"explosive": 0.42, "poison": 0.8, "shotgun": 0.14}
	for kind in intervals:
		ship.activate_temporary_weapon(kind)
		assert_eq(ship._get_current_fire_interval(), intervals[kind], kind)
