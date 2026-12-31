class_name Scenes
extends RefCounted
## Every conversation of the story, from Rahul's script "Borrowed Seconds, Complete Narrative" (25 Dec 2026).
## [speaker, line]; "" = narration; "@" = a cue for TalkScene ("wide", "look NAME", "hold 1.2") or for the place that plays it.
## RULE: the names FRANK and FATHER never appear before "m5_reveal". tests/unit/test_story.gd checks it.
const S := {
# ---------- PROLOGUE ----------
"wake": [
	["@", "pose DEXTER Crouch_Idle"], ["@", "wide"], ["@", "hold 1.4"],
	["MARA", "Dexter? Can you hear me?"], ["DEXTER", "Who...?"], ["MARA", "Don't stand up. Your clock is almost empty."],
	["DEXTER", "Ten seconds. What's happening?"],
	["MARA", "Listen to me. My name is Mara. I'm your sister."], ["DEXTER", "My... sister?"],
	["MARA", "I know you can't remember. The Tower damaged your memory and scattered the five archives we prepared. We need to get them back."],
	["@", "pose DEXTER Idle"], ["@", "hold 0.9"], ["@", "wide"], ["MARA", "I said don't move!"], ["@", "pose DEXTER Crouch_Idle"],
	["ITO", "She's right. You don't look like someone who should be standing."],
	["@", "sound bowl"], ["@", "offer_time"], ["@", "hold 2.4"],
	["@", "pose DEXTER Idle"], ["ITO", "There. You can breathe now."], ["DEXTER", "Why did you help me?"], ["ITO", "You were dying. I had time to spare."],
	["DEXTER", "Two bowls?"], ["ITO", "One for you. The other stays there."], ["DEXTER", "Why?"], ["ITO", "Habit."],
	["MARA", "Dexter, we need to move. One of the archives is being carried through the market. Look for a courier with a metal case."]],
# ---------- ACT ONE ----------
"m1_boss": [
	["COLLECTOR", "You're late."], ["DEXTER", "Do I know you?"], ["@", "hold 0.8"], ["COLLECTOR", "You were quicker before."], ["DEXTER", "Before what?"], ["@", "wide"], ["@", "hold 0.8"], ["COLLECTOR", "We both were."]],
"m1_after": [
	["DEXTER", "My mother..."], ["MARA", "Yes."], ["DEXTER", "She was sick."], ["MARA", "For a long time."], ["DEXTER", "Did the time help her?"],
	["MARA", "It gave her more days. It gave her that afternoon. But it couldn't cure her."],
	["DEXTER", "I remember making that little clock."], ["MARA", "That's one of the memories we needed."],
	["DEXTER", "And our father?"],
	["MARA", "He went out one morning, the week after her funeral. They found his coat by the canal. We looked for him for a year."],
	["MARA", "It's been you and me since then."]],
"m2_after": [
	["DEXTER", "That's you."], ["MARA", "Yes. I was smaller then."], ["DEXTER", "You used to throw oranges at me?"], ["MARA", "Only when you deserved it."],
	["", "It is the first time he has smiled since he woke up."], ["DEXTER", "I want to remember the rest."], ["MARA", "You will."]],
"betrayal": [
	["ITO", "You're back."], ["DEXTER", "I need to ask you something."], ["ITO", "Go ahead."],
	["DEXTER", "The Bailiffs have been following me. How did they know where I was staying?"], ["@", "hold 0.9"],
	["ITO", "They knew you were here before you woke up."], ["DEXTER", "What did you tell them?"], ["@", "hold 1.2"],
	["ITO", "My wife, Wen, and my boy, Nilo. The Bailiffs took them. They had debts. Debts they could never repay."],
	["DEXTER", "So you told them about me?"], ["ITO", "They said they would release my family if I gave them your location."],
	["DEXTER", "And you believed them?"], ["ITO", "I wanted to."],
	["ITO", "I thought I could get them home. I didn't know what they planned to do to you."],
	["DEXTER", "Where are they?"], ["ITO", "The Bailiff depot. They're keeping them there."],
	["MARA", "Dexter, the third archive signal is coming from that depot too."], ["DEXTER", "Then we're going there."],
	["ITO", "You would help me, after what I did?"], ["DEXTER", "I'm going to get your family out. Don't mistake that for forgiveness."]],
"m3_after": [
	["DEXTER", "I gave them control."], ["MARA", "You gave them access. You trusted that the safeguards would hold."], ["DEXTER", "They didn't."],
	["MARA", "No. They turned it into something we never intended."], ["DEXTER", "I built the Dial."], ["MARA", "And you built it to help people."],
	["DEXTER", "Then I'll fix what I helped create."]],
"home_m3": [
	["WEN", "You're the one who opened the door."], ["NILO", "Papa cried. He says it was the onions."],
	["ITO", "You don't pay here. Not ever."], ["DEXTER", "I pay. We are not there yet, you and me."], ["ITO", "...Then you pay a little."],
	["MARA", "There's one thing we need before we can enter the Tower's root system. The original master key."],
	["DEXTER", "Where is it?"], ["MARA", "The Drowned Bank. It's beneath the bay."], ["DEXTER", "That's convenient."],
	["MARA", "It was hidden there before the current administration took control. Pip can take you to the harbour. He owes us."]],
# ---------- ACT TWO ----------
"oru_meet": [
	["ORU", "You're the one causing trouble in the city."], ["DEXTER", "Depends who's asking."],
	["ORU", "Captain Oru. And I could use someone who knows how to break a prison door."],
	["ORU", "The Harbourmaster locked up my crew. We were carrying time for the Regent, until we found out whose time it was."],
	["DEXTER", "Let me guess. I get them out, and you take me to the bank."], ["ORU", "You get them out first. Then we talk."]],
"ferry_go": [
	["ORU", "Get on."], ["DEXTER", "You trust strangers easily."], ["ORU", "No. I just hate the Harbourmaster more."]],
"m7_wall": [
	["@", "wide"], ["@", "sound radio_lost"], ["DEXTER", "Mara?"], ["@", "hold 1.0"], ["DEXTER", "Mara, say something."],
	["ORU", "It's the sea wall. It blocks most signals."], ["DEXTER", "How long?"], ["ORU", "Until we are past it."], ["@", "hold 1.2"],
	["MARA", "Dexter."], ["DEXTER", "Mara?"], ["MARA", "Yes. Listen carefully. You are close to the bank."],
	["MARA", "Borrow as much time as you need tonight. There is no cost."],
	["ORU", "Is that your sister?"], ["DEXTER", "I think so."], ["ORU", "She doesn't sound like someone who worries about you."]],
"m8_key": [
	["@", "sound vault"], ["", "The vault opens. Inside lies the original master key."],
	["MARA", "Hold it close to your communicator, Dexter. I need to verify its signature."], ["@", "hold 0.8"],
	["@", "sound key_glow"], ["", "The marks on the key begin to glow."], ["@", "sound lock"], ["", "SIGNATURE DETECTED."], ["DEXTER", "Done."], ["MARA", "Good. Continue."], ["@", "sound radio_lost"], ["@", "hold 1.4"],
	["MARA", "Dexter! Dexter, answer me!"], ["DEXTER", "Mara?"],
	["MARA", "Thank goodness. That wasn't me! I've been trying to reach you since you disappeared behind the sea wall."],
	["DEXTER", "I heard your voice."],
	["MARA", "He got into the channel. He used recordings of me to get the key's signature."], ["DEXTER", "Who?"], ["MARA", "The Regent. He knows we have the key now."],
	["ORU", "And I assume that's bad?"], ["MARA", "Very. The Tower has reset its master lock. The old key is only a template now."],
	["MARA", "We have to cut a new one from the original drawings. Winder's Row, the old city archive."],
	["MARA", "And Dexter? Come and find me there. I'm done being a voice."]],
# ---------- ACT THREE ----------
"reunion": [
	["@", "wide"], ["", "At the end of the street, a woman is waving with both arms."],
	["MARA", "You took your time."], ["DEXTER", "I was busy."], ["MARA", "You smell like fish."], ["DEXTER", "I've had a difficult journey."], ["MARA", "You always have an excuse."],
	["DEXTER", "You're real."], ["MARA", "Unfortunately."], ["DEXTER", "I remembered you."], ["MARA", "I know. I heard the change in your voice."],
	["DEXTER", "Why were you hiding here?"],
	["MARA", "The old clockmakers never joined the Tower's network. It's one of the few places the Regent can't hear everything."],
	["DEXTER", "The drawings?"], ["MARA", "In the city archive. We'll need them to rebuild the key."]],
"m9_after": [
	["MARA", "These are the original drawings."], ["DEXTER", "They're older than I expected."], ["MARA", "The Dial was built a long time ago."],
	["MARA", "You left notes everywhere."], ["DEXTER", "I suppose I liked explaining things to myself."], ["MARA", "You still do."]],
"m10_floor": [
	["DEXTER", "This is where I built it."], ["MARA", "Yes."], ["DEXTER", "I thought it would help people."], ["MARA", "It did. For a while."],
	["DEXTER", "And then the city took it."], ["MARA", "You trusted people to protect it. That doesn't make your idea wrong."]],
"m10_key": [
	["DEXTER", "That should open the Tower."], ["MARA", "It should. But there are still two archives missing. And something under your old workbench is humming."]],
"m10_after": [
	["MARA", "Orin."], ["DEXTER", "Who?"], ["MARA", "Our friend. We grew up together."], ["MARA", "He disappeared four years ago. I searched everywhere."],
	["@", "hold 0.8"], ["DEXTER", "The Collector."], ["MARA", "What?"], ["DEXTER", "He said we were both quicker before."], ["@", "hold 1.0"],
	["MARA", "I think you've been fighting Orin."]],
"m4_boss": [
	["@", "wide"], ["MARA", "Orin!"], ["@", "look COLLECTOR"], ["@", "hold 0.9"], ["MARA", "You owe me a kite!"],
	["COLLECTOR", "...Kite?"], ["", "His hand is shaking."], ["DEXTER", "Orin. It's us."], ["COLLECTOR", "Orders. I have... orders."], ["MARA", "It's the mask! Dexter, break the mask!"]],
"m4_won": [
	["@", "look ORIN"], ["@", "hold 2.2"], ["ORIN", "Dexter?"], ["DEXTER", "You look terrible."], ["ORIN", "You too."],
	["MARA", "Four years. Four years, and all I get is \"you too\"?"], ["ORIN", "I didn't know what else to say."],
	["DEXTER", "What happened to you?"], ["ORIN", "The Bailiffs caught me. I couldn't repay my time. They made me the Collector."],
	["MARA", "They forced you to hunt people."],
	["ORIN", "The mask was tied to their command system. Every time I resisted, it punished me. I remembered pieces of us. Never enough to understand why."],
	["ORIN", "When you called me by my name, something came back."], ["MARA", "Come with us."],
	["ORIN", "You're going after the Regent."], ["DEXTER", "Yes."], ["ORIN", "Then I'm coming."]],
# ---------- ACT FOUR ----------
"m11_offer": [
	["@", "wide"], ["REGENT", "Dexter."], ["REGENT", "You have caused considerable damage to this city."], ["DEXTER", "You caused it first."],
	["REGENT", "I can make this easier."], ["MARA", "Don't listen."],
	["REGENT", "I will release every prisoner in the Night Market. All balances in that district will be cleared. The Bailiffs will withdraw."],
	["DEXTER", "And tomorrow?"], ["REGENT", "Tomorrow, people will continue to live."], ["DEXTER", "Under your control."],
	["REGENT", "Under a system that keeps them alive."], ["DEXTER", "A system that makes them pay for every second."], ["@", "hold 1.0"],
	["REGENT", "Walk away, Dexter. You cannot repair the world by destroying its foundations."], ["ORIN", "That's enough."], ["@", "sound line_dead"], ["", "The line goes dead."],
	["MARA", "He's afraid."], ["DEXTER", "Then we're in the right place."]],
"m12_boss": [
	["@", "wide"], ["MARA", "What is that?"], ["DEXTER", "I don't know."], ["@", "sound orb"], ["TOWER SYSTEM", "CREATOR COMBAT PROFILE DETECTED. AUTHENTICATION TRIAL REQUIRED."],
	["ORIN", "It knows your movements."], ["MARA", "It's using your old combat recordings! Don't fight like yourself!"]],
"m12_after": [
	["MARA", "You remembered."], ["DEXTER", "We planned all of it."], ["ORIN", "You planned this entire mess?"], ["DEXTER", "Apparently."],
	["MARA", "We knew the Tower would try to pull the creator key out of his head. That's why we hid it in five places."],
	["DEXTER", "The last thing is the root control chamber."], ["MARA", "The key and the five archives will tell it who you are."]],
# ---------- ACT FIVE ----------
"m5_boss": [
	["@", "wide"], ["@", "sound bell"], ["", "Above a deep shaft, the great clock turns. Somebody is waiting under it."],
	["REGENT", "You finally made it."], ["DEXTER", "It's over."], ["REGENT", "You still believe that?"], ["DEXTER", "I know what you did to this city."],
	["REGENT", "You know what the system became. You don't know why it was built."], ["DEXTER", "I know it wasn't built to steal people's lives."],
	["REGENT", "And yet it keeps millions alive."], ["MARA", "By taking from the people who have the least."],
	["REGENT", "The world does not distribute time fairly, Mara. It never did."], ["@", "hold 1.2"],
	["REGENT", "You have all made your choices. Now I will make mine."]],
"m5_reveal": [
	["@", "look REGENT"], ["@", "hold 0.6"], ["@", "mask_off"], ["@", "hold 2.6"],
	["DEXTER", "No..."], ["MARA", "Father?"], ["ORIN", "What?"], ["@", "look REGENT"], ["@", "hold 1.0"],
	["REGENT", "Hello, Dexter."], ["DEXTER", "Frank?"], ["REGENT", "It's been a long time."], ["@", "named"],
	["DEXTER", "You were dead."], ["FRANK", "No."], ["MARA", "We looked for you."], ["FRANK", "I know."], ["MARA", "You left us."], ["@", "hold 0.8"],
	["FRANK", "Your mother was dying. Do you remember that?"], ["DEXTER", "I remember her being sick."],
	["FRANK", "She needed more time than we could give her. Our neighbours gave what they had. It could not keep up with her illness."],
	["FRANK", "I watched the clock on her wrist fall. I watched people give away hours of their lives to save her. And she still died."],
	["MARA", "You can't blame them for that."],
	["FRANK", "I don't. I blame a world where survival depends on whether someone is willing to give."],
	["DEXTER", "So you built the system?"],
	["FRANK", "I helped build the first central network. If time could be collected, and given out by need, no family would suffer what ours did."],
	["DEXTER", "You could have made it voluntary."],
	["FRANK", "Voluntary was never enough. Some people gave everything. Others kept everything."], ["MARA", "So you decided to force everyone."],
	["FRANK", "I decided that someone had to make difficult choices."], ["DEXTER", "And the loans?"],
	["FRANK", "A reserve. A way for people to receive time before they earned it."], ["DEXTER", "With interest."], ["FRANK", "The system needed repayment to keep running."],
	["DEXTER", "You gave the wealthy exemptions, and made the poor repay years they didn't have."], ["@", "look FRANK"], ["@", "hold 1.4"],
	["DEXTER", "You didn't fix the system. You became the system."], ["FRANK", "I kept it running."], ["MARA", "You took away people's choices."],
	["FRANK", "Choice was what failed your mother!"],
	["MARA", "No. She died because she was sick. The people around her gave her that afternoon. They gave her love."],
	["MARA", "You took that lesson and turned it into an excuse to control everyone."],
	["FRANK", "I couldn't save her."], ["DEXTER", "Neither could I."], ["DEXTER", "But I never wanted to own everyone else's life because of it."], ["@", "hold 1.2"],
	["FRANK", "If I let this system go, people will die."], ["DEXTER", "People are dying because of it."], ["FRANK", "There will never be enough time for everyone."],
	["DEXTER", "Then let people decide what they're willing to give. Let them help each other without chains."],
	["FRANK", "And when they refuse?"], ["DEXTER", "Then you cannot force them."],
	["FRANK", "I won't let you destroy what I spent my life building."], ["DEXTER", "Then you'll have to stop me."]],
"m5_mercy": [
	["@", "look FRANK"], ["@", "hold 1.0"], ["FRANK", "Do it."], ["FRANK", "You've won. Finish it."], ["@", "look DEXTER"], ["@", "hold 1.2"], ["DEXTER", "No."],
	["FRANK", "You think I deserve mercy?"], ["DEXTER", "This isn't about what you deserve."],
	["MARA", "Dexter. The original configuration is still here."], ["DEXTER", "Can we restore it?"], ["MARA", "Yes. But it has to be the protocol you designed. Go to the console."]],
"m5_fate": [
	["@", "sound power_down"], ["", "The great clock stops giving orders. All over the city, the Bailiffs' radios go quiet."],
	["FRANK", "What happens now?"], ["DEXTER", "You answer for what you did."], ["FRANK", "To whom?"], ["MARA", "To the people you made pay for your choices."],
	["@", "hold 0.8"], ["FRANK", "I only wanted to save people."], ["DEXTER", "I believe you."], ["@", "hold 1.0"],
	["DEXTER", "But wanting to save someone doesn't give you the right to own their life."], ["FRANK", "I don't expect you to forgive me."], ["DEXTER", "You shouldn't."],
	["@", "sound crowd_up"], ["ORIN", "The guards outside have stopped taking orders. The people are coming up the stairs."],
	["MARA", "You'll face an inquiry. You'll answer for every forced collection, and every person who died because of them."], ["FRANK", "I understand."],
	["@", "look DEXTER"], ["@", "hold 1.0"], ["DEXTER", "I wanted my father back."], ["DEXTER", "I didn't know I'd find you like this."], ["@", "look FRANK"], ["@", "hold 1.8"]],
}

static func has(id: String) -> bool:
	return S.has(id)

static func of(id: String) -> Array:
	return S.get(id, [])
