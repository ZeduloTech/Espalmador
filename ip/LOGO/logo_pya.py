import pya

# ================= CONFIGURATION (gf180mcuD - 5LM Stack) =================
ANT_IMAGE_PATH     = "/home/iappiah/logo/ANT_NEG.png"
GLOBE_IMAGE_PATH   = "/home/iappiah/logo/ZeduloLogoTransparent.png"
TILLITIS_TEXT_PATH = "/home/iappiah/logo/TILLITIS_LOGO_NEG.png"
ZEDULO_TEXT_PATH   = "/home/iappiah/logo/Zedulo.png"
OUTPUT_GDS         = "/home/iappiah/logo/LOGO.gds"
CELL_NAME          = "LOGO"

# Max dimensions (um) including PMNDMY & PR_bndry margin: W <= 148.0 um, H <= 110.0 um
MAX_W_UM           = 148.0
MAX_H_UM           = 110.0
EXCLUDE_MARG_UM    = 0.50    # Outer margin on each side
LOGO_GAP_UM        = 6.00    # Horizontal gap between Left column and Right column
TEXT_GAP_UM        = 4.00    # Vertical gap between each logo and its text below
TEXT_WIDTH_RATIO   = 0.90    # Text width relative to the emblem above it (0.0 - 1.0)

# Per-image background composite & polarity settings
ANT_BG_LUM         = 0
ANT_INVERT         = True
ANT_THRESHOLD      = 128

GLOBE_BG_LUM       = 255
GLOBE_INVERT       = False
GLOBE_THRESHOLD    = 195

TEXT_BG_LUM        = 0
TEXT_INVERT        = True
TEXT_THRESHOLD     = 128

PIXEL_UM           = 0.50    # Individual selectable 0.50 um x 0.50 um box size
MIN_AREA_UM2       = 0.60    # > 0.5625 um^2 (clears MT.4 min MetalTop area)

ADD_VIAS           = False   # Disabled: no Via4 shapes generated
ADD_EXCLUDE        = True    # Add PMNDMY (152/5) to block dummy metal fill
ADD_PR_BNDRY       = True    # Add PR_bndry (0/0) matching the outer cell boundary
SLOT_WIDE          = False   # Disabled: no vertical slot cuts

# gf180mcuD physical top two metals and boundary/exclude layers
LOWER_METAL        = (46, 0) # Metal4
TOP_METAL          = (81, 0) # Metal5 (physical 11K MetalTop in gf180mcuD)
EXCLUDE_LYR        = (152, 5)# PMNDMY dummy metal exclude layer
PR_BNDRY_LYR       = (0, 0)  # PR_bndry place-and-route boundary layer
# =========================================================================

def snap_grid(val_dbu, grid_dbu=5):
    return int(round(val_dbu / grid_dbu)) * grid_dbu

def build_logo_boxes(img, target_w_px, target_h_px, bg_lum, invert, threshold, dbu, label=""):
    scaled = img.scaled(
        max(1, target_w_px),
        max(1, target_h_px),
        pya.Qt.KeepAspectRatio,
        pya.Qt.SmoothTransformation
    )

    argb = scaled.convertToFormat(pya.QImage.Format_ARGB32)
    w, h = argb.width(), argb.height()

    # 1. Build 2D boolean pixel grid (compositing transparency over image's native bg_lum)
    grid = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            px = argb.pixel(x, y)
            alpha = (px >> 24) & 0xFF
            r     = (px >> 16) & 0xFF
            g     = (px >> 8)  & 0xFF
            b     = px & 0xFF

            lum = int(0.299 * r + 0.587 * g + 0.114 * b)
            val = (lum * alpha + bg_lum * (255 - alpha)) // 255
            is_dark = val < threshold
            grid[y][x] = (not invert and is_dark) or (invert and not is_dark)

    # 2. Eliminate diagonal corner-to-corner touches on the 0.50 um grid
    changed = True
    while changed:
        changed = False
        for y in range(h - 1):
            for x in range(w - 1):
                tl, tr = grid[y][x], grid[y][x + 1]
                bl, br = grid[y + 1][x], grid[y + 1][x + 1]
                if tl and br and not tr and not bl:
                    grid[y][x + 1] = True
                    changed = True
                elif tr and bl and not tl and not br:
                    grid[y][x] = True
                    changed = True

    px_dbu = snap_grid(int(round(PIXEL_UM / dbu)))
    raw_boxes = []
    merged_check = pya.Region()

    # 3. Create individual 0.50 um x 0.50 um boxes (flip Y so image is right-side up)
    for y in range(h):
        for x in range(w):
            if grid[y][x]:
                y_gds = h - 1 - y
                b = pya.Box(
                    x * px_dbu,
                    y_gds * px_dbu,
                    (x + 1) * px_dbu,
                    (y_gds + 1) * px_dbu
                )
                raw_boxes.append(b)
                merged_check.insert(b)

    if not raw_boxes:
        raise ValueError(f"[{label}] No pixels matched threshold={threshold} (bg_lum={bg_lum}).")

    # 4. Filter out boxes belonging to isolated clusters < 0.60 um^2 (clears MT.4 min area)
    #    while keeping every surviving 0.50 x 0.50 um box unmerged and individually selectable
    merged_check.merge()
    min_area_dbu2 = int(round(MIN_AREA_UM2 / (dbu ** 2)))
    valid_islands = pya.Region()
    for poly in merged_check.each():
        if poly.area() >= min_area_dbu2:
            valid_islands.insert(poly)

    clean_boxes = [b for b in raw_boxes if not valid_islands.interacting(pya.Region(b)).is_empty()]

    bbox = pya.Box()
    for b in clean_boxes:
        bbox += b

    print(f"[{label}] individual_boxes={len(clean_boxes)}, size={bbox.width()*dbu:.2f}x{bbox.height()*dbu:.2f} um")
    return clean_boxes, bbox

