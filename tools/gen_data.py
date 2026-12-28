#!/usr/bin/env python3
"""Writes the .tres gameplay data. Edit the tables here (or the .tres files) to rebalance."""
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "resources")


def val(v):
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{val(k)}: {val(x)}" for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "PackedStringArray(" + ", ".join(val(x) for x in v) + ")"
    if isinstance(v, tuple):
        return "Color(%s, %s, %s, 1)" % v
    return repr(v)


def tres(folder, script, cls, data):
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
    with open(os.path.join(ROOT, folder, data["id"] + ".tres"), "w") as f:
        f.write(f'[gd_resource type="Resource" script_class="{cls}" format=3]\n\n')
        f.write(f'[ext_resource type="Script" path="res://scripts/core/defs/{script}.gd" id="1"]\n\n')
        f.write('[resource]\nscript = ExtResource("1")\n')
        for k, v in data.items():
            f.write(f"{k} = {val(v)}\n")


def item(id, name, slot, icon, **kw):
    tres("items", "item_def", "ItemDef", dict(id=id, name=name, slot=slot, icon=icon, **kw))


W = "weapon"
item("short_sword", "Pilgrim's Sword", W, "sword", layer="weapon_sword", dmg_min=4, dmg_max=9, durability=40, price=60)
item("war_sword", "Knightly Longsword", W, "sword", layer="weapon_sword", dmg_min=8, dmg_max=16, durability=55, req_str=22, price=240, level=5)
item("dagger", "Ritual Dagger", W, "dagger", layer="weapon_dagger", dmg_min=3, dmg_max=7, durability=30, attack_time=0.42, price=40)
item("khopesh", "Bronze Khopesh", W, "khopesh", layer="weapon_khopesh", dmg_min=6, dmg_max=13, durability=45, req_str=16, price=180, level=3)
item("mace", "Flanged Mace", W, "mace", layer="weapon_mace", dmg_min=7, dmg_max=12, durability=60, req_str=18, attack_time=0.72, price=150, level=2)
item("axe", "Crypt Axe", W, "axe", layer="weapon_axe", dmg_min=6, dmg_max=17, durability=45, req_str=20, attack_time=0.75, price=200, level=4)
item("staff", "Ash Staff", W, "staff", layer="weapon_staff", style="staff", dmg_min=3, dmg_max=8, durability=40, attack_time=0.66, attack_range=1.6, price=60, bonuses={"spell_power": 10})
item("ankh_staff", "Ceremonial Staff", W, "staff", layer="weapon_staff", style="staff", dmg_min=6, dmg_max=12, durability=50, req_int=22, attack_time=0.66, attack_range=1.6, price=280, level=5, bonuses={"spell_power": 25})
item("hunting_bow", "Hunting Bow", W, "bow", layer="weapon_bow", style="bow", dmg_min=5, dmg_max=11, durability=50, attack_time=0.7, attack_range=7.0, price=70)
item("war_bow", "Hyperborean Bow", W, "bow", layer="weapon_bow", style="bow", dmg_min=10, dmg_max=18, durability=60, req_dex=24, attack_time=0.68, attack_range=8.0, price=300, level=5)

item("kite_shield", "Kite Shield", "offhand", "shield", layer="shield_kite", armor=8, durability=45, req_str=15, price=90, bonuses={"block": 18})

item("linen_robe", "Linen Vestment", "body", "robe", layer="body_robe_white", armor=3, durability=30, price=40)
item("seer_robe", "Seer's Mantle", "body", "robe", layer="body_robe_dark", armor=4, durability=30, price=70, bonuses={"max_spirit": 10})
item("leather", "Ranger's Leathers", "body", "leather", layer="body_leather", armor=7, durability=40, price=80)
item("chain", "Chain Hauberk", "body", "chain", layer="body_chain", armor=14, durability=55, req_str=18, price=220, level=3)
item("plate", "Gothic Plate", "body", "plate", layer="body_plate", armor=24, durability=70, req_str=26, price=520, level=6)

item("hood", "Pilgrim's Hood", "head", "hood", layer="head_hood_green", armor=2, durability=25, price=25)
item("iron_helm", "Iron Helm", "head", "helm", layer="head_helm", armor=5, durability=40, req_str=14, price=75)
item("great_helm", "Great Helm", "head", "helm", layer="head_greathelm", armor=10, durability=55, req_str=22, price=210, level=4)

item("amulet", "Amulet", "amulet", "amulet", price=100)
item("ring", "Ring", "ring", "ring", price=90)

