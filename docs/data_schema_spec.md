# INTO A LANDLORD — Data Schema Specification (Web MVP ↔ Godot 4)

> **Mục đích:** Định nghĩa cấu trúc dữ liệu chuẩn hóa dạng **JSON** để dùng trực tiếp trong **Phase 2 (Web App MVP — TypeScript)** và port 1:1 sang **Phase 3 (Godot 4 — Custom `Resource` / JSON Loader)** mà không thay đổi quy tắc gameplay.

---

## 1. Quy ước chung (Conventions)
- **ID:** Dạng `snake_case` duy nhất toàn cục (vd: `miner_bot`, `dozer_mech`, `tax_leech`, `impact_tax`).
- **Tọa độ lưới 8×8:** `x ∈ [0..7]` (trái → phải), `y ∈ [0..7]` (trên → dưới).
- **Hướng (Direction):** `N (0, -1)`, `S (0, 1)`, `W (-1, 0)`, `E (1, 0)`.
- **Vùng lân cận (Adjacency Scope):**
  - `ADJACENT_8`: 8 ô xung quanh (Moore neighborhood — mặc định cho Synergy kinh tế).
  - `ORTHOGONAL_4`: 4 ô trên/dưới/trái/phải (cho Push/Pull & một số hiệu ứng đặc thù như `golden_core`).
  - `RANGE_2`: Bán kính Manhattan `<= 2` (vd: `vulture_drone`, `holo_decoy`).

---

## 2. `SymbolDef` Schema (`symbols.json`)

Định nghĩa một Slot Symbol có thể nằm trong Deck và thả dạng Drop-Pod xuống lưới 8×8.

```json
{
  "symbols": [
    {
      "id": "miner_bot",
      "name": "Miner Bot",
      "rarity": "COMMON",
      "basePayout": 1,
      "hp": 1,
      "tags": ["LIGHT", "TECH"],
      "persistent": false,
      "immovable": false,
      "triggers": [
        {
          "phase": "PAYOUT_CONSUME",
          "scope": "ADJACENT_8",
          "targetFilter": { "entityType": "SYMBOL", "symbolId": "ore_crate" },
          "action": "DESTROY_TARGET_AND_GRANT_CREDITS",
          "value": 8
        },
        {
          "phase": "PAYOUT_BASE",
          "scope": "SELF_TILE",
          "targetFilter": { "terrain": "ORE_VEIN" },
          "action": "ADD_FLAT_CREDITS",
          "value": 4
        }
      ],
      "description": "Đập vỡ mọi Ore Crate đứng kề (+8 Cr/thùng). Đứng trên Ore Vein nhận thêm +4 Cr."
    },
    {
      "id": "proximity_mine",
      "name": "Proximity Mine",
      "rarity": "COMMON",
      "basePayout": 1,
      "hp": 1,
      "tags": ["LIGHT", "HAZARD"],
      "persistent": false,
      "immovable": false,
      "triggers": [
        {
          "phase": "ON_COLLIDE_OR_ENTER",
          "scope": "SELF_TILE",
          "targetFilter": { "entityType": "ENEMY" },
          "action": "EXPLODE_DAMAGE_AND_GRANT_CREDITS",
          "damage": 2,
          "value": 4
        }
      ],
      "description": "Khi Vek bước vào hoặc va vào: phát nổ gây 2 DMG và thưởng +4 Cr. Nếu còn nguyên cuối lượt: +1 Cr."
    },
    {
      "id": "insurance_policy",
      "name": "Insurance Policy",
      "rarity": "UNCOMMON",
      "basePayout": 0,
      "hp": 1,
      "tags": ["LIGHT", "FINANCE"],
      "persistent": false,
      "immovable": false,
      "triggers": [
        {
          "phase": "ON_DESTROYED_OR_DROWNED",
          "scope": "SELF",
          "action": "GRANT_CREDITS_IMMEDIATE",
          "value": 14
        }
      ],
      "description": "Nếu bị Vek phá hủy hoặc rơi xuống Nước/Lửa: đền bù ngay +14 Cr."
    },
    {
      "id": "golden_core",
      "name": "Golden Core",
      "rarity": "RARE",
      "basePayout": 4,
      "hp": 2,
      "tags": ["HEAVY", "FINANCE"],
      "persistent": false,
      "immovable": false,
      "triggers": [
        {
          "phase": "PAYOUT_MULTIPLIER",
          "scope": "ORTHOGONAL_4",
          "targetFilter": { "entityTypes": ["SYMBOL", "APARTMENT"] },
          "action": "MULTIPLY_TARGET_PAYOUT",
          "multiplier": 2
        }
      ],
      "description": "Nhân x2 Payout của 4 ô trực giao (trên/dưới/trái/phải) xung quanh."
    }
  ]
}
```

