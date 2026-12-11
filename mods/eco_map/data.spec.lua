mtt.register("eco_map data storage", function(callback)
	local store = eco_map.data_storage
	assert(store)

	local pos = { x=-1000, y=-1000, z=-1000 }
	store:set(pos, { x=1 })
	assert(store:get(pos).x == 1)

	store:merge(pos, { y=2 })
	local data = store:get(pos)
	assert(data.x == 1)
	assert(data.y == 2)

	store:set(pos, nil)
	assert(store:get(pos) == nil)
	callback()
end)