item("potion_health", "Vial of Renewal", "potion", "potion_health", price=30, desc="Restores health.")
item("potion_spirit", "Vial of Emerald Spirit", "potion", "potion_spirit", price=30, desc="Restores spiritual energy.")
item("potion_purify", "Purifying Natron", "potion", "potion_purify", price=80, desc="Washes away corruption.")
item("scroll_identify", "Scroll of Discernment", "scroll", "scroll", price=40, desc="Reveals the nature of an unidentified object.")
item("emerald_shard", "Emerald Shard", "material", "relic", price=60, desc="Used by the chandler to enhance equipment.")
item("iron_key", "Crypt Key", "key", "key", price=0, desc="Opens one locked vault door.")

item("sun_khopesh", "Sunforged Khopesh", W, "khopesh", layer="weapon_khopesh", dmg_min=14, dmg_max=26, durability=70, req_str=26, price=700, level=10)
item("rime_axe", "Hyperborean War Axe", W, "axe", layer="weapon_axe", dmg_min=13, dmg_max=33, durability=70, req_str=30, attack_time=0.76, price=760, level=11)
item("crystal_staff", "Agarthan Staff", W, "staff", layer="weapon_staff", style="staff", dmg_min=12, dmg_max=22, durability=65, req_int=30, attack_time=0.64, attack_range=1.6, price=720, level=10, bonuses={"spell_power": 45})
item("star_bow", "Star-strung Bow", W, "bow", layer="weapon_bow", style="bow", dmg_min=15, dmg_max=26, durability=75, req_dex=32, attack_time=0.66, attack_range=8.5, price=740, level=10)
item("sentinel_plate", "Sentinel Plate", "body", "plate", layer="body_plate", armor=38, durability=95, req_str=30, price=1000, level=11)
item("fur_coat", "Rimehide Coat", "body", "leather", layer="body_leather", armor=22, durability=75, price=620, level=10, bonuses={"resist_frost": 25})
item("star_vestment", "Vestment of the Watch", "body", "robe", layer="body_robe_dark", armor=16, durability=60, price=640, level=10, bonuses={"spell_power": 35, "max_spirit": 30})

item("martian_blade", "Martian War Blade", W, "sword", layer="weapon_sword", dmg_min=24, dmg_max=40, durability=90, req_str=42, price=1600, level=18)
item("void_bow", "Voidwood Bow", W, "bow", layer="weapon_bow", style="bow", dmg_min=26, dmg_max=42, durability=90, req_dex=48, attack_time=0.64, attack_range=8.5, price=1650, level=18)
item("aeon_staff", "Staff of the Aeon", W, "staff", layer="weapon_staff", style="staff", dmg_min=20, dmg_max=34, durability=85, req_int=44, attack_time=0.62, attack_range=1.6, price=1600, level=18, bonuses={"spell_power": 80})
item("machine_plate", "Saturnine Plate", "body", "plate", layer="body_plate", armor=62, durability=120, req_str=46, price=2000, level=19)
item("watcher_coat", "Coat of the Long Watch", "body", "leather", layer="body_leather", armor=40, durability=100, price=1400, level=18, bonuses={"crit": 6, "move_speed": 8})
item("choir_robe", "Robe of the Seventh Choir", "body", "robe", layer="body_robe_white", armor=30, durability=80, price=1450, level=18, bonuses={"spell_power": 60, "max_spirit": 50})
item("war_helm", "Brood Captain's Helm", "head", "helm", layer="head_greathelm", armor=22, durability=90, req_str=36, price=900, level=17)

item("pilgrim_badge", "Scallop of the Seven Shrines", "amulet", "amulet", unique_rarity=4, level=99, price=900, bonuses={"max_hp": 40, "max_spirit": 40, "corruption_resist": 15})
item("pilgrim_ring", "Ring of the Long Road", "ring", "ring", unique_rarity=6, level=99, price=2000, bonuses={"vitality": 8, "willpower": 8, "discernment": 8, "move_speed": 8})

item("resonance_blade", "Resonance Blade", "weapon", "sword", layer="weapon_sword", unique_rarity=6, level=99, dmg_min=34, dmg_max=56,
     durability=160, attack_time=0.56, price=4000, bonuses={"discernment": 15, "corruption_resist": 25, "crit": 8},
     desc="Its possession does not make its bearer wise.")

# Named items and sets
def named(id, name, base_slot, icon, rarity, set_id="", **kw):
    item(id, name, base_slot, icon, unique_rarity=rarity, set_id=set_id, **kw)


