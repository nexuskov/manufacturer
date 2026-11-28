## KOV AEGIS SERIES
KOV Aegis is the manufacturer's flagship defense line: a complete replacement chassis for operators who have decided that surviving is the only stat that matters. Where other KOV lines chase speed or lethality, Aegis is built on a single corporate thesis — the human body is a liability, and KOV sells the fix.

### Design pillars
1. Layered defense across all 10 slots. Most vanilla defense lives in Skeleton and Integumentary. Aegis spreads Armor, Mitigation, and resistances into slots players don't normally associate with tanking (Face, Hands, Frontal Cortex, Legs).
2. Sealed-system fantasy. The more Aegis you install, the more your body behaves like a pressurized hull: it doesn't bleed, it doesn't flinch, it doesn't stop.
3. Product-line naming. `KOV Aegis [noun]` with an internal product code `AG-XX`. Reads like a real catalog, not a pile of random implants.


**Naming convention:** `KOV Aegis <Product Noun>` — e.g., **KOV Aegis Frame**, **KOV Aegis Hemostat**. Product codes `AG-01` through `AG-10` for flavor text and icons.

# The Set
All pieces are Legendary tier. The Dermal Lattice is Iconic (flagship). Total capacity cost across all 10 slots: `86` — a serious build investment that leaves room for weapons and utility.

## AG-01 — KOV Aegis Pain Gate
Slot: `Frontal Cortex` · Rarity: `Legendary` · Capacity: `6`
Effect: Pain-related status effects (bleeding, burning, shock) last 30% shorter. While below 50% Health, gain +8% Mitigation Strength.
Flavor: "Pain is a legacy driver. KOV deprecated it."

## AG-02 — KOV Aegis Kernel
Slot: `Operating System` · Rarity: `Legendary` · Capacity: `10`
Effect: Passive defense OS. +40 Armor and +5% Mitigation Chance, scaling with Cyberware Capacity used (up to +80 Armor / +10% at high capacity). Toggle "Aegis Protocol": while active, +15% Mitigation Strength but −5% movement speed.
Flavor: "A defense-first operating system. Runs nothing but survival."
Note: This is the hardest piece to implement — a custom OS category. See Implementation Notes.

## AG-03 — KOV Aegis Fists
Slot: `Arms` · Rarity: `Legendary` · Capacity: `8`
Effect: A heavy, reinforced cyberarm. It functions as a Gorilla Arms variant (counts as a fist weapon for brawling and Body checks). While blocking with it, you gain +40% Melee Damage Resistance and a 15% chance to reflect a portion of blocked melee damage back at the attacker. +20 Armor passively.
Flavor: "The arm is not a weapon. It is a wall."

## AG-04 — KOV Aegis Visage
Slot: `Face` · Rarity: `Legendary` · Capacity: `5`
Effect: +25 Armor. Blindness and optical reboot duration reduced by 50%. +15% Explosive Resistance (reinforced facial plating).
Flavor: "Your face is the first thing they shoot at. KOV made it the last thing that breaks."

## AG-05 — KOV Aegis Frame
Slot: `Skeleton` · Rarity: `Legendary` · Capacity: `16`
Effect: +220 Armor. +10% Mitigation Strength.
Flavor: "The human skeleton is a prototype. KOV ships the production model."

## AG-06 — KOV Aegis Grip
Slot: `Hands` · Rarity: `Legendary` · Capacity: `5`
Effect: +30 Armor. +8% Mitigation Chance while using ranged weapons. −20% recoil.
Flavor: "Steady hands. Steady nerves. Steady corpse count."

## AG-07 — KOV Aegis Signal Damper
Slot: `Nervous System` · Rarity: `Legendary` · Capacity: `8`
Effect: Incoming damage reduced by 35% (flat). Status effect duration −20%.
Flavor: "The nervous system is a liability. KOV isolated it."

## AG-08 — KOV Aegis Hemostat
Slot: `Circulatory System` · Rarity: `Legendary` · Capacity: `8`
Effect: +90 Armor. +50% Bleeding Resistance. When Health drops below 30%, instantly gain +15% Mitigation Strength for 10s (cold-blooded survival response).
Flavor: "Blood is a coolant. KOV keeps it cold."

## AG-09 — KOV Aegis Dermal Lattice (flagship)
Slot: `Integumentary System` · Rarity: `Iconic` · Capacity: `12`
Effect: +130 Armor. +25% Explosive Resistance. 5% chance to completely ignore a projectile hit.
Flavor: "Skin is a suggestion. KOV replaced it with a conclusion."

## AG-10 — KOV Aegis Anchor
Slot: `Legs` · Rarity: `Legendary` · Capacity: `8`
Effect: +90 Armor. +10% Mitigation Chance while standing still or crouching.
Flavor: "You will not be moved. You will not be broken. You will not be."
Special Effect: Nullifies fall damage



## Set Bonus: KOV Aegis Full Seal
When all 10 Aegis pieces are equipped in their correct slots:

- +10% Mitigation Strength
- +50 Armor
- −20% Health Item recharge (the body no longer prioritizes recovery; it prioritizes endurance)
Flavor: "Ten components. One conclusion: you are no longer a person with implants. You are a fortress with a pulse."

## How the build plays
It's the anti-Sandevistan build: no dodging, no hacking, no flash. Just a wall that walks.


## Implementation Notes (for the mod)
- Armor, resistances, Mitigation Chance/Strength — all hookable via TweakXL stat records on the item's .tweak entries. Straightforward.
- Flat % damage reduction (Signal Damper) — mirrors vanilla Pain Editor logic; likely needs a Redscript damage-event hook rather than a pure stat.
- Chance to ignore projectile (Dermal Lattice) — Redscript hook on the damage event; roll before damage is applied.
- Auto-block melee (Bulwark) — Redscript melee-damage hook; simpler than a full block system.
- Set bonus (Full Seal) — needs Redscript to count equipped Aegis pieces and apply a buff when the count hits 10. TweakXL alone won't do cross-slot detection.
- Acquisition — custom kov webpage in V computer with Kov delivery system to V megablock drop box.
