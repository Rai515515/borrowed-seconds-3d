#!/usr/bin/env python3
"""usage: tools/ledger_tick.py <step id> <evidence text>   ticks the ledger line for that step."""
import sys
step, text = sys.argv[1], sys.argv[2]
p = 'docs/STEP_LEDGER.md'
lines = open(p).read().splitlines()
hit = False
for i, l in enumerate(lines):
    if l.startswith('- [ ] **%s**' % step):
        lines[i] = '- [x] **%s** — %s' % (step, text)
        hit = True
if not hit:
    sys.exit('no open ledger line for ' + step)
open(p, 'w').write('\n'.join(lines) + '\n')
print('ticked', step)