named("sevenfold_crown", "Crown of the Sevenfold Goddess", "head", "hood", 4, "sevenfold", layer="head_hood_green", armor=6, durability=50, price=600, bonuses={"willpower": 5, "corruption_resist": 15})
named("sevenfold_collar", "Wesekh of the Sevenfold Goddess", "amulet", "amulet", 4, "sevenfold", price=700, bonuses={"max_hp": 20, "max_spirit": 20})
named("emerald_plate", "Cuirass of the Emerald Paladin", "body", "plate", 5, "emerald", layer="body_plate", armor=30, durability=90, req_str=24, price=900, level=4, bonuses={"vitality": 6, "resist_shadow": 20})
named("emerald_helm", "Helm of the Emerald Paladin", "head", "helm", 5, "emerald", layer="head_greathelm", armor=12, durability=70, req_str=20, price=600, level=3, bonuses={"strength": 4})
named("osirian_vestment", "Vestments of the Osirian Hierophant", "body", "robe", 4, "osirian", layer="body_robe_white", armor=9, durability=45, price=650, bonuses={"spell_power": 30, "max_spirit": 30})
named("hyperborean_coat", "Hyperborean Guardian's Coat", "body", "leather", 4, "hyperborean", layer="body_leather", armor=16, durability=60, price=600, bonuses={"dexterity": 6, "move_speed": 8})
named("pleiadian_prism", "Prism of the Pleiadian Commonwealth", "ring", "ring", 6, "pleiadian", price=1500, bonuses={"discernment": 10, "spell_power": 20, "crit": 6})
named("black_iron_blade", "Saturnian Black Iron Blade", "weapon", "sword", 5, "black_iron", layer="weapon_sword", dmg_min=14, dmg_max=26, durability=80, req_str=20, price=1100, level=4, bonuses={"crit": 8, "corruption_resist": -25}, desc="It is eager. That is the trouble with it.")


named("serpent_scale", "Scale of the Emerald Serpent", "amulet", "amulet", 5, price=1400, bonuses={"resist_frost": 35, "max_hp": 45})
named("sun_mantle", "Mantle of the Emerald Sun", "body", "robe", 6, layer="body_robe_white", armor=34, durability=90, price=1800, level=10, bonuses={"spell_power": 30, "max_hp": 50, "corruption_resist": 25})


named("cradle_ring", "Ring from the Seventh Cradle", "ring", "ring", 5, price=2200, level=16, bonuses={"max_hp": 70, "resist_poison": 30, "vitality": 8})
named("khar_glaive", "Seth-Khar's Glaive", "weapon", "axe", 5, layer="weapon_axe", dmg_min=28, dmg_max=58, durability=110, req_str=40, attack_time=0.72, price=2600, level=16, bonuses={"damage_pct": 12})
named("ares_seal", "Seal of the Martian Hierophant", "amulet", "amulet", 5, price=2400, level=16, bonuses={"spell_power": 45, "resist_fire": 35, "max_spirit": 40})
named("plan_lens", "The Architect's Own Lens", "head", "hood", 6, layer="head_hood_green", armor=20, durability=100, price=3200, level=16, bonuses={"discernment": 20, "crit": 8, "spell_power": 30, "max_hp": 40})


def skill(id, name, class_id, kind, desc, **kw):
    tres("skills", "skill_def", "SkillDef", dict(id=id, name=name, class_id=class_id, kind=kind, desc=desc, **kw))


