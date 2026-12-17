import Foundation

struct WaveSpawnEntry: Sendable {
    let archetypeId: EnemyArchetypeId
    let spawnCoord: GridCoord
}

struct WaveDefinition: Sendable {
    let waveNumber: Int
    let baseCoins: Int
    let intactGateBonus: Int
    let tacticalBonus: Int
    let tacticalBonusRequiresElite: Bool
    let spawns: [WaveSpawnEntry]
}

enum WaveCatalog {
    static let fortressWaves: [Int: WaveDefinition] = [
        1: WaveDefinition(
            waveNumber: 1,
            baseCoins: 50, intactGateBonus: 5, tacticalBonus: 5,
            tacticalBonusRequiresElite: false,
            spawns: [
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 8, y: 1)),
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 8, y: 4)),
                WaveSpawnEntry(archetypeId: .darkArcher, spawnCoord: GridCoord(x: 9, y: 2))
            ]
        ),
        2: WaveDefinition(
            waveNumber: 2,
            baseCoins: 50, intactGateBonus: 5, tacticalBonus: 5,
            tacticalBonusRequiresElite: false,
            spawns: [
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 8, y: 0)),
                WaveSpawnEntry(archetypeId: .woodenRammer, spawnCoord: GridCoord(x: 8, y: 2)),
                WaveSpawnEntry(archetypeId: .darkArcher, spawnCoord: GridCoord(x: 9, y: 3)),
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 9, y: 5))
            ]
        ),
        3: WaveDefinition(
            waveNumber: 3,
            baseCoins: 55, intactGateBonus: 5, tacticalBonus: 10,
            tacticalBonusRequiresElite: true,
            spawns: [
                WaveSpawnEntry(archetypeId: .ironKnight, spawnCoord: GridCoord(x: 8, y: 2)),
                WaveSpawnEntry(archetypeId: .emberBearer, spawnCoord: GridCoord(x: 9, y: 1)),
                WaveSpawnEntry(archetypeId: .swiftRaider, spawnCoord: GridCoord(x: 9, y: 4)),
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 8, y: 5))
            ]
        ),
        4: WaveDefinition(
            waveNumber: 4,
            baseCoins: 55, intactGateBonus: 5, tacticalBonus: 10,
            tacticalBonusRequiresElite: true,
            spawns: [
                WaveSpawnEntry(archetypeId: .ironKnight, spawnCoord: GridCoord(x: 8, y: 3)),
                WaveSpawnEntry(archetypeId: .rubbleSapper, spawnCoord: GridCoord(x: 8, y: 1)),
                WaveSpawnEntry(archetypeId: .emberBearer, spawnCoord: GridCoord(x: 9, y: 2)),
                WaveSpawnEntry(archetypeId: .swiftRaider, spawnCoord: GridCoord(x: 9, y: 0)),
                WaveSpawnEntry(archetypeId: .darkArcher, spawnCoord: GridCoord(x: 9, y: 5))
            ]
        ),
        5: WaveDefinition(
            waveNumber: 5,
            baseCoins: 65, intactGateBonus: 5, tacticalBonus: 10,
            tacticalBonusRequiresElite: true,
            spawns: [
                WaveSpawnEntry(archetypeId: .stoneCatapult, spawnCoord: GridCoord(x: 9, y: 2)),
                WaveSpawnEntry(archetypeId: .woodenRammer, spawnCoord: GridCoord(x: 8, y: 1)),
                WaveSpawnEntry(archetypeId: .swiftRaider, spawnCoord: GridCoord(x: 8, y: 4)),
                WaveSpawnEntry(archetypeId: .emberBearer, spawnCoord: GridCoord(x: 9, y: 4)),
                WaveSpawnEntry(archetypeId: .lineCrawler, spawnCoord: GridCoord(x: 8, y: 3))
            ]
        ),
        6: WaveDefinition(
            waveNumber: 6,
            baseCoins: 65, intactGateBonus: 5, tacticalBonus: 10,
            tacticalBonusRequiresElite: true,
            spawns: [
                WaveSpawnEntry(archetypeId: .batteringGiant, spawnCoord: GridCoord(x: 8, y: 2)),
                WaveSpawnEntry(archetypeId: .chainHunter, spawnCoord: GridCoord(x: 9, y: 1)),
                WaveSpawnEntry(archetypeId: .stoneCatapult, spawnCoord: GridCoord(x: 9, y: 4)),
                WaveSpawnEntry(archetypeId: .woodenRammer, spawnCoord: GridCoord(x: 8, y: 0)),
                WaveSpawnEntry(archetypeId: .rubbleSapper, spawnCoord: GridCoord(x: 8, y: 5)),
                WaveSpawnEntry(archetypeId: .darkArcher, spawnCoord: GridCoord(x: 9, y: 3))
            ]
        )
    ]

    static func wave(_ number: Int) -> WaveDefinition {
        fortressWaves[number] ?? fortressWaves[1]!
    }

    /// Membangun papan grid fleksibel (bawaan 10×6 untuk Pertahanan Benteng).
    static func makeGrid(
        gridId: String = "fortress_gate_01",
        mode: BattleMode = .fortressDefense,
        cols: Int = GameConstants.Grid.fortressCols,
        rows: Int = GameConstants.Grid.fortressRows
    ) -> BattleGrid {
        var tiles: [GridTile] = []
        tiles.reserveCapacity(cols * rows)

        for y in 0..<rows {
            for x in 0..<cols {
                let zone: GridZone
                var terrain: TerrainType = .open

                if mode == .fortressDefense {
                    switch x {
                    case 0:
                        zone = .gateCore
                        terrain = .gate
                    case 1...2:
                        zone = .wallBackline
                        if (x == 1 || x == 2) && (y == 1 || y == 4) {
                            terrain = .wall
                        }
                    case 3...6:
                        zone = .mainCombat
                    default:
                        zone = .enemySpawn
                    }

                    // Fitur taktis bawaan di Zona Tempur Utama (x=3..6)
                    if x == 4 && y == 3 { terrain = .rubble }
                    if x == 5 && y == 1 { terrain = .rubble }
                    if x == 5 && y == 2 { terrain = .trap }
                    if x == 6 && y == 5 { terrain = .pit }
                } else {
                    zone = .arena
                    if x == 0 && y == 0 {
                        terrain = .exit
                    }
                }

                tiles.append(GridTile(x: x, y: y, zone: zone, terrain: terrain))
            }
        }

        return BattleGrid(gridId: gridId, mode: mode, cols: cols, rows: rows, displayRotation: 0, tiles: tiles)
    }

    /// Menghasilkan daftar musuh untuk gelombang tertentu dengan ID unik berurutan.
    static func spawnEnemies(forWave waveNumber: Int) -> [Enemy] {
        let def = wave(waveNumber)
        return def.spawns.enumerated().map { idx, entry in
            let template = EnemyCatalog.template(for: entry.archetypeId)
            let id = String(format: "enemy_w%d_%02d", waveNumber, idx + 1)
            return template.makeEnemy(enemyId: id, position: entry.spawnCoord, facing: .west)
        }
    }
}
