class_name ToloHurtBox
extends Area2D
## Damage intake for Tolo and for his illusory copies.
##
## AnansiSpider.perform_silk_bite() walks HitboxArea's overlapping bodies *and*
## areas and calls on_hit() on whatever it finds — so a damage volume modelled
## as an Area2D gets reached as the Area2D itself, never as the entity that owns
## it. This forwards the call one level up.
##
## Tolo and ToloCopy each carry exactly one of these, and nothing else of
## theirs sits on the hitbox's layer: a second hittable node on layer 3 would
## take the same Silk Bite a second time.


## Called by AnansiSpider (its HitboxArea has collision_mask = 4). Returns the
## damage the owner claims to have taken — 0 for an illusion.
func on_hit(damage: int) -> int:
	var target: Node = get_parent()
	if target != null and target.has_method("on_hit"):
		return int(target.on_hit(damage))
	return 0