GOLD, EMERALD, VIOLET, ICE, BONE, AMBER = (1.0, 0.82, 0.4), (0.35, 1.0, 0.65), (0.72, 0.45, 1.0), (0.6, 0.85, 1.0), (0.85, 0.95, 0.75), (1.0, 0.55, 0.25)
CLASSES = {
    "knight": ("Knight of Min-Hapi", "Heavy armour, sword and shield. Holds the line with sacred melee arts.",
               dict(strength=26, dexterity=18, vitality=26, intellect=10, willpower=14, discernment=10), dict(strength=2, vitality=2, dexterity=1),
               ["short_sword", "kite_shield", "chain", "iron_helm"], "chain", "bare", [
                   ("sacred_strike", "Sacred Strike", "strike", "A consecrated blow that staggers.", dict(cost=8, cooldown=1.2, power=1.9, color=GOLD)),
                   ("sweeping_arms", "Sweeping Arms", "arc", "Strike every foe before you.", dict(cost=14, cooldown=2.5, power=1.25, radius=2.0, color=GOLD, required_level=3)),
                   ("aegis", "Aegis of Equanimity", "ward", "A barrier that absorbs harm.", dict(cost=18, cooldown=12, power=30, scaling="willpower", color=EMERALD, required_level=6)),
                   ("iron_faith", "Iron Faith", "passive", "+12% armour and +8 health per rank.", dict(passive={"armor_pct": 12, "max_hp": 8})),
                   ("sword_discipline", "Sword Discipline", "passive", "+10% weapon damage per rank.", dict(passive={"damage_pct": 10}, requires="sacred_strike", required_level=4))]),
    "hierophant": ("Hierophant", "Healer and purifier who wields emerald divine light.",
                   dict(strength=14, dexterity=14, vitality=20, intellect=22, willpower=26, discernment=14), dict(willpower=2, intellect=2, vitality=1),
                   ["staff", "linen_robe"], "robe_white", "bare", [
                       ("emerald_bolt", "Emerald Lance", "bolt", "A lance of sacred light.", dict(cost=7, cooldown=0.55, power=14, scaling="intellect", color=EMERALD)),
                       ("renewal", "Hand of Renewal", "heal", "Restore your body.", dict(cost=16, cooldown=4, power=28, scaling="willpower", color=EMERALD)),
                       ("purification", "Purifying Ring", "nova", "Sacred fire of light around you.", dict(cost=22, cooldown=5, power=22, radius=3.2, scaling="willpower", color=GOLD, required_level=4)),
                       ("sacred_barrier", "Sacred Barrier", "ward", "A barrier that absorbs harm.", dict(cost=20, cooldown=12, power=34, scaling="willpower", color=ICE, required_level=7)),
                       ("litany", "Litany of Calm", "passive", "+12% spell power and +10 spirit per rank.", dict(passive={"spell_power": 12, "max_spirit": 10}))]),
    "seer": ("Gnostic Seer", "Scholar of the hidden. Unmasks illusion and bends distance.",
             dict(strength=12, dexterity=18, vitality=18, intellect=28, willpower=18, discernment=24), dict(intellect=2, discernment=2, willpower=1),
             ["staff", "seer_robe"], "robe_dark", "hood_dark", [
                 ("mind_spike", "Mind Spike", "bolt", "A needle of pure intent.", dict(cost=6, cooldown=0.45, power=12, scaling="intellect", color=VIOLET)),
                 ("unveil", "Unveiling", "reveal", "Expose illusions and hidden doors; enemies nearby grow frail.", dict(cost=14, cooldown=6, power=8, radius=6.0, scaling="discernment", color=ICE)),
                 ("fold", "Folded Step", "dash", "Cross space in an instant, wounding what you pass.", dict(cost=14, cooldown=3, power=14, radius=4.5, scaling="intellect", color=VIOLET, required_level=4)),
                 ("collapse", "Collapse of Seeming", "nova", "Unmake false forms around you.", dict(cost=30, cooldown=8, power=36, radius=3.6, scaling="intellect", color=VIOLET, required_level=8)),
                 ("lucidity", "Lucidity", "passive", "+10 corruption resistance and +3% critical per rank.", dict(passive={"corruption_resist": 10, "crit": 3}))]),
    "ranger": ("Hyperborean Ranger", "Swift wilderness warrior of bow and snare.",
               dict(strength=18, dexterity=28, vitality=20, intellect=12, willpower=14, discernment=18), dict(dexterity=3, vitality=1, discernment=1),
               ["hunting_bow", "leather", "hood"], "leather", "bare", [
                   ("split_shot", "Sevenfold Volley", "volley", "Loose a fan of arrows.", dict(cost=10, cooldown=1.6, power=0.85, scaling="dexterity", color=ICE)),
                   ("snare", "Iron Snare", "trap", "A trap that bursts when trodden.", dict(cost=12, cooldown=3, power=24, radius=1.8, scaling="dexterity", color=AMBER, required_level=3)),
                   ("roll", "Vaulting Leap", "dash", "Leap clear, cutting as you go.", dict(cost=10, cooldown=2.5, power=8, radius=4.0, scaling="dexterity", color=ICE, required_level=5)),
                   ("keen_eye", "Keen Eye", "passive", "+4% critical and +2 discernment per rank.", dict(passive={"crit": 4, "discernment": 2})),
                   ("fleet", "Northern Stride", "passive", "+5% movement and attack speed per rank.", dict(passive={"move_speed": 5, "attack_speed": 5}, required_level=4))]),
    "necromancer": ("Osirian Necromancer", "Studies death and regeneration to free corrupted spirits.",
                    dict(strength=14, dexterity=16, vitality=20, intellect=24, willpower=24, discernment=16), dict(intellect=2, willpower=2, vitality=1),
                    ["dagger", "seer_robe", "hood"], "robe_dark", "bare", [
                        ("bone_dart", "Spirit Dart", "bolt", "A shard of released memory.", dict(cost=6, cooldown=0.5, power=13, scaling="intellect", color=BONE)),
                        ("call_ba", "Call the Ba", "summon", "A liberated spirit fights beside you.", dict(cost=25, cooldown=8, power=8, scaling="willpower", color=BONE)),
                        ("reaping", "Osirian Tide", "nova", "Death and return wash outward, healing you.", dict(cost=24, cooldown=6, power=18, radius=3.0, scaling="willpower", color=EMERALD, required_level=5)),
                        ("green_return", "Green Return", "passive", "Regenerate 0.8 health per second per rank.", dict(passive={"hp_regen": 0.8})),
                        ("deep_well", "Well of Duat", "passive", "+14 spirit and +0.6 spirit regeneration per rank.", dict(passive={"max_spirit": 14, "spirit_regen": 0.6}, required_level=4))]),
    "ascetic": ("Ascetic of the Logos", "Disciplined fighter of staff and stillness.",
                dict(strength=22, dexterity=24, vitality=24, intellect=12, willpower=22, discernment=16), dict(dexterity=2, willpower=2, strength=1),
                ["staff"], "ascetic", "shaved", [
                    ("palm", "Open Palm", "strike", "A stunning strike.", dict(cost=6, cooldown=0.9, power=1.6, scaling="dexterity", color=AMBER)),
                    ("meditate", "Stillness", "meditate", "Recover spirit and shed corruption.", dict(cost=0, cooldown=14, power=30, scaling="willpower", color=EMERALD)),
                    ("whirl", "Turning Wheel", "arc", "Spin and strike all around.", dict(cost=12, cooldown=2.2, power=1.15, radius=1.9, color=AMBER, required_level=3)),
                    ("unshaken", "Unshaken Mind", "passive", "+12 corruption resistance and +6 health per rank.", dict(passive={"corruption_resist": 12, "max_hp": 6})),
                    ("flowing", "Flowing Form", "passive", "+7% attack speed and +2% block per rank.", dict(passive={"attack_speed": 7, "block": 2}, required_level=4))]),
}
# Branch passives: each grows from an art already learned.
BRANCHES = {
    "knight": [("bulwark", "Bulwark", "aegis", 10, {"block": 3, "armor_pct": 4}, "+3% block, +4% armour per rank."),
               ("consecrated_arm", "Consecrated Arm", "sweeping_arms", 8, {"damage_pct": 5, "crit": 2}, "+5% damage, +2% critical per rank."),
               ("steadfast", "Steadfast Vigil", "iron_faith", 12, {"hp_regen": 0.5, "resist_shadow": 4}, "Heal 0.5 a second, +4 shadow resistance per rank.")],
    "hierophant": [("radiance", "Radiance", "purification", 10, {"spell_power": 8}, "+8% spell power per rank."),
                   ("mercy_well", "Wellspring of Mercy", "renewal", 8, {"hp_regen": 0.5, "max_hp": 8}, "Heal 0.5 a second, +8 health per rank."),
                   ("emerald_focus", "Emerald Focus", "emerald_bolt", 6, {"spirit_regen": 0.4, "crit": 2}, "+0.4 spirit a second, +2% critical per rank.")],
    "seer": [("third_eye", "Third Eye", "unveil", 8, {"discernment": 4, "crit": 2}, "+4 discernment, +2% critical per rank."),
             ("deep_mind", "Depth of Mind", "mind_spike", 6, {"spell_power": 8}, "+8% spell power per rank."),
             ("phase_walk", "Phase Walker", "fold", 10, {"move_speed": 3, "max_spirit": 10}, "+3% movement, +10 spirit per rank.")],
    "ranger": [("marksman", "Marksman", "split_shot", 8, {"damage_pct": 6}, "+6% weapon damage per rank."),
               ("trapcraft", "Trapcraft", "snare", 10, {"crit": 3, "spirit_regen": 0.3}, "+3% critical, +0.3 spirit a second per rank."),
               ("windborne", "Windborne", "roll", 12, {"move_speed": 3, "block": 2}, "+3% movement, +2% block per rank.")],
    "necromancer": [("bone_lore", "Lore of Bones", "bone_dart", 6, {"spell_power": 8}, "+8% spell power per rank."),
                    ("ancestor_bond", "Bond of Ancestors", "call_ba", 10, {"max_spirit": 12, "hp_regen": 0.3}, "+12 spirit, heal 0.3 a second per rank."),
                    ("tide_lord", "Keeper of the Tide", "reaping", 12, {"max_hp": 12, "resist_poison": 6}, "+12 health, +6 poison resistance per rank.")],
    "ascetic": [("iron_palm", "Iron Palm", "palm", 6, {"damage_pct": 6}, "+6% damage per rank."),
                ("still_water", "Still Water", "meditate", 10, {"spirit_regen": 0.5, "corruption_resist": 6}, "+0.5 spirit a second, +6 corruption resistance per rank."),
                ("wheel_master", "Master of the Wheel", "whirl", 10, {"attack_speed": 4, "crit": 2}, "+4% attack speed, +2% critical per rank.")],
}
for cid, rows in BRANCHES.items():
    for sid, sname, req, lvl, bonus, sdesc in rows:
        CLASSES[cid][7].append((sid, sname, "passive", sdesc, dict(passive=bonus, requires=req, required_level=lvl)))

