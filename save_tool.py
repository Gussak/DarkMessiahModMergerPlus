#!/usr/bin/env python3

# SPDX-License-Identifier: Apache-2.0

#WIP AI code

"""
Dark Messiah of Might and Magic (.sav <-> .hl* <-> .json) Unpacker & Repacker
Usage:
  python3 dm_sav_tool.py unpack quickB.sav
  python3 dm_sav_tool.py pack quickB_extracted quickB_modified.sav
"""

import base64
import json
import os
import re
import struct
import sys


def parse_hl_to_json(hl_bytes, filename):
  """
    Parses a Source/Arkane .hl1/.hl2/.hl3 stream into an editable JSON structure.
    Extracts editable null-terminated strings and locates entity/field blocks
    while preserving exact binary framing for lossless round-trip rebuilding.
    """
  # Locate Source SAV section tags if present (PVAL, ETAB, DATA, etc.)
  sections = []
  for tag in (b"VALV", b"PVAL", b"ETAB", b"DATA", b"ENTITIES"):
    idx = hl_bytes.find(tag)
    if idx != -1:
      sections.append({"tag": tag.decode("ascii"), "offset": idx})
  sections.sort(key=lambda x: x["offset"])

  # Extract readable strings with exact byte offsets & lengths for safe editing
  strings = []
  for m in re.finditer(rb"([ -~]{3,})\x00", hl_bytes):
    val = m.group(1).decode("ascii")
    strings.append({
        "offset": m.start(),
        "max_byte_len": len(m.group(1)),
        "value": val,
    })

  return {
      "filename": filename,
      "original_size": len(hl_bytes),
      "magic_hex": hl_bytes[:16].hex(" "),
      "sections_detected": sections,
      "editable_strings": strings,
      "raw_base64": base64.b64encode(hl_bytes).decode("ascii"),
  }


def rebuild_hl_from_json(json_obj):
  """
    Rebuilds the .hl* binary from the JSON object, applying any modified
    fixed-length or shorter strings cleanly without corrupting offsets.
    """
  buf = bytearray(base64.b64decode(json_obj["raw_base64"]))

  for entry in json_obj.get("editable_strings", []):
    offset = entry["offset"]
    max_len = entry["max_byte_len"]
    new_bytes = entry["value"].encode("ascii", errors="replace")

    if len(new_bytes) > max_len:
      raise ValueError(
          f"String '{entry['value']}' at offset {offset} exceeds original max "
          f"length ({len(new_bytes)} > {max_len} bytes). Keep edited strings <= "
          "original length to preserve binary block offsets."
      )

    # Write updated string + null terminator, padding remaining bytes with 0x00
    buf[offset : offset + len(new_bytes)] = new_bytes
    buf[offset + len(new_bytes) : offset + max_len + 1] = b"\x00" * (
        max_len - len(new_bytes) + 1
    )

  return bytes(buf)


