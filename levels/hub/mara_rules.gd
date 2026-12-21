extends RefCounted
## Pure rule for Mara's three states (STORY: steady 0-4, flicker 5-9, silent at 10). No engine/autoload use, so it is unit-tested.
## Max debt = the credit line (10, more with the shop upgrade). Flicker starts at half of it, silence at the max.
const STEADY := &"steady"
const FLICKER := &"flicker"
const SILENT := &"silent"

static func state_for_debt(debt: float, credit_line: float) -> StringName:
	if debt >= credit_line - 0.001:
		return SILENT
	if debt >= credit_line * 0.5 - 0.001:
		return FLICKER
	return STEADY