for cid, (name, desc, attrs, growth, items, body, head, skills) in CLASSES.items():
    tres("classes", "class_def", "ClassDef", dict(id=cid, name=name, desc=desc, attributes=attrs, growth=growth,
         start_items=items, skills=[s[0] for s in skills], body_layer=body, head_layer=head))
    for sid, sname, kind, sdesc, kw in skills:
        skill(sid, sname, cid, kind, sdesc, **kw)


def enemy(id, name, sheet, desc, **kw):
    tres("enemies", "enemy_def", "EnemyDef", dict(id=id, name=name, sheet=sheet, desc=desc, **kw))


enemy("skeleton", "Risen Legionary", "skeleton", "A soldier who was not permitted to finish dying. Brittle before maces and sacred light.",
      hp=28, dmg_min=3, dmg_max=7, armor=2, speed=2.3, xp=18, resist={"poison": 1.0, "shadow": 0.5, "sacred": -0.5})
enemy("monk", "Ashen Monk", "monk", "He still recites the hours. The words now burn.", hp=22, dmg_min=4, dmg_max=8, speed=1.8,
      attack_range=6.0, attack_time=1.5, aggro=8.0, xp=24, behavior="ranged", damage_type="fire", resist={"fire": 0.6, "sacred": -0.25})
enemy("ghoul", "Plague Wretch", "ghoul", "Slow, swollen and poisonous. Fire is a mercy.", hp=48, dmg_min=4, dmg_max=9, speed=1.6,
      attack_time=1.2, xp=28, damage_type="poison", resist={"poison": 1.0, "fire": -0.5})
