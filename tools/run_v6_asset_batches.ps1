$ErrorActionPreference = "Stop"
$env:PYTHONUTF8 = "1"
$ROUTE = "C:\Users\HUNGHS\.codex\skills\generate2dmedia\scripts\route_media.py"
$REF_SYM = "approved_assets\aethel\symbols\sym_blacksmith.png"
$REF_WALL = "approved_assets\aethel\towers\aethel_archer_star1.png"

function Gen-Raw($name, $promptFile, $refFile) {
    $outDir = "forge_runs\$name"
    if (Test-Path "$outDir\generated.png") {
        Write-Host "=== Reusing existing $name ==="
        return "$outDir\generated.png"
    }
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $outDir
    Write-Host "=== Generating $name ==="
    python $ROUTE image --route codex-cli --prompt-file $promptFile --reference $refFile --size 1024x1024 --out-dir $outDir | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Failed generating $name" }
    return "$outDir\generated.png"
}

# Batch B: Walls (48x48 -> env)
$rawB = Gen-Raw "batch_b_walls" "raw_assets\prompts\batch_b_walls.txt" $REF_WALL
python tools\normalize_assets.py icons $rawB --out-dir approved_assets\aethel\env --names wall_wood wall_stone wall_steel wall_breach --size 48 --preview-dir approved_assets\aethel\env --preview-name preview_walls
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch B" }

# Batch C: Forts 1-4 (32x32 -> forts)
$rawC = Gen-Raw "batch_c_forts" "raw_assets\prompts\batch_c_forts.txt" $REF_SYM
python tools\normalize_assets.py icons $rawC --out-dir approved_assets\aethel\forts --names fort_barricade fort_oil_trench fort_trap fort_repair_post --size 32 --preview-dir approved_assets\aethel\forts --preview-name preview_forts1
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch C" }

# Batch D: Fort 5 + SpecMats 1-3 (32x32 -> forts, spec)
$rawD = Gen-Raw "batch_d_beacon_specs" "raw_assets\prompts\batch_d_beacon_specs.txt" $REF_SYM
python tools\normalize_assets.py icons $rawD --out-dir approved_assets\aethel\spec --out-dirs approved_assets\aethel\forts approved_assets\aethel\spec approved_assets\aethel\spec approved_assets\aethel\spec --names fort_beacon spec_fire spec_frost spec_storm --size 32 --preview-dir approved_assets\aethel\spec --preview-name preview_specs1
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch D" }

# Batch E: SpecMats 4-5 + 2 New Heroes (32x32 -> spec, heroes)
$rawE = Gen-Raw "batch_e_spec_heroes" "raw_assets\prompts\batch_e_spec_heroes.txt" $REF_SYM
python tools\normalize_assets.py icons $rawE --out-dir approved_assets\aethel\heroes --out-dirs approved_assets\aethel\spec approved_assets\aethel\spec approved_assets\aethel\heroes approved_assets\aethel\heroes --names spec_aegis spec_royal aethel_hero_bram aethel_hero_seraphina --size 32 --preview-dir approved_assets\aethel\heroes --preview-name preview_heroes_v6
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch E" }

# Batch F: Core Symbols 1-4 (32x32 -> symbols)
$rawF = Gen-Raw "batch_f_syms1" "raw_assets\prompts\batch_f_syms1.txt" $REF_SYM
python tools\normalize_assets.py icons $rawF --out-dir approved_assets\aethel\symbols --names sym_miner sym_wall_mason sym_sunstone sym_refinery --size 32 --preview-dir approved_assets\aethel\symbols --preview-name preview_syms_v6_1
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch F" }

# Batch G: Core Symbols 5-8 (32x32 -> symbols)
$rawG = Gen-Raw "batch_g_syms2" "raw_assets\prompts\batch_g_syms2.txt" $REF_SYM
python tools\normalize_assets.py icons $rawG --out-dir approved_assets\aethel\symbols --names sym_forester sym_bronze_arrow sym_war_drum sym_dove --size 32 --preview-dir approved_assets\aethel\symbols --preview-name preview_syms_v6_2
if ($LASTEXITCODE -ne 0) { throw "Failed normalizing Batch G" }

# Step 3: 4 Flagship Animated Sprite Sheets (128x32 PNG + GIF + JSON)
$animSpecs = @(
    @{ name = "anim_vanguard"; prompt = "raw_assets\prompts\anim_vanguard.txt"; ref = "approved_assets\aethel\heroes\aethel_hero_vanguard.png"; base = "approved_assets\aethel\heroes\aethel_hero_vanguard_sheet" },
    @{ name = "anim_lyra"; prompt = "raw_assets\prompts\anim_lyra.txt"; ref = "approved_assets\aethel\heroes\aethel_hero_lyra.png"; base = "approved_assets\aethel\heroes\aethel_hero_lyra_sheet" },
    @{ name = "anim_goblin"; prompt = "raw_assets\prompts\anim_goblin.txt"; ref = "approved_assets\aethel\enemies\enemy_goblin.png"; base = "approved_assets\aethel\enemies\enemy_goblin_sheet" },
    @{ name = "anim_bat_rider"; prompt = "raw_assets\prompts\anim_bat_rider.txt"; ref = "approved_assets\aethel\enemies\enemy_bat_rider.png"; base = "approved_assets\aethel\enemies\enemy_bat_rider_sheet" }
)

foreach ($a in $animSpecs) {
    $rawAnim = Gen-Raw $a.name $a.prompt $a.ref
    python tools\slice_anim_sheet.py $rawAnim --out-sheet "$($a.base).png" --out-gif "$($a.base).gif" --out-json "$($a.base).json" --size 32 --fps 6
    if ($LASTEXITCODE -ne 0) { throw "Failed slicing $($a.name)" }
}

# Sync everything from approved_assets\aethel -> web\public\assets
foreach ($sub in @("env", "forts", "spec", "heroes", "symbols", "enemies")) {
    New-Item -ItemType Directory -Force -Path "web\public\assets\$sub" | Out-Null
    Copy-Item "approved_assets\aethel\$sub\*" "web\public\assets\$sub\" -Force
}

Write-Host "ALL_V6_BATCHES_DONE"
