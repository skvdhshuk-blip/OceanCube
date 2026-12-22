class_name BoatHold
extends RefCounted
## What the boat has caught: a count per fish species (pure data, no nodes).
##
## Saved by species display name, so reordering the species list does not scramble a save,
## and a species that no longer exists is simply ignored when loading.

var _species: Array[FishSpecies] = []
var _counts := PackedInt32Array()


func setup(species_list: Array[FishSpecies]) -> void:
	_species = species_list
	_counts.resize(species_list.size())
	_counts.fill(0)


func get_species_count() -> int:
	return _species.size()


func get_species(species_index: int) -> FishSpecies:
	return _species[species_index]


## Records one catch of the species at [param species_index].
func add(species_index: int) -> void:
	if species_index >= 0 and species_index < _counts.size():
		_counts[species_index] += 1


func get_count(species_index: int) -> int:
	return _counts[species_index]


func get_total_count() -> int:
	var total := 0
	for amount: int in _counts:
		total += amount
	return total


## Combined weight of everything in the hold, in kilograms.
func get_total_weight() -> float:
	var total := 0.0
	for i: int in _counts.size():
		total += float(_counts[i]) * _species[i].weight_kg
	return total


## Index of the caught species with the highest [member FishSpecies.rarity] (the heavier one on a
## tie), or -1 while the hold has never held a fish.
func get_rarest_species() -> int:
	var best := -1
	for i: int in _counts.size():
		if _counts[i] <= 0:
			continue
		if best < 0 or _species[i].rarity > _species[best].rarity or (
			_species[i].rarity == _species[best].rarity and _species[i].weight_kg > _species[best].weight_kg
		):
			best = i
	return best


## Species display name -> count, for saving.
func to_dictionary() -> Dictionary:
	var data := {}
	for i: int in _counts.size():
		data[_species[i].display_name] = _counts[i]
	return data


## Restores counts saved by [method to_dictionary]. Unknown names and bad values are ignored.
func load_dictionary(data: Dictionary) -> void:
	_counts.fill(0)
	for i: int in _counts.size():
		var saved: Variant = data.get(_species[i].display_name, 0)
		if saved is int:
			_counts[i] = maxi(saved as int, 0)