enemy("gargoyle", "Cathedral Gargoyle", "gargoyle", "Stone until approached. Blades skate from it.", hp=60, dmg_min=6, dmg_max=12, armor=14,
      speed=2.0, attack_time=1.25, aggro=3.5, xp=42, behavior="ambush", resist={"physical": 0.3, "poison": 1.0})
enemy("shade", "Archonic Shade", "shade", "A shape the enclosure projects. Its touch corrupts; discernment thins it.", hp=30, dmg_min=4, dmg_max=9,
      speed=2.6, attack_time=1.1, xp=34, behavior="phase", damage_type="shadow", resist={"physical": 0.4, "shadow": 1.0, "sacred": -0.75})
enemy("amphibinoid", "Amphibinoid Sentinel", "amphibinoid", "A soldier of the Martian occupation beneath the realm. No demon: a jailer.",
      hp=70, dmg_min=8, dmg_max=14, armor=8, speed=2.4, attack_time=1.05, xp=55, resist={"poison": 0.5, "fire": -0.25})
enemy("abbot", "The Abbot of Ashes", "abbot", "He burned the library to keep the monolith a secret. The fire has not let him go.",
      frame=128, hp=500, dmg_min=7, dmg_max=13, armor=8, speed=1.7, attack_range=2.0, attack_time=1.5, aggro=9.0, xp=600,
      behavior="boss", damage_type="fire", resist={"fire": 0.75, "poison": 1.0, "sacred": -0.25})
enemy("wolf", "Mourning Wolf", "wolf", "The forest's grief given legs. Fast, and never alone.", hp=30, dmg_min=4, dmg_max=8,
      speed=3.3, attack_time=0.85, aggro=8.0, xp=30, resist={"fire": -0.5})
enemy("black_knight", "Hollow Knight", "black_knight", "He swore to a king, and kept swearing after the king was gone. Lightning-slow, very hard.",
      hp=72, dmg_min=8, dmg_max=15, armor=18, speed=2.0, attack_time=1.25, xp=52, resist={"poison": 0.5, "sacred": -0.25})
enemy("zealot", "Crimson Penitent", "zealot", "Certain of your guilt. Certainty makes him quick.", hp=40, dmg_min=6, dmg_max=11,
      speed=3.0, attack_time=0.8, xp=36, resist={"fire": 0.5, "shadow": -0.25})