def move_boxes(boxes, dx, dy):
    return [b.moved(dx, dy) for b in boxes]

def boxes_bbox(boxes):
    bb = pya.Box()
    for b in boxes:
        bb += b
    return bb

def generate_gf180mcud_combined_logo():
    img_ant = pya.QImage(ANT_IMAGE_PATH)
    if img_ant.isNull():
        raise FileNotFoundError(f"Could not load ant image at: {ANT_IMAGE_PATH}")

    img_globe = pya.QImage(GLOBE_IMAGE_PATH)
    if img_globe.isNull():
        raise FileNotFoundError(f"Could not load globe image at: {GLOBE_IMAGE_PATH}")

    img_tillitis = pya.QImage(TILLITIS_TEXT_PATH)
    if img_tillitis.isNull():
        raise FileNotFoundError(f"Could not load tillitis text image at: {TILLITIS_TEXT_PATH}")

    img_zedulo = pya.QImage(ZEDULO_TEXT_PATH)
    if img_zedulo.isNull():
        raise FileNotFoundError(f"Could not load Zedulo text image at: {ZEDULO_TEXT_PATH}")

    layout = pya.Layout()
    layout.dbu = 0.001  # Required 0.001 um database unit for GF180MCU
    cell = layout.create_cell(CELL_NAME)

    l_m4      = layout.layer(*LOWER_METAL)
    l_m5      = layout.layer(*TOP_METAL)
    l_excl    = layout.layer(*EXCLUDE_LYR)
    l_prbndry = layout.layer(*PR_BNDRY_LYR)

    # Calculate shared emblem height so (emblem + text) fits inside W=148, H=110
    marg_reserve = EXCLUDE_MARG_UM if (ADD_EXCLUDE or ADD_PR_BNDRY) else 0.0
    usable_w_um  = MAX_W_UM - 2.0 * marg_reserve - LOGO_GAP_UM
    usable_h_um  = MAX_H_UM - 2.0 * marg_reserve

    ar_ant      = img_ant.width() / float(img_ant.height())
    ar_globe    = img_globe.width() / float(img_globe.height())
    ar_tillitis = img_tillitis.width() / float(img_tillitis.height())
    ar_zedulo   = img_zedulo.width() / float(img_zedulo.height())

    h_factor_left  = 1.0 + (TEXT_WIDTH_RATIO * ar_ant / ar_tillitis)
    h_factor_right = 1.0 + (TEXT_WIDTH_RATIO * ar_globe / ar_zedulo)
    max_h_factor   = max(h_factor_left, h_factor_right)

    shared_h_um = min(
        (usable_h_um - TEXT_GAP_UM) / max_h_factor,
        usable_w_um / (ar_ant + ar_globe)
    )

    # Pixel targets for emblems
    target_h_px   = int(shared_h_um / PIXEL_UM)
    ant_w_px      = int((shared_h_um * ar_ant) / PIXEL_UM)
    globe_w_px    = int((shared_h_um * ar_globe) / PIXEL_UM)

    # Pixel targets for text banners beneath each emblem
    tillitis_w_px = int((shared_h_um * ar_ant * TEXT_WIDTH_RATIO) / PIXEL_UM)
    tillitis_h_px = int((tillitis_w_px / ar_tillitis))
    zedulo_w_px   = int((shared_h_um * ar_globe * TEXT_WIDTH_RATIO) / PIXEL_UM)
    zedulo_h_px   = int((zedulo_w_px / ar_zedulo))

    boxes_ant,      ant_bb = build_logo_boxes(img_ant,      ant_w_px,      target_h_px,   ANT_BG_LUM,   ANT_INVERT,   ANT_THRESHOLD,   layout.dbu, "ANT")
    boxes_tillitis, til_bb = build_logo_boxes(img_tillitis, tillitis_w_px, tillitis_h_px, TEXT_BG_LUM,  TEXT_INVERT,  TEXT_THRESHOLD,  layout.dbu, "TILLITIS_TXT")
    boxes_globe,    glb_bb = build_logo_boxes(img_globe,    globe_w_px,    target_h_px,   GLOBE_BG_LUM, GLOBE_INVERT, GLOBE_THRESHOLD, layout.dbu, "GLOBE")
    boxes_zedulo,   zed_bb = build_logo_boxes(img_zedulo,   zedulo_w_px,   zedulo_h_px,   TEXT_BG_LUM,  TEXT_INVERT,  TEXT_THRESHOLD,  layout.dbu, "ZEDULO_TXT")

    # Stack "tillitis" directly below ANT (centered horizontally under ANT)
    tgap_dbu = snap_grid(int(round(TEXT_GAP_UM / layout.dbu)))
    boxes_tillitis = move_boxes(
        boxes_tillitis,
        snap_grid(ant_bb.center().x - til_bb.center().x),
        snap_grid(ant_bb.bottom - tgap_dbu - til_bb.top)
    )
    col_left = boxes_ant + boxes_tillitis
    left_bb  = boxes_bbox(col_left)

    # Stack "Zedulo" directly below GLOBE (centered horizontally under GLOBE)
    boxes_zedulo = move_boxes(
        boxes_zedulo,
        snap_grid(glb_bb.center().x - zed_bb.center().x),
        snap_grid(glb_bb.bottom - tgap_dbu - zed_bb.top)
    )
    col_right = boxes_globe + boxes_zedulo
    right_bb  = boxes_bbox(col_right)

    # Place Left column (ANT + tillitis) and Right column (GLOBE + Zedulo) side-by-side
    gap_dbu   = snap_grid(int(round(LOGO_GAP_UM / layout.dbu)))
    col_left  = move_boxes(col_left,  -snap_grid(left_bb.right + gap_dbu // 2), -snap_grid(left_bb.center().y))
    col_right = move_boxes(col_right, -snap_grid(right_bb.left - gap_dbu // 2), -snap_grid(right_bb.center().y))

    all_boxes = col_left + col_right
    all_bb    = boxes_bbox(all_boxes)

    # 5. Center combined logo at (0, 0) snapped to 5 nm (0.005 um) manufacturing grid
    center    = all_bb.center()
    all_boxes = move_boxes(all_boxes, -snap_grid(center.x), -snap_grid(center.y))
    final_bb  = boxes_bbox(all_boxes)

    # 6. Insert individual 0.50 um x 0.50 um boxes on Metal4 and Metal5 (unmerged)
    shapes_m4 = cell.shapes(l_m4)
    shapes_m5 = cell.shapes(l_m5)
    for b in all_boxes:
        shapes_m4.insert(b)
        shapes_m5.insert(b)

    # 7. Add PMNDMY dummy-fill exclusion and PR_bndry around the logo bounding box
    if ADD_EXCLUDE or ADD_PR_BNDRY:
        margin = snap_grid(int(round(EXCLUDE_MARG_UM / layout.dbu)))
        outer_box = final_bb.enlarged(margin, margin)
        if ADD_EXCLUDE:
            cell.shapes(l_excl).insert(outer_box)
        if ADD_PR_BNDRY:
            cell.shapes(l_prbndry).insert(outer_box)

    layout.write(OUTPUT_GDS)
    total_bbox = cell.bbox()
    print(f"Generated '{CELL_NAME}' at {OUTPUT_GDS} ({len(all_boxes)} individual 0.50x0.50 um boxes per layer)")
    print(f"Metal size: {final_bb.width()*layout.dbu:.2f} x {final_bb.height()*layout.dbu:.2f} um")
    print(f"Total cell (with PMNDMY & PR_bndry): {total_bbox.width()*layout.dbu:.2f} x {total_bbox.height()*layout.dbu:.2f} um")

generate_gf180mcud_combined_logo()

