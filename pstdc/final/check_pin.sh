#!/bin/sh
# Summarise LEF pins: direction, use, layers, and which macro edge the pin sits on.

L=${1:-ip/por_3v3_selfbiased/lef/por_3v3_selfbiased.lef}

if [ ! -f "$L" ]; then
  printf 'Error: file not found: %s\n' "$L" >&2
  exit 1
fi

echo "== $(basename "$L")"

awk '
  # track the pin RECT closest to the macro boundary
  function near(ax1, ay1, ax2, ay2,   cx, cy, d, e) {
    cx = (ax1 + ax2) / 2; cy = (ay1 + ay2) / 2
    d = cx; e = "W"
    if (W - cx < d) { d = W - cx; e = "E" }
    if (cy < d)     { d = cy;     e = "S" }
    if (H - cy < d) { d = H - cy; e = "N" }
    if (best == "" || d < bd) { bd = d; best = sprintf("%s (%.1f,%.1f)", e, cx, cy) }
  }
  function edge() {
    if (use == "POWER" || use == "GROUND") return "-"
    return (best == "") ? "?" : best
  }
  /^ *SIZE/              { W = $2; H = $4; print "  size:", $2, "x", $4, "um"
                           printf "  %-10s %-7s %-7s %-22s %s\n", "PIN", "DIR", "USE", "EDGE (x,y)", "LAYERS" }
  /^ *PIN /              { pin = $2; use = "SIGNAL"; dir = "?"; lay = ""; best = "" }
  /^[ \t]*DIRECTION / && pin != "" { dir = $2 }
  /^ *USE /              { use = $2 }
  /^ *LAYER / && pin != "" { if (index(lay, " " $2) == 0) lay = lay " " $2 }
  /^[ \t]*RECT / && pin != "" { near($2, $3, $4, $5) }
  /^ *END / && $2 == pin { printf "  %-10s %-7s %-7s %-22s%s\n", pin, dir, use, edge(), lay; pin = "" }
  /^ *OBS/               { obs = 1; ol = "" }
  /^ *LAYER / && obs     { ol = ol " " $2 }
  /^ *END *$/ && obs     { print "  OBS:" ol; obs = 0 }
' "$L"

grep -q DIRECTION "$L" || echo "  note: LEF has no DIRECTION statements (DIR shows ?)"
