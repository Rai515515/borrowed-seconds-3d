# BORROWED SECONDS 3D: Story Bible v5 (25 Dec 2026)

Replaces v4. Source: Rahul's script "Borrowed Seconds, Complete Narrative and Gameplay Script". **Spoilers for everything.** All of this is in the game.
Conversations: `data/story/scenes.gd`. Lines during play: `data/story/*.tres`. Townspeople: `data/townsfolk.gd`.

## One line
Dexter wakes with ten seconds and no memory, gets back the five pieces of who he was, and finds that the masked ruler who turned his gift into a debt machine is his own father.

## Rahul's three rules (never break them)
1. **Frank stays unknown** until the mask comes off in the last fight. No name, face, voice hint or family hint before that. `tests/unit/test_story.gd` fails if a line breaks this.
2. **Orin twice:** the first Collector fight asks the question, the second answers it. Both are played, neither is only a cutscene.
3. **Grief explains Frank, it does not excuse him.** He is not killed, and he is not forgiven.

## Decisions of 25 Dec (Rahul)
| Question | Answer |
|---|---|
| Endings | One, as scripted. Top ratings on every job OR 30 seconds or less borrowed adds a short extra scene |
| Their father | One quiet line after Memory 1: he walked out, they found his coat by the canal |
| Whose time do you borrow? | The Tower's loans. The Regent sees each one |
| Music | Dark synth |

## What really happened
1. Dexter's mother was ill. Neighbours gave her time. She got one more afternoon in the sun, and died.
2. Dexter built the Dial so people could GIVE time. He signed an agreement with the city and trusted its safeguards.
3. His father Frank watched the same death and learned the opposite lesson. He vanished, helped build the central network, and became the Regent: loans, interest, forced collection.
4. Four nights before the game, Dexter and Mara hid his creator code in five memory archives. He broke into the Tower. The quarantine wiped him and scattered the archives.
5. Orin, their childhood friend, could not pay. The Bailiffs put him in the Collector's mask four years ago.

## Script scene -> where it is in the game
| Script | Mission (board number) | Ends with |
|---|---|---|
| Prologue | New game: film, then Ito's stall | Ten seconds |
| 1.1 The runner | 1 First Loan | First Collector duel. Memory 1, mother |
| 1.2 The rooftops | 2 Interest Rates | Memory 2, half an orange |
| 1.3 The betrayal | Ito's stall after 2 | Ito told them |
| 1.4 The depot | 3 Repossession | Wen and Nilo free. Memory 3, the signature |
| 2.1 The master key | Low Tide + 4 Dead Freight | Oru's crew free |
| 2.2 The crossing | 5 Night Ferry | Mara's voice is wrong |
| 2.3 The Drowned Bank | 6 The Drowned Bank | "That wasn't me!" |
| 3.1 Reunion | Arriving in Winder's Row | Mara in person |
| 3.2 The city archive | 7 Paper Trail | The drawings |
| 3.3 The old factory | 8 The Old Workshop | New key. Memory 4, three friends |
| 3.4 The Collector | 9 Foreclosure | Orin is free |
| 4.1, 4.2 The offer, the climb | 10 The Long Stair | "He's afraid" |
| 4.3 Mirror Hall | 11 The Mirror Hall | Mirror Sentinel. Memory 5, the plan |
| 5.1 to 5.5 | 12 The Regent | Mask off, console, Frank's fate |
| Epilogue | Two films, then credits | A bowl for whoever needs it |
| Extra (earned) | After the epilogue | Frank gives time away, by choice, for the first time |

## Small repairs to the script (so it does not contradict itself)
| Script said | Problem | In the game |
|---|---|---|
| 3.3 "we need the final archive first", then finds the 4th | It is not the final one | "There are still two archives missing" |
| Memory 5: the master key is on the table | It was hidden in the bank for years | The key is not in that memory |
| 2.2 he shows the key on the ferry | He gets it in 2.3 | He shows it in the vault |
| Dexter: "You were dead" | Nobody had said so | The coat by the canal |
| Falling in a fight | "No resurrection" | A plain retry, no story reason |

## People and voices
| Who | Says things like |
|---|---|
| **Dexter** | Short, dry, warmer as he remembers. Always "Dexter" |
| **Mara** | Fast, teasing, practical |
| **Orin** | Deadpan. Counts things |
| **The Regent / Frank** | Calm, exact. Never raises his voice, except once |
| **Ito** | Few words, food |
| **Oru** | Loud, tired of everybody |
