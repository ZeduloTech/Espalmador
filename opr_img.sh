#!/bin/bash

:<< 'COMMENT'

Rendering the FINAL GDS with KLayout

COMMENT

# Getting Latest Run
CUR_TAG=$PWD
RUN_TAG=("$CUR_TAG"/librelane/runs/RUN_*)
LAST_RUN=${RUN_TAG[-1]}
GDS="$LAST_RUN/final/gds/chip_top.gds"

# GF180 layer properties (colours)
LYP=$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['KLAYOUT_PROPERTIES'])" "$LAST_RUN/resolved.json" 2>/dev/null)
[ -f "$LYP" ] || { echo "ERROR: .lyp not found ($LYP) - set LYP= manually"; exit 1; }
echo "Using GDS: $GDS"
echo "Using LYP: $LYP"

mkdir -p klayout_img
read -p "Enter preferred name for {filename}.png: " filename

# Render script
cat > klayout_img/render.py << 'EOF'
import pya
lv = pya.LayoutView()
lv.set_config("background-color", "#000000")
lv.set_config("grid-visible", "false")
lv.set_config("text-visible", "false")
lv.load_layout(gds, 0)
if lyp:
    lv.load_layer_props(lyp)
lv.max_hier()
lv.zoom_fit()
lv.save_image(out, 4000, 2575)
EOF

# Generating Chip Floorplan Image
QT_QPA_PLATFORM=offscreen klayout -z -nc -rx \
    -rd gds="$GDS" -rd lyp="$LYP" -rd out="klayout_img/$filename.png" \
    -r klayout_img/render.py

echo "Image generated $CUR_TAG/klayout_img/$filename.png"
