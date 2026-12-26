extends RefCounted

# World coordinates in logical pixels. Y grows down. Checkpoint order is stable across saves.
const WIDTH = 12200
const DECKS = [
	Rect2(0,262,686,110),
	Rect2(918,262,222,110),
	Rect2(1372,262,428,110),
	Rect2(1800,54,240,110),
	Rect2(2272,54,168,110),
	Rect2(2672,54,168,110),
	Rect2(3072,54,228,110),
	Rect2(3300,106,150,110),
	Rect2(3450,158,150,110),
	Rect2(3600,210,150,110),
	Rect2(3750,262,1110,110),
	Rect2(4860,210,130,110),
	Rect2(4990,158,130,110),
	Rect2(5120,106,130,110),
	Rect2(5250,54,250,110),
	Rect2(5732,54,168,110),
	Rect2(6132,54,168,110),
	Rect2(6532,54,218,110),
	Rect2(6750,106,150,110),
	Rect2(6900,158,150,110),
	Rect2(7050,210,150,110),
	Rect2(7200,262,240,110),
	Rect2(7672,262,358,110),
	Rect2(8030,158,240,110),
	Rect2(8270,262,310,110),
	Rect2(8580,158,210,110),
	Rect2(8790,262,210,110),
	Rect2(9300,262,600,110),
	Rect2(10132,262,2068,110),
]
const SOLID_X = [4860,4990,5120,5250,8030,8580]
const EXTRA = [Rect2(1600,54,200,16),Rect2(11780,211,122,16),Rect2(11930,161,96,16),Rect2(12040,216,150,16)]
const UPPER = [Rect2(5770,2,144,14),Rect2(5920,-50,145,14),Rect2(6070,-102,149,14),Rect2(6224,-50,72,14)]
const GAPS = [Rect2(9000,262,300,0),Rect2(9900,262,232,0)]
const SHUTTLES = [2440,5900]
const GATES = [
	Vector3(686,262,3),
	Vector3(1140,262,7),
	Vector3(2040,54,6),
	Vector3(2440,54,2),
	Vector3(2840,54,4),
	Vector3(5500,54,6),
	Vector3(5900,54,3),
	Vector3(6300,54,7),
	Vector3(7440,262,2),
]
const BEACONS = [
	Vector2(593,262),
	Vector2(1032,262),
	Vector2(1420,262),
	Vector2(1890,54),
	Vector2(2320,54),
	Vector2(2720,54),
	Vector2(3120,54),
	Vector2(3840,262),
	Vector2(4480,262),
	Vector2(4700,262),
	Vector2(5330,54),
	Vector2(5780,54),
	Vector2(6180,54),
	Vector2(6580,54),
	Vector2(7280,262),
	Vector2(7720,262),
	Vector2(8150,158),
	Vector2(8370,262),
	Vector2(8690,158),
	Vector2(8880,262),
	Vector2(9420,262),
	Vector2(9810,262),
	Vector2(10190,262),
	Vector2(10500,262),
	Vector2(10730,262),
	Vector2(11200,262),
	Vector2(11540,262),
	Vector2(11730,262),
]
const BELTS = [Vector3(1460,1590,82),Vector3(4500,4660,-85)]
const RAMS = [4020,4260]