enemy("plague_friar", "Plague Physician", "plague_friar", "He treated the sick with what the black stone taught him.", hp=36, dmg_min=5,
      dmg_max=9, speed=1.9, attack_range=6.0, attack_time=1.6, aggro=8.0, xp=38, behavior="ranged", damage_type="poison",
      resist={"poison": 1.0, "fire": -0.5})
enemy("paladin", "The Headless Paladin", "paladin", "Sir Aldren kept his oath past the loss of his head. Nobody released him from it.",
      frame=128, hp=440, dmg_min=8, dmg_max=14, armor=14, speed=2.1, attack_range=2.0, attack_time=1.35, aggro=9.0, xp=1400,
      behavior="boss", resist={"poison": 1.0, "physical": 0.15, "sacred": -0.25})
enemy("inquisitor", "The Crimson Inquisitor", "inquisitor", "She blindfolded herself so that no face could move her.",
      frame=128, hp=440, dmg_min=7, dmg_max=12, armor=8, speed=1.9, attack_range=6.5, attack_time=1.7, aggro=10.0, xp=2000,
      behavior="boss", damage_type="fire", resist={"fire": 0.75, "shadow": 0.5, "sacred": -0.25})
enemy("rime_wolf", "Rime Wolf", "rime_wolf", "It hunts by the warmth of your breath.", hp=52, dmg_min=9, dmg_max=14,
      speed=3.4, attack_time=0.8, aggro=8.5, xp=48, damage_type="frost", resist={"frost": 1.0, "fire": -0.5})
enemy("frost_revenant", "Frost Revenant", "frost_revenant", "A garrison that froze at its posts and was not told it might leave.",
      hp=80, dmg_min=11, dmg_max=18, armor=10, speed=2.1, attack_time=1.1, xp=56, damage_type="frost", resist={"frost": 1.0, "poison": 1.0, "fire": -0.5, "sacred": -0.25})
enemy("sentinel", "Pleiadian Sentinel", "sentinel", "A guardian of the Commonwealth, still obeying a charter nobody remembers.",
      hp=105, dmg_min=13, dmg_max=21, armor=24, speed=2.0, attack_time=1.2, aggro=4.0, xp=72, behavior="ambush", resist={"poison": 1.0, "shadow": 0.5, "frost": 0.5})
enemy("mantid", "Mantid Artificer", "mantid", "One of the builders. It defends the work, not the reason for it.", hp=72, dmg_min=11, dmg_max=19,
      armor=8, speed=3.1, attack_time=0.9, aggro=8.0, xp=66, resist={"poison": 0.5, "frost": -0.25})
enemy("parasite", "Dimensional Parasite", "parasite", "It crosses between worlds looking for minds that are sure of themselves.",
      hp=40, dmg_min=8, dmg_max=13, speed=3.3, attack_time=0.75, xp=40, damage_type="poison", resist={"poison": 1.0, "fire": -0.5})
enemy("cube_guard", "Black Cube Guardian", "cube_guard", "A splinter of the Saturnian lock, set to keep itself.", hp=96, dmg_min=13,
      dmg_max=20, armor=16, speed=1.8, attack_range=6.0, attack_time=1.8, aggro=8.0, xp=80, behavior="ranged", damage_type="shadow",
      resist={"shadow": 1.0, "poison": 1.0, "sacred": -0.5})
enemy("serpent", "The Serpent of the Frozen Temple", "serpent", "Once the temple's guardian. A shard of black stone is lodged behind its crest.",
      frame=128, hp=600, dmg_min=9, dmg_max=15, armor=10, speed=2.0, attack_range=2.4, attack_time=1.3, aggro=10.0, xp=3200,
      behavior="boss", damage_type="frost", resist={"frost": 1.0, "poison": 0.5, "fire": -0.25})
enemy("malachar", "Archon Malachar", "malachar", "High priest of the Black Cube. He has not doubted anything in a very long time.",
      frame=128, hp=850, dmg_min=10, dmg_max=17, armor=8, speed=2.0, attack_range=6.5, attack_time=1.6, aggro=10.0, xp=4200,
      behavior="boss", damage_type="shadow", resist={"shadow": 1.0, "poison": 1.0, "sacred": -0.25})
enemy("hatchling", "Vault Hatchling", "hatchling", "Newly decanted, and already given orders.", hp=62, dmg_min=11, dmg_max=17,
      speed=3.5, attack_time=0.75, aggro=8.5, xp=90, resist={"poison": 0.5, "frost": -0.5})