---

## 3. `MechDef` Schema (`mechs.json`)

Định nghĩa đội hình Mech chiến thuật, vũ khí chính và 2 nhánh nâng cấp Reactor Core (Combat vs Economy).

```json
{
  "mechs": [
    {
      "id": "dozer_mech",
      "name": "Dozer Mech",
      "squadId": "the_evictors",
      "maxHp": 4,
      "moveRange": 3,
      "flying": false,
      "weapon": {
        "id": "hydraulic_ram",
        "name": "Hydraulic Ram",
        "targeting": "MELEE_ORTHOGONAL",
        "minRange": 1,
        "maxRange": 1,
        "damage": 2,
        "damageAllies": false,
        "damageSymbols": false,
        "displacement": {
          "type": "PUSH",
          "distance": 1,
          "affectsHeavy": false
        }
      },
      "upgrades": {
        "combat": {
          "id": "heavy_piston",
          "name": "Heavy Piston",
          "costCores": 1,
          "modifiers": {
            "damageBonus": 1,
            "affectsHeavy": true
          }
        },
        "economy": {
          "id": "bulldozer_bonus",
          "name": "Bulldozer Bonus",
          "costCores": 1,
          "modifiers": {
            "movedSymbolBonusCredits": 3
          }
        }
      }
    },
    {
      "id": "crane_mech",
      "name": "Crane Mech",
      "squadId": "the_evictors",
      "maxHp": 3,
      "moveRange": 4,
      "flying": false,
      "weapon": {
        "id": "mag_grapple",
        "name": "Mag-Grapple",
        "targeting": "LINE_FIRST_TARGET",
        "minRange": 2,
        "maxRange": 5,
        "damage": 0,
        "damageAllies": false,
        "damageSymbols": false,
        "displacement": {
          "type": "PULL_TO_ADJACENT",
          "affectsHeavy": false
        }
      },
      "upgrades": {
        "combat": {
          "id": "shock_winch",
          "name": "Shock Winch",
          "costCores": 1,
          "modifiers": {
            "damageOnEnemyPull": 1
          }
        },
        "economy": {
          "id": "twin_hook",
          "name": "Twin Hook",
          "costCores": 1,
          "modifiers": {
            "allowSwapWithSymbolRange": 4
          }
        }
      }
    },
    {
      "id": "payday_artillery",
      "name": "Payday Artillery",
      "squadId": "the_evictors",
      "maxHp": 2,
      "moveRange": 3,
      "flying": false,
      "weapon": {
        "id": "coin_mortar",
        "name": "Coin-Mortar",
        "targeting": "ARTILLERY_LOB",
        "minRange": 2,
        "maxRange": 6,
        "damage": 1,
        "damageAllies": true,
        "damageSymbols": false,
        "displacement": {
          "type": "PUSH_RADIAL_4",
          "distance": 1,
          "affectsHeavy": false
        }
      },
      "upgrades": {
        "combat": {
          "id": "concussion_shell",
          "name": "Concussion Shell",
          "costCores": 1,
          "modifiers": {
            "damageBonus": 1,
            "damageAllies": false
          }
        },
        "economy": {
          "id": "dividend_splash",
          "name": "Dividend Splash",
          "costCores": 1,
          "modifiers": {
            "pushedSymbolBonusCredits": 2
          }
        }
      }
    }
  ]
}
```

