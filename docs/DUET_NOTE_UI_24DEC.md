# Note 2 for Claude Duet, 24 Dec 2026: the game's new UI look

The game now has its own typeface and UI, drawn in code. **Menus are pawn tickets, results are receipts, seconds are a clock dial.**

## Cancelled (the game draws these itself now)
- Old order 8.1, all icons
- Old order 8.2, rank letters

## Still needed, in this order. Do them AFTER the models c1 to c4
1. **Portraits** (old 8.3 plus Book 2, section 7): 512 x 512 PNG, transparent, head and shoulders, 3/4 view, eyes at y = 215 px. `por_debtor`, `por_mara_steady`, `por_mara_real`, `por_ito`, `por_ito_wife`, `por_orin`, `por_collector`, `por_pawnbroker`, `por_ilse`, `por_oru`, `por_marrow`, `por_tansy`, `por_harbourmaster`, `por_foreman`, `por_echo`, `por_clerk`
2. **Mission cards** `card_m1` to `card_m12` (old 8.4): 1024 x 576 JPG, right third dark, no text
3. **App icon and store picture** (old 8.6). No text: we add the name in our own typeface

## Colours to match
| Use | Colour |
|---|---|
| Night (dark areas) | `#0D0A16` |
| Ticket paper | `#EEE2C6` |
| Brass (money) | `#EDB34D` |
| Time | `#4DE6F7` |
| Debt | `#FF4566` |

Zip name: `bs3d_art_c5.zip`.
