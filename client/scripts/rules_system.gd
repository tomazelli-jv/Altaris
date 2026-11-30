extends RefCounted
## Pure rule shared by the local coordinator and tests.
static func modifier(value: int) -> int:
	return int(floor(float(value) / 5.0) - 1) * 2