---

## 4. `EnemyDef` Schema (`enemies.json`)

Định nghĩa quái vật Vek và District Boss, bao gồm AI chọn mục tiêu và hiệu ứng đặc thù lên nền kinh tế.

```json
{
  "enemies": [
    {
      "id": "firefly",
      "name": "Firefly",
      "isBoss": false,
      "maxHp": 3,
      "moveRange": 2,
      "flying": false,
      "immovable": false,
      "minDistrict": 1,
      "aiPriority": ["APARTMENT", "MECH", "HIGH_VALUE_SYMBOL"],
      "attack": {
        "pattern": "PROJECTILE_LINE",
        "damage": 1,
        "district3Damage": 2,
        "pushDistance": 0,
        "specialEffect": "NONE"
      }
    },
    {
      "id": "tax_leech",
      "name": "Tax-Leech",
      "isBoss": false,
      "maxHp": 3,
      "moveRange": 3,
      "flying": false,
      "immovable": false,
      "minDistrict": 3,
      "aiPriority": ["HIGH_VALUE_SYMBOL", "APARTMENT", "MECH"],
      "attack": {
        "pattern": "MELEE_SINGLE",
        "damage": 1,
        "pushDistance": 0,
        "specialEffect": "STEAL_RENT_CREDITS",
        "specialValue": 6
      }
    },
    {
      "id": "the_forecloser",
      "name": "The Forecloser",
      "isBoss": true,
      "maxHp": 8,
      "moveRange": 3,
      "flying": false,
      "immovable": true,
      "minDistrict": 5,
      "bountyCredits": 60,
      "aiPriority": ["APARTMENT", "HIGH_VALUE_SYMBOL", "MECH"],
      "attack": {
        "pattern": "CROSS_AROUND_SELF",
        "damage": 2,
        "pushDistance": 1,
        "specialEffect": "HIKE_RENT_IF_UNDAMAGED",
        "specialValue": 15
      }
    }
  ]
}
```

---

## 5. `RelicDef` Schema (`relics.json`)

Định nghĩa các vật phẩm bị động (Landlord Perks) lắng nghe sự kiện từ Simulation Engine.

```json
{
  "relics": [
    {
      "id": "impact_tax",
      "name": "Impact Tax",
      "shopCost": 25,
      "hook": "ON_BUMP_DAMAGE_ENEMY",
      "effect": {
        "action": "GRANT_CREDITS_IMMEDIATE",
        "value": 3
      },
      "description": "Mỗi khi gây Bump Damage lên Vek, nhận ngay +3 Cr."
    },
    {
      "id": "overtime_magnet",
      "name": "Overtime Magnet",
      "shopCost": 25,
      "hook": "PAYOUT_PER_MOVED_SYMBOL",
      "effect": {
        "action": "ADD_FLAT_CREDITS",
        "value": 2
      },
      "description": "Mọi Symbol bị Mech Push/Pull/Swap trong lượt nhận +2 Cr ở Payout."
    },
    {
      "id": "extended_drop_pod",
      "name": "Extended Drop-Pod",
      "shopCost": 35,
      "hook": "PASSIVE_STAT",
      "effect": {
        "stat": "spinCapacity",
        "delta": 2
      },
      "description": "Tăng số lượng Symbol thả xuống bàn cờ mỗi lượt thêm +2."
    }
  ]
}
```

---

## 6. `DistrictDef` Schema (`districts.json`)

Định nghĩa cấu hình 5 District (Rent Quota, số lượt, bản đồ mẫu 8×8, bảng Spawn Vek & Rarity Weight).

