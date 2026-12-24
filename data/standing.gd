class_name Standing
extends RefCounted
## The game's two ratings, in the game's own words. Letters D..SSS stay inside the code and the save file only.
## In a fight: how you stand with TIME (Tempo). After a job: how you stand with the LENDERS (the stamp on the receipt).
const TEMPO: Array[String] = ["LATE", "WAKING", "TICKING", "ON TIME", "AHEAD", "RACING", "TIMELESS"]
const JOB := {"D": "DEFAULTED", "C": "OVERDUE", "B": "PART PAID", "A": "PAID", "S": "PAID IN FULL", "SS": "IN CREDIT", "SSS": "DEBT FREE"}
const NOTE := {"D": "They have your address.", "C": "They will call again.", "B": "It is something.", "A": "Nobody followed you home.",
	"S": "They counted it twice.", "SS": "The city owes you.", "SSS": "There is no record of you at all."}
const COLORS: Array[Color] = [
	Color(0.74, 0.70, 0.68), Color(0.45, 0.80, 1.0), Color(0.40, 0.97, 0.80), Color(1.0, 0.82, 0.34),
	Color(1.0, 0.55, 0.22), Color(1.0, 0.32, 0.45), Color(1.0, 0.45, 0.95)]
const STEPS := 7

static func index(letter: String) -> int:
	return StyleMeter.RANKS.find(letter)

static func job(letter: String) -> String:
	return JOB.get(letter, "")

static func color(letter: String) -> Color:
	return COLORS[maxi(index(letter), 0)]

## Ink for the rubber stamp: red while you owe, blue when it is paid, green when they owe you.
static func ink_of(stamp: String) -> Color:
	var i := index(String(JOB.find_key(stamp)) if JOB.find_key(stamp) != null else "")
	return Color(0.76, 0.10, 0.22) if i < 3 else (Color(0.10, 0.25, 0.62) if i < 5 else Color(0.05, 0.42, 0.30))

## The seal of a job: a clock with seven parts, one filled for every step.
static func seal(c: CanvasItem, at: Vector2, r: float, letter: String, col: Color) -> void:
	var n := index(letter) + 1
	for i in STEPS:
		var a := -PI / 2 + TAU * i / STEPS
		c.draw_arc(at, r, a + 0.09, a + TAU / STEPS - 0.09, 8, Color(col, col.a * (1.0 if i < n else 0.25)), r * 0.42, true)
	c.draw_circle(at, r * 0.34, col if n >= STEPS else Color(col, col.a * 0.45))
