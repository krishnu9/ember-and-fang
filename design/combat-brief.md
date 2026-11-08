---
status: reverse-documented
source: scripts/core
date: 2026-11-08
commit: d8fb3a7
---

# Combat & Defense Brief

> **Reverse-documented from implementation** — generated from `scripts/core` at
> commit `d8fb3a7`. Records observed behaviour; intent confirmed by the author on
> 2026-11-08. Where this document and the code disagree, do not assume the
> document is the requirement.

## Observed mechanics

**Player** (`dog.gd`)
- Bite: 0.34s cooldown, 24 reach, 1.15 rad arc, 14% crit for ×2 damage.
- Dash: 3.4s cooldown, 0.16s at 330 px/s, grants i-frames, damages each enemy once.
- Bark: 10.5s cooldown, 60 radius, 0.95s stun, heavy knockback.
- Berry heal: 20 HP, 0.5s cooldown, costs one berry.
- Hurt: 0.6s i-frames, flat armor reduction, min 1 damage.
- KO: 8s down, respawn at the tent with 55% HP and 2.4s invulnerability.

**Enemies** (`enemies.gd`, `enemy.gd`)
- Target priority: dog within 58 (boss 72) → tower within `18 + r` → lane
  waypoint → tent.
- Soft separation keeps the swarm readable; knockback decays exponentially.
- Boss summons two crawlers every 8s; minions spawn with 0.4s grace and 80% HP.

**Towers** (`towers.gd`, `tower_data.gd`)
- Arrow: single target, fast bolts.
- Bramble: periodic area damage and slow; ignores armor.
- Brazier: lobbed projectile, splash damage and lingering burn.
- All towers target the enemy **closest to the tent** within range, not the
  closest to the tower.

## Formulas

```
enemy_hp      = base_hp × 1.16^(night−1)      boss × 1.1^(night−1) extra
enemy_speed   = base_speed × min(1.25, 1 + 0.02×(night−1))
enemy_dmg     = base_dmg × (1 + 0.05×(night−1))
player_max_hp = 95 + 18×armor_level
bite_damage   = (9 + 4×weapon_level) × (2 if crit else 1)
dash_damage   = 17 + 3×weapon_level
bark_damage   = 13 + 3×weapon_level
damage_taken  = max(1, round(amount − 1.6×armor_level))
enemy_hit     = max(1, amount − enemy_armor)  (burn and bramble ignore armor)
tower_damage  = base_dmg × (1 + 0.12×fire_level)
tent_hit      = enemy_dmg × 0.9
```

## Base stats

| Enemy | HP | Speed | Damage | Radius | Armor | Bounty |
|---|---|---|---|---|---|---|
| Crawler | 30 | 25 | 7 | 6 | 0 | 1 |
| Skitterer | 18 | 44 | 5 | 5 | 0 | 1 |
| Carapace | 92 | 16 | 10 | 8 | 3 | 2 |
| The Widow | 460 | 13 | 20 | 12 | 4 | 8 |

## Intent (confirmed)

- Berries are a deliberate resource-vs-survival trade-off.
- A boss every fifth night is intentional, not only a night-5 finale.
- The five-night run is a placeholder; the loop is meant to extend.

## Edge cases handled

- Dash hits each enemy at most once per dash.
- A projectile whose target dies retargets forward and expires.
- Enemy separation prevents stacking on a single tile.
- Player damage is floored at 1, so armor never makes an enemy harmless.

## Follow-up

- Run `@balance-check` on the 1.16× HP curve, +5%/night damage and the 1.25
  speed cap.
- Revisit boss cadence once the campaign extends past night 5.
