#!/usr/bin/env python3

# SPDX-License-Identifier: Apache-2.0

#WIP AI code (not tested yet), try to convert multiplayer vmf to singleplayer before recompiling it as bsp thru wine/hammer commandline tools

import re
import sys
from pathlib import Path

# --- CONFIGURATION ---
DEFAULT_INPUT_VMF = "mam_crusade_1_stonehelm.vmf"
DEFAULT_OUTPUT_VMF = "mam_crusade_1_stonehelm_sp.vmf"
FALLBACK_SPAWN_ORIGIN = "0 0 128"
MAX_BREAKABLE_HEALTH = 150

SAFE_SOURCE_PREFIXES = (
    "worldspawn",
    "light",
    "env_",
    "prop_static",
    "prop_dynamic",
    "prop_physics",
    "prop_ragdoll",
    "prop_door_rotating",
    "func_detail",
    "func_brush",
    "func_wall",
    "func_illusionary",
    "func_door",
    "func_breakable",
    "func_physbox",
    "func_useableladder",
    "func_ladder",
    "func_areaportal",
    "func_occluder",
    "func_reflective_glass",
    "func_dust",
    "func_smokevolume",
    "func_precipitation",
    "infodecal",
    "info_overlay",
    "info_node",
    "info_target",
    "info_landmark",
    "info_particle_system",
    "ambient_generic",
    "soundscape",
    "trigger_once",
    "trigger_multiple",
    "trigger_hurt",
    "trigger_push",
    "trigger_teleport",
    "logic_",
    "math_",
    "path_",
    "keyframe_rope",
    "move_rope",
    "sky_camera",
    "shadow_control",
    "water_lod_control",
    "color_correction",
)

CLASSNAME_REMAP = {
    "mam_door_rotating": "prop_door_rotating",
    "prop_door_rotating_mp": "prop_door_rotating",
    "mam_door": "func_door",
    "func_door_mp": "func_door",
    "mam_ladder": "func_useableladder",
    "mam_breakable": "func_breakable",
    "func_breakable_mp": "func_breakable",
    "mam_barricade": "func_breakable",
    "mam_gate": "func_breakable",
    "prop_physics_multiplayer": "prop_physics",
}

MP_SPAWN_CANDIDATES = (
    "info_player_human",
    "info_player_undead",
    "info_player_deathmatch",
    "info_player_mam",
    "info_player_start",
)


def classify_mp_entity(classname: str, block: str) -> str:
    if classname in CLASSNAME_REMAP:
        return CLASSNAME_REMAP[classname]

    if classname.startswith(SAFE_SOURCE_PREFIXES):
        return "keep"

    has_brush_geometry = "solid\n" in block or "solid\r\n" in block
    has_model = '"model"' in block and not re.search(r'"model"\s+"\*\d+"', block)

    if "ladder" in classname:
        return "func_useableladder"

    if any(k in classname for k in ("door", "gate", "portcullis")):
        if has_model and not has_brush_geometry:
            return "prop_door_rotating"
        if has_brush_geometry:
            return "func_door"

    if any(k in classname for k in ("break", "barricade", "destruct", "plank", "wall")):
        if has_brush_geometry:
            return "func_breakable"

    if classname.startswith(("mam_", "mp_", "mm_mp_", "team_", "info_player_", "filter_activator_team")):
        return "strip"

    return "keep"


def extract_initial_spawn(vmf_text: str) -> str:
    pattern = re.compile(
        r'entity\s*\{[^{}]*?"classname"\s+"('
        + "|".join(MP_SPAWN_CANDIDATES)
        + r')"[^{}]*?"origin"\s+"([^"]+)"',
        re.IGNORECASE | re.DOTALL,
    )
    match = pattern.search(vmf_text)
    if match:
        parts = match.group(2).strip().split()
        if len(parts) == 3:
            x, y, z = map(float, parts)
            return f"{x} {y} {z + 16}"
    return FALLBACK_SPAWN_ORIGIN


def remove_connections_block(block: str) -> str:
    match = re.search(r'\n[ \t]*connections[ \t]*\r?\n?[ \t]*\{', block)
    if not match:
        return block

    start = match.start()
    brace_open = match.end() - 1
    depth = 0
    j = brace_open
    n = len(block)

    while j < n:
        if block[j] == "{":
            depth += 1
        elif block[j] == "}":
            depth -= 1
            if depth == 0:
                j += 1
                break
        j += 1

    return block[:start] + block[j:]


def strip_kv(block: str, keys: tuple[str, ...]) -> str:
    for kv in keys:
        block = re.sub(rf'\n[ \t]*"{kv}"\s+"[^"]*"', "", block, flags=re.IGNORECASE)
    return block


def fix_door_entity(block: str, new_classname: str) -> str:
    block = re.sub(
        r'("classname"\s+")[^"]+(")',
        rf'\g<1>{new_classname}\g<2>',
        block,
        count=1,
    )
    block = strip_kv(block, ("teamnum", "locked", "startsclosed", "mam_team", "damagefilter"))

    if new_classname == "prop_door_rotating":
        if re.search(r'"spawnflags"\s+"\d+"', block):
            block = re.sub(r'"spawnflags"\s+"\d+"', '"spawnflags" "256"', block)
        else:
            block = block.replace(
                f'"classname" "{new_classname}"',
                f'"classname" "{new_classname}"\n\t"spawnflags" "256"',
                1,
            )

    return remove_connections_block(block)


