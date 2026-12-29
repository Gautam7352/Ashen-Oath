class_name StoryData
extends RefCounted

## Original dark-whimsical story, reactive NPC dialogue trees, quests, and Codex lore
## for Ashen-Oath (docs/story-and-world-bible.md).

const QUESTS: Dictionary = {
	"main_ch1_clapper": {
		"title": "The Broken Chime",
		"type": "main",
		"objective": "Find the Bronze Clapper in Warden's Sanctum",
		"steps": [
			"Enter the Old Graveyard north of Ashen Village.",
			"Defeat the Bell-Keeper to claim the Iron Chapel Key.",
			"Unlock the Abandoned Crypt and light the Twin Braziers.",
			"Vanquish The Crypt Warden and reclaim Sunbell Shard #1.",
		],
	},
	"side_rescue_tomas": {
		"title": "A Tired Sellsword",
		"type": "side",
		"objective": "Find the Cage Key and free Ser Tomas in the Graveyard",
		"reward_gold": 120,
		"reward_xp": 140,
	},
	"side_hungry_well": {
		"title": "The Hungry Well",
		"type": "side",
		"objective": "Toss gold into the mossy Graveyard Well (3 times)",
	},
}

const LORE_ENTRIES: Dictionary = {
	"lore_01_dimming": {
		"title": "The Night of the Dimming",
		"hint": "Ch.1 — Ashen Village",
		"body": "When the Sunbell cracked three winters past, dawn forgot how to climb the ridge. Only the Village Ember remembers warmth — and binds those foolish enough to swear the Ashen Oath.",
	},
	"lore_02_sexton": {
		"title": "Sexton's Ledger — Entry I",
		"hint": "Ch.1 — Old Graveyard (SW)",
		"body": "The dead don't moan for hunger; they moan for sleep. Someone put a brass cage around the bell's tongue. My shovels broke twice on the old warden's crypt gate.",
	},
	"lore_03_vaelor": {
		"title": "Torn Note — Sealed M.V.",
		"hint": "Ch.1 — Abandoned Crypt Library",
		"body": "Forgive me, Sera. The bronze was never hollow — it *sang*. I shattered the Sunbell to keep the Choir buried, not to steal your dawn. Tell the Warden to hold the doors shut.",
	},
	"lore_04_warden": {
		"title": "Warden's Oath Tablet",
		"hint": "Ch.1 — Abandoned Crypt Ossuary",
		"body": "Let no Oathbound ring what sleeps beneath. If my bones break before spring returns, may the next fool strike harder than mercy.",
	},
	"lore_05_well": {
		"title": "Soggy Rhyme",
		"hint": "Ch.1 — Old Graveyard Hungry Well",
		"body": "One coin for sorrow, two coins for bread, three coins wake the gold beneath the moss-lined bed.",
	},
	"lore_06_ch1_victory": {
		"title": "Chime Fragment I — The Warning",
		"hint": "Ch.1 Boss — Warden's Sanctum",
		"body": "As the Crypt Warden crumbles, the Bronze Clapper hums with a cold psychic whisper: 'Four seals remain. Vaelor did not betray you.'",
	},
	"lore_07_abbey": {
		"title": "Sister Maren's Last Entry",
		"hint": "Ch.2 — Sunken Mire",
		"body": "We kept the mire behind iron shutters and prayed to the Silver Rim. Turn your back on the stone angels in the Cloister only if you wish to wear their shadow.",
	},
	"lore_08_ch2_victory": {
		"title": "Chime Fragment II — The Rooted Song",
		"hint": "Ch.2 Boss — Brood Bell Tower",
		"body": "The Silver Rim chimes pure emerald light over the Mire. Inside is carved a single harbor seal: 'Sail to Sunken Cove. The Ferryman remembers Sera.'",
	},
	"lore_09_cove": {
		"title": "Chime Fragment III — Salt & Ghostlight",
		"hint": "Ch.3 — Sunken Cove",
		"body": "Captain Dreadhollow laughed as his cutlass dissolved to seafoam: 'Keep sailing north, Oathbound. The Baron didn't steal the sun — he caged the storm inside it.'",
	},
	"lore_10_twist": {
		"title": "Chime Fragment IV — Sera's Lullaby",
		"hint": "Ch.4 — Vaelor's Lab",
		"body": "Vaelor's journal trembles with grief: 'The Hollow Choir fed on her fever through the bell's hum. I broke it into five songs so no single chime could wake what waits beneath the Crater.'",
	},
	"lore_11_wastes": {
		"title": "Ashen Surveyor's Last Entry",
		"hint": "Ch.5 — Shattered Wastes",
		"body": "Across the burning stones of the Shattered Wastes, steel barely scratches the Choir. Strike with Psychic & Ethereal steel, watch the glowing floor runes, and do not blink.",
	},
	"lore_12_ending_reforge": {
		"title": "Ending I — Dawn Ascent (Reforged)",
		"hint": "Act III Finale — Mercy Ending",
		"body": "You bind the Hollow Choir inside a fresh Ashen Oath. Warm gold breaks over Ashen Village for the first time in three winters. The Sunbell rings whole — and New Game+ Dawn Ascent awaits!",
	},
	"lore_13_ending_shatter": {
		"title": "Ending II — Void-Touched (Shattered)",
		"hint": "Act III Finale — Ruin Ending",
		"body": "You shatter the final bronze shard and drink the Choir's whisper. Purple stars glitter above the Ember; your blades hum with permanent Psychic fury.",
	},
}