enemy("brood_guard", "Brood Guard", "brood_guard", "Bred to stand in a doorway and not move from it.", hp=170, dmg_min=18, dmg_max=28,
      armor=30, speed=1.9, attack_time=1.3, xp=170, resist={"poison": 0.5, "frost": -0.25})
enemy("martian_priest", "Priest of the Red World", "martian_priest", "He brought the cube's rite from a planet it had already finished with.",
      hp=130, dmg_min=21, dmg_max=32, speed=2.0, attack_range=6.0, attack_time=1.6, aggro=8.5, xp=150, behavior="ranged", damage_type="fire",
      resist={"fire": 0.75, "frost": -0.25})
enemy("automaton", "Choir Automaton", "automaton", "It sings one note: the sound of a thing that cannot be otherwise.", hp=120, dmg_min=15,
      dmg_max=24, armor=26, speed=2.4, attack_time=1.0, xp=140, resist={"poison": 1.0, "shadow": 0.5, "frost": 0.25, "sacred": -0.25})
enemy("gear_drone", "Gear Wheel", "gear_drone", "A small part of a large certainty.", hp=64, dmg_min=12, dmg_max=18, armor=14,
      speed=3.4, attack_time=0.8, aggro=8.5, xp=95, resist={"poison": 1.0, "sacred": -0.25})


def boss(id, name, desc, **kw):
    enemy(id, name, id, desc, frame=128, behavior="boss", aggro=10.0, **kw)


boss("abomination", "The Sevenfold Abomination", "The vat-priests tried to grow a goddess they could own. It did not ask to be made.",
     hp=700, dmg_min=13, dmg_max=21, armor=10, speed=1.9, attack_range=2.2, attack_time=1.3, xp=6000, resist={"poison": 1.0, "fire": -0.25})
boss("sethkhar", "Commander Seth-Khar", "Commander of the occupation. He has held a post for an empire that stopped writing to him.",
     hp=800, dmg_min=14, dmg_max=23, armor=22, speed=2.3, attack_range=2.6, attack_time=1.25, xp=7500, resist={"poison": 0.5, "frost": -0.25})
boss("hierophant", "The Martian Hierophant", "Keeper of the relics of a dead world, certain it died correctly.",
     hp=720, dmg_min=13, dmg_max=21, armor=14, speed=1.8, attack_range=6.5, attack_time=1.6, xp=9000, damage_type="fire",
     resist={"fire": 0.75, "shadow": 0.5, "sacred": -0.25})
boss("machine_god", "The Saturnian Machine God", "Not a god. The part of the enclosure that believes it is one.",
     hp=1100, dmg_min=14, dmg_max=23, armor=26, speed=0.9, attack_range=7.0, attack_time=1.5, xp=12000, damage_type="shadow",
     resist={"poison": 1.0, "shadow": 0.75, "sacred": -0.25})
boss("guardian", "The Architect's Guardian", "Built to keep anyone from the plans, its maker included.",
     hp=950, dmg_min=14, dmg_max=22, armor=20, speed=2.6, attack_range=2.4, attack_time=1.1, xp=15000, damage_type="sacred",
     resist={"poison": 0.5, "frost": 0.5})
enemy("hollow", "Hollow Pilgrim", "hollow", "Someone who came this far and accepted the offer.", hp=170, dmg_min=24, dmg_max=36,
      armor=16, speed=3.1, attack_time=0.9, aggro=8.5, xp=220, resist={"shadow": 0.5, "sacred": -0.25})
enemy("archon", "Archonic Apparition", "archon", "A minister of the idea that someone must rule.", hp=180, dmg_min=25, dmg_max=38,
      speed=2.3, attack_range=6.5, attack_time=1.5, aggro=8.5, xp=250, behavior="ranged", damage_type="shadow",
      resist={"shadow": 1.0, "poison": 1.0, "sacred": -0.5})
enemy("watcher", "Watcher", "watcher", "It only looks. Looking is how the prison is kept.", hp=100, dmg_min=15, dmg_max=23,
      speed=2.8, attack_range=6.0, attack_time=1.3, aggro=9.0, xp=200, behavior="ranged", damage_type="sacred",
      resist={"poison": 1.0, "frost": -0.25})
boss("regent", "The Regent of the Black Cube", "Whoever sits long enough in the seat that must not be questioned.",
     hp=2400, dmg_min=25, dmg_max=40, armor=20, speed=1.8, attack_range=7.0, attack_time=1.4, xp=25000, damage_type="shadow",
     resist={"poison": 1.0, "shadow": 0.75, "sacred": -0.25})
print("data written")