def fix_breakable_entity(block: str, new_classname: str) -> str:
    block = re.sub(
        r'("classname"\s+")[^"]+(")',
        rf'\g<1>{new_classname}\g<2>',
        block,
        count=1,
    )
    block = strip_kv(block, ("teamnum", "mam_team", "damagefilter", "minhealthdmg"))

    sf_match = re.search(r'"spawnflags"\s+"(\d+)"', block)
    if sf_match:
        flags = int(sf_match.group(1)) & ~1
        block = re.sub(r'"spawnflags"\s+"\d+"', f'"spawnflags" "{flags}"', block)

    hp_match = re.search(r'"health"\s+"(\d+)"', block, re.IGNORECASE)
    if hp_match:
        hp = int(hp_match.group(1))
        if hp > MAX_BREAKABLE_HEALTH or hp <= 0:
            block = re.sub(
                r'"health"\s+"\d+"',
                f'"health" "{MAX_BREAKABLE_HEALTH}"',
                block,
                flags=re.IGNORECASE,
            )

    return remove_connections_block(block)


def process_vmf(vmf_text: str) -> tuple[str, dict]:
    spawn_origin = extract_initial_spawn(vmf_text)
    out_chunks = []
    i = 0
    n = len(vmf_text)
    max_id = 10000

    stats = {
        "removed_mp": 0,
        "fixed_doors": 0,
        "fixed_ladders": 0,
        "fixed_breakables": 0,
        "spawn_origin": spawn_origin,
        "auto_actions": {},
    }

    for id_match in re.finditer(r'"id"\s+"(\d+)"', vmf_text):
        val = int(id_match.group(1))
        if val > max_id:
            max_id = val

    while i < n:
        match = re.search(r'(^|\n)[ \t]*entity[ \t]*\r?\n?[ \t]*\{', vmf_text[i:])
        if not match:
            out_chunks.append(vmf_text[i:])
            break

        block_start = i + match.start()
        brace_open = i + match.end() - 1
        out_chunks.append(vmf_text[i:block_start])

        depth = 0
        j = brace_open
        while j < n:
            if vmf_text[j] == "{":
                depth += 1
            elif vmf_text[j] == "}":
                depth -= 1
                if depth == 0:
                    j += 1
                    break
            j += 1

        entity_block = vmf_text[block_start:j]
        cls_match = re.search(r'"classname"\s+"([^"]+)"', entity_block)
        classname = cls_match.group(1).lower() if cls_match else ""

        action = classify_mp_entity(classname, entity_block)

        if not classname.startswith(SAFE_SOURCE_PREFIXES):
            stats["auto_actions"][classname] = action

        if action == "strip":
            stats["removed_mp"] += 1
            i = j
            continue

        target_cls = classname if action == "keep" else action

        if target_cls in ("prop_door_rotating", "func_door", "func_door_rotating"):
            entity_block = fix_door_entity(entity_block, target_cls)
            stats["fixed_doors"] += 1

        elif target_cls in ("func_breakable", "func_physbox", "prop_physics"):
            entity_block = fix_breakable_entity(entity_block, target_cls)
            stats["fixed_breakables"] += 1

        elif target_cls == "func_useableladder":
            entity_block = re.sub(
                r'("classname"\s+")[^"]+(")',
                r'\g<1>func_useableladder\g<2>',
                entity_block,
                count=1,
            )
            entity_block = remove_connections_block(entity_block)
            stats["fixed_ladders"] += 1

        elif classname.startswith(("trigger_", "func_button")):
            entity_block = remove_connections_block(entity_block)

        out_chunks.append(entity_block)
        i = j

    spawn_block = (
        f'\nentity\n'
        f'{{\n'
        f'\t"id" "{max_id + 1}"\n'
        f'\t"classname" "info_player_start"\n'
        f'\t"angles" "0 0 0"\n'
        f'\t"origin" "{spawn_origin}"\n'
        f'}}\n'
    )

    return "".join(out_chunks).rstrip() + spawn_block, stats


def main():
    input_file = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_INPUT_VMF
    output_file = sys.argv[2] if len(sys.argv) > 2 else DEFAULT_OUTPUT_VMF

    in_path = Path(input_file)
    if not in_path.exists():
        print(f"[!] Error: '{input_file}' not found.")
        return

    raw_vmf = in_path.read_text(encoding="utf-8", errors="ignore")
    fixed_vmf, stats = process_vmf(raw_vmf)

    Path(output_file).write_text(fixed_vmf, encoding="utf-8")
    print(f"[+] Done! Saved cleaned VMF to '{output_file}'")
    print(f"    - SP Spawn Origin      : {stats['spawn_origin']}")
    print(f"    - Stripped MP entities : {stats['removed_mp']}")
    print(f"    - Fixed/unlocked doors : {stats['fixed_doors']}")
    print(f"    - Fixed breakables     : {stats['fixed_breakables']}")
    print(f"    - Fixed ladders        : {stats['fixed_ladders']}")

    if stats["auto_actions"]:
        print("\n[*] Auto-classified non-standard entities:")
        for cls, act in sorted(stats["auto_actions"].items()):
            print(f"    - {cls:<30} -> {act}")


if __name__ == "__main__":
    main()