static func get_npc_dialogue(npc_id: String, ctx: Dictionary) -> Dictionary:
	var deaths: int = int(ctx.get("deaths", 0))
	var boss_slain: bool = bool(ctx.get("boss_slain", false))
	var tomas_freed: bool = bool(ctx.get("tomas_freed", false))
	var last_killer: String = String(ctx.get("last_killer", ""))
	var ch1_secrets: int = int(ctx.get("ch1_secrets", 0))

	match npc_id:
		"bram":
			var line := "Another Oathbound. Good — my last customer forgot to die cleanly and left his ribs on my anvil."
			if boss_slain:
				line = "You actually cracked the Crypt Warden? Bring me that bronze shard if you want steel that bites legends."
			elif deaths > 0 and last_killer != "":
				line = "Back from the Ember, eh? %s got you? Roll through the red ring, swing once, and stop hugging cold stone." % last_killer
			elif ch1_secrets >= 2:
				line = "Half the village threw their backs out on those old crypt tricks, and you're hauling treasure like a cart horse."
			return {
				"name": "Bram the Ember-Smith",
				"mood": "Gruff • Blacksmith",
				"text": line,
				"options": [
					{"label": "Open Forge, Gems & 100% Resale [I]", "action": "open_inventory"},
					{"label": "Ask about upgrading gear (+1 to +5)", "action": "reply", "reply": "Every piece you salvage or bring me can be tempered up to +5 with gold. I pay 100% resale so you never fear trying weird builds."},
					{"label": "Leave", "action": "close"},
				],
			}
		"vespera":
			var line := "The Sunbell shattered into five songs. Bring me the first piece from the Crypt — and knock before waking a lich."
			if boss_slain:
				line = "Wait... read the tablet inside the Clapper. The Crypt Warden wasn't hoarding treasure. He was locking something *in*."
			elif deaths >= 2:
				line = "Death # %d already? The Ember doesn't mind, darling — it only asks you spend your Skill Points before visiting the floor again." % deaths
			return {
				"name": "Vespera, Weaver of Cinders",
				"mood": "Dry • Mystic",
				"text": line,
				"options": [
					{"label": "Open Multi-Class Skill Trees [C]", "action": "open_skills"},
					{"label": "Read the Story Codex [J]", "action": "open_codex"},
					{"label": "Ask about the Ashen Oath", "action": "reply", "reply": "When you fall, the Ember pulls you back — yet every wound you carve into the Dark stays burned. Even a doomed charge weakens a boss."},
					{"label": "Leave", "action": "close"},
				],
			}
		"pip":
			var line := "Psst! Secrets leave whispers. Want a hint for the Old Graveyard or Abandoned Crypt?"
			if ch1_secrets >= 6:
				line = "SIX out of SIX?! You're mad! Take my finest cartographer's bow — Chapter 1 is completely stripped clean!"
			return {
				"name": "Pip the Lantern-Bearer",
				"mood": "Excited • Cartographer",
				"text": line,
				"options": [
					{"label": "Graveyard Secret Hint (Free)", "action": "reply", "reply": "Three secrets hide outside: a glowing Sword in the Stone (SE), a mossy Hungry Well that loves 3 coins (center), and a cracked stone wall in the NE Bone Orchard!"},
					{"label": "Crypt Secret Hint (Free)", "action": "reply", "reply": "Pull the bookcase lever in the West Library, smash behind the East sarcophagus, and light BOTH Twin Braziers to unseal the Warden's gate!"},
					{"label": "Open Fast-Travel Map [M]", "action": "open_map"},
					{"label": "Leave", "action": "close"},
				],
			}
		"tomas":
			if not tomas_freed:
				return {
					"name": "Ser Tomas (Imprisoned)",
					"mood": "Exhausted • Knight",
					"text": "Ah! Hello, stranger. Mind fetching the brass Cage Key off the Bell-Keeper Ghoul up northwest? This draft is murder on my knees.",
					"options": [
						{"label": "I'll find the key!", "action": "close"},
					],
				}
			return {
				"name": "Ser Tomas, the Tired Sellsword",
				"mood": "Loyal • Companion",
				"text": "I retired twice, you know. Yet here I am, polishing my shield because you actually look like you might ring that bell.",
				"options": [
					{"label": "Toggle Companion Follow", "action": "toggle_companion"},
					{"label": "Any tactical advice?", "action": "reply", "reply": "Swap to your Ethereal blade with [Tab] when violet Wraiths appear, and lure skeletons over spike traps or exploding oil casks!"},
					{"label": "Leave", "action": "close"},
				],
			}
		_:
			return {"name": "Traveler", "mood": "Quiet", "text": "Stay close to the Ember.", "options": [{"label": "Leave", "action": "close"}]}