```json
{
  "districts": [
    {
      "index": 1,
      "id": "outer_slums",
      "name": "District 1: Outer Slums",
      "turns": 4,
      "rentQuota": 50,
      "initialEnemies": 3,
      "emergePerTurn": 1,
      "bossId": null,
      "enemyPool": ["firefly", "leaper"],
      "rarityWeights": {
        "COMMON": 75,
        "UNCOMMON": 22,
        "RARE": 3
      },
      "mapPresets": [
        {
          "id": "slums_canal_01",
          "apartments": [
            [2, 1], [3, 1],
            [5, 2], [5, 3],
            [1, 5], [2, 5]
          ],
          "water": [[3, 3], [4, 3], [4, 4]],
          "mountains": [[0, 2], [6, 5]],
          "oreVeins": [[1, 3], [6, 1]],
          "solarPads": [[4, 1], [2, 6]]
        }
      ]
    },
    {
      "index": 5,
      "id": "apex_citadel",
      "name": "District 5: Apex Citadel",
      "turns": 5,
      "rentQuota": 450,
      "initialEnemies": 3,
      "emergePerTurn": 2,
      "bossId": "the_forecloser",
      "enemyPool": ["firefly", "beetle", "scarab", "tax_leech", "burrower"],
      "rarityWeights": {
        "COMMON": 35,
        "UNCOMMON": 45,
        "RARE": 20
      },
      "mapPresets": [
        {
          "id": "citadel_core_01",
          "apartments": [
            [2, 1], [5, 1],
            [1, 3], [6, 3],
            [2, 6], [4, 6], [5, 6]
          ],
          "chasm": [[3, 3], [4, 3], [3, 4], [4, 4]],
          "mountains": [[0, 0], [7, 0], [0, 7], [7, 7]],
          "oreVeins": [[2, 3], [5, 4]],
          "solarPads": [[3, 1], [4, 1], [3, 6]]
        }
      ]
    }
  ]
}
```

---

## 7. Simulation Event Protocol (Tách Logic khỏi Presentation)

Cả **Web MVP (TypeScript)** và **Godot 4 (GDScript)** đều chạy Simulation Engine trả về mảng `SimEvent` tuần tự để lớp UI phát animation + âm thanh:

```json
{
  "sampleTurnEvents": [
    { "type": "DROP_POD_LAND", "symbolUid": "sym_04", "symbolId": "miner_bot", "at": [2, 2] },
    { "type": "UNIT_MOVE", "entityUid": "mech_dozer", "path": [[1, 2], [2, 2]] },
    { "type": "ENTITY_PUSHED", "entityUid": "sym_04", "from": [2, 2], "to": [3, 2], "by": "mech_dozer" },
    { "type": "BUMP_COLLISION", "moverUid": "sym_04", "blockerUid": "vek_01", "damageMover": 0, "damageBlocker": 1 },
    { "type": "PAYOUT_SYNERGY_TRIGGER", "sourceUid": "sym_04", "targetUid": "sym_07", "deltaCredits": 8, "label": "Ore Crushed!" },
    { "type": "PAYOUT_TILE_TICK", "entityUid": "apt_01", "at": [2, 1], "credits": 2, "multiplier": 2 },
    { "type": "ENEMY_ATTACK", "enemyUid": "vek_01", "tiles": [[4, 2], [5, 2]], "damage": 1 },
    { "type": "RENT_PROGRESS_UPDATE", "currentRent": 24, "quota": 50 }
  ]
}
```

---

## 8. Ghi chú Port sang Godot 4 (`Resource` Mapping)

Khi chuyển từ Web App MVP sang **Godot 4**, giữ nguyên cấu trúc khóa (key) ở trên để có thể:
1. **Cách nhanh nhất (Zero conversion):** Đọc trực tiếp chính các file `*.json` này qua `FileAccess.get_file_as_string("res://data/symbols.json")` + `JSON.parse_string()` khi game khởi động!
2. **Cách tận dụng Inspector của Godot 4:** Tạo các lớp `class_name SymbolDef extends Resource`, `MechDef extends Resource`, `EnemyDef extends Resource` với các `@export` tương ứng từng field JSON ở trên để designer có thể chỉnh trực tiếp trong Godot Editor và xuất `.tres`.
