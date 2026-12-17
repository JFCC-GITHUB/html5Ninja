# The hero as a 13 x 9 x 24 stack, front = +y. Built from boxes, mirrored left/right.
class_name NinjaModel

const SUIT := 1
const SKIN := 2
const RED := 3
const STEEL := 4
const WRAP := 5 # leg / arm wraps

static func build() -> StackModel:
	var m := StackModel.new(13, 9, 24)
	m.palette = [Color.TRANSPARENT, Color("2a2f45"), Color("f0c9a0"), Color("d8333a"), Color("b9c2d0"), Color("5a6078")]
	m.box(1, 3, -1, 2, 0, 8, SUIT)                 # legs
	m.box(1, 3, 3, 3, 0, 1, SUIT)                  # toes
	m.box(1, 3, -1, 2, 3, 4, WRAP)                 # shin wraps
	m.box(-4, 4, -2, 2, 9, 16, SUIT, false)        # torso
	m.box(-5, 5, -2, 2, 14, 16, SUIT, false)       # shoulders
	m.box(-4, 4, -2, 2, 9, 10, RED, false)         # belt
	m.box(0, 0, -3, -3, 6, 9, RED, false)          # belt tail
	m.box(5, 6, -1, 1, 8, 16, SUIT)                # arms
	m.box(5, 6, -1, 1, 8, 9, WRAP)                 # gloves
	m.box(-3, 3, -3, 3, 17, 23, SUIT, false)       # head / hood
	m.box(-3, 3, -3, -3, 17, 17, 0, false)
	for x in [-3, 3]:
		for y in [-3, 3]:
			m.box(x, x, y, y, 17, 23, 0, false)    # round the corners
	m.box(-2, 2, 3, 3, 19, 21, SKIN, false)        # face slit
	m.box(-1, 1, 3, 3, 20, 20, SUIT, false)        # eyes
	m.put(1, 3, 20, SUIT); m.put(0, 3, 20, SKIN, false)
	m.box(-3, 3, -3, 3, 22, 22, RED, false)        # headband
	m.box(0, 0, -4, -4, 21, 22, RED, false)        # headband tail
	m.box(-3, 3, -3, 3, 16, 16, RED, false)        # scarf
	m.box(0, 1, -4, -4, 13, 16, RED, true)         # scarf tail
	for t in 17:                                   # sword on the back, shoulder to hip
		m.put(-3 + t * 6 / 16, -3, 20 - t, STEEL, false)
	m.put(-3, -3, 21, WRAP, false)
	m.compute_shade()
	return m