def unpack_sav(sav_path):
  with open(sav_path, "rb") as f:
    data = f.read()

  if data[:4] != b"JSAV":
    raise ValueError(f"Expected JSAV magic header, got {data[:4]!r}")

  out_dir = os.path.splitext(sav_path)[0] + "_extracted"
  os.makedirs(out_dir, exist_ok=True)

  # Find all .hl1/.hl2/.hl3 entries in the JSAV directory
  matches = list(re.finditer(rb"([a-zA-Z0-9_.-]+\.hl[1-3])\x00", data))
  if not matches:
    raise RuntimeError("No embedded .hl1/.hl2/.hl3 entries found in JSAV file.")

  manifest = {
      "source_sav": os.path.basename(sav_path),
      "prefix_base64": base64.b64encode(data[: matches[0].start()]).decode(
          "ascii"
      ),
      "entries": [],
  }

  for i, match in enumerate(matches):
    fname = match.group(1).decode("ascii")
    entry_start = match.start()

    # Arkane JSAV uses a 260-byte (MAX_PATH) filename slot + 8 bytes (uncompressed_size, stored_size)
    # Check standard 260-byte slot first, fallback to scanning first non-zero header
    header_size = 260 + 8
    payload_start = entry_start + header_size
    next_entry = matches[i + 1].start() if i + 1 < len(matches) else len(data)

    # Verify if size fields sit at entry_start + 260
    if entry_start + 268 <= next_entry:
      uncomp_size, stored_size = struct.unpack_from(
          "<II", data, entry_start + 260
      )
      if 0 < stored_size <= (next_entry - payload_start):
        header_bytes = data[entry_start:payload_start]
        payload = data[payload_start : payload_start + stored_size]
        trailing = data[payload_start + stored_size : next_entry]
      else:
        # Fallback: preserve exact raw slice between entries
        header_bytes = data[entry_start : entry_start + 260]
        payload = data[entry_start + 260 : next_entry]
        trailing = b""
    else:
      header_bytes = data[entry_start : entry_start + 260]
      payload = data[entry_start + 260 : next_entry]
      trailing = b""

    # Save raw .hl* file
    hl_path = os.path.join(out_dir, fname)
    with open(hl_path, "wb") as out_f:
      out_f.write(payload)

    # Save editable .json file
    json_data = parse_hl_to_json(payload, fname)
    json_path = hl_path + ".json"
    with open(json_path, "w", encoding="utf-8") as jf:
      json.dump(json_data, jf, indent=2)

    manifest["entries"].append({
        "filename": fname,
        "header_base64": base64.b64encode(header_bytes).decode("ascii"),
        "trailing_base64": base64.b64encode(trailing).decode("ascii"),
    })

    print(
        f"Unpacked {fname} ({len(payload):,} bytes) -> {fname}.json"
        f" (sections: {[s['tag'] for s in json_data['sections_detected']]})"
    )

  with open(os.path.join(out_dir, "manifest.json"), "w", encoding="utf-8") as mf:
    json.dump(manifest, mf, indent=2)
  print(f"\nDone! Files saved to: {out_dir}/")


def pack_sav(extracted_dir, out_sav_path):
  manifest_path = os.path.join(extracted_dir, "manifest.json")
  with open(manifest_path, "r", encoding="utf-8") as mf:
    manifest = json.load(mf)

  out_buf = bytearray(base64.b64decode(manifest["prefix_base64"]))

  for entry in manifest["entries"]:
    fname = entry["filename"]
    json_path = os.path.join(extracted_dir, fname + ".json")
    with open(json_path, "r", encoding="utf-8") as jf:
      json_obj = json.load(jf)

    payload = rebuild_hl_from_json(json_obj)
    header = bytearray(base64.b64decode(entry["header_base64"]))
    trailing = base64.b64decode(entry["trailing_base64"])

    # Update size fields in the 268-byte JSAV entry header if present
    if len(header) == 268:
      struct.pack_into("<II", header, 260, len(payload), len(payload))

    out_buf.extend(header)
    out_buf.extend(payload)
    out_buf.extend(trailing)
    print(f"Packed {fname} ({len(payload):,} bytes)")

  with open(out_sav_path, "wb") as out_f:
    out_f.write(out_buf)
  print(f"\nRebuilt save file: {out_sav_path} ({len(out_buf):,} bytes)")


if __name__ == "__main__":
  if len(sys.argv) < 3:
    print(
        "Usage:\n  python3 dm_sav_tool.py unpack <input.sav>\n  python3"
        " dm_sav_tool.py pack <extracted_dir> <output.sav>"
    )
    sys.exit(1)

  cmd = sys.argv[1].lower()
  if cmd == "unpack":
    unpack_sav(sys.argv[2])
  elif cmd == "pack":
    if len(sys.argv) < 4:
      print("Usage: python3 dm_sav_tool.py pack <extracted_dir> <output.sav>")
      sys.exit(1)
    pack_sav(sys.argv[2], sys.argv[3])
  else:
    print(f"Unknown command: {cmd}")
