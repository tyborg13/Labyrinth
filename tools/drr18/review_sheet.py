"""Use the art gate's board and cel proof panels with separate view scales."""
import math

from PIL import Image, ImageDraw, ImageOps

import art_identity_gate as gate


def make_sheet(front, rear, kit, landmarks, checks, anchors, root, out, provenance):
    canon = gate.canon_entries(root, include_retired=True)
    peers = [gate.matching_view(canon, canon[name], False) for name in kit["peers"]]
    paths = [gate.repo_path(root, entry["path"]) for entry in [canon["hero_front"], *peers]]
    art = [gate.rgba(path) for path in paths]
    coverage = gate.coverage(root)
    peer_scales = [coverage.get(entry["path"], {}).get("art_scale", 1.0) for entry in peers]
    front_image, rear_image = gate.rgba(front), gate.rgba(rear)
    front_scale, rear_scale = (checks[view]["art_scale"]["value"] for view in ("front", "rear"))
    subjects = [(art[0], 1.0, "hero"), (art[1], peer_scales[0], peers[0]["id"]),
                (front_image, front_scale, "candidate front"), (rear_image, rear_scale, "candidate rear"),
                (ImageOps.mirror(front_image), front_scale, "candidate mirrored"),
                (art[2], peer_scales[1], peers[1]["id"])]
    cel, look, settings_digest = gate.cel_sheet_subjects(
        subjects, [paths[0], paths[1], front, rear, front, paths[2]], kit["id"], kit["kind"], root)
    backdrop, slots = gate.sheet_backdrop(root)
    slots = slots[:6]
    defaults = gate.SHEET_DEFAULTS
    top = math.floor(max(0, min(slot["centre"][1] for slot in slots) - defaults["crop_above_slot"]))
    candidate_anchors = {2: anchors["front"], 3: anchors["rear"],
                         4: [front_image.width - anchors["front"][0], anchors["front"][1]]}

    def board_row(items):
        peers_and_labels = [(None, scale, label) if i in candidate_anchors else (sprite, scale, label)
                            for i, (sprite, scale, label) in enumerate(items)]
        row = gate.render_board_row(backdrop, slots, peers_and_labels)
        for index, (anchor_x, anchor_y) in candidate_anchors.items():
            sprite, scale, _ = items[index]
            x, y = slots[index]["centre"]
            factor = slots[index]["screen_px_per_canvas_px"] * scale
            size = (round(sprite.width * factor), round(sprite.height * factor))
            row.alpha_composite(sprite.resize(size, Image.Resampling.NEAREST),
                                (round(x - anchor_x * factor), round(y - anchor_y * factor) - top))
        return row

    row, cel_row = board_row(subjects), board_row(cel)
    line = defaults["table_line_height"]
    margin = defaults["margin"]
    detail_y = 5 * row.height + line
    table_y = detail_y + defaults["detail_height"]
    rows = [(f"{view}.{name}", metric) for view in ("front", "rear", "rear_consistency")
            for name, metric in checks[view].items()]
    notes = [look, *provenance, "cel settings sha256 " + settings_digest]
    output = Image.new("RGBA", (row.width * 2, table_y + (len(rows) + len(notes) + 3) * line), "#14100c")
    output.alpha_composite(row, (0, 0))
    output.alpha_composite(row.resize((row.width * 2, row.height * 2), Image.Resampling.NEAREST), (0, row.height))
    output.alpha_composite(cel_row.resize((row.width * 2, row.height * 2), Image.Resampling.NEAREST),
                           (0, 3 * row.height + line))
    draw, font = ImageDraw.Draw(output), gate.proof_font()
    draw.text((margin, 3 * row.height), "as shipped", font=font, fill="#c9a25e")
    for index, (view, sprite) in enumerate((("front", front_image), ("rear", rear_image))):
        x, y = margin + index * defaults["detail_step_x"], detail_y + defaults["detail_offset_y"]
        draw.text((x, detail_y), view, font=font, fill="#c9a25e")
        output.alpha_composite(sprite.resize((sprite.width * 2, sprite.height * 2), Image.Resampling.NEAREST), (x, y))
        gate.draw_landmarks(draw, landmarks[view], (x, y))
    draw.text((margin, table_y), "metric                         value       band                  status",
              font=font, fill="#c9a25e")
    colors = {"PASS": "#5fae62", "FAIL": "#e0483c"}
    for index, (name, metric) in enumerate(rows, 1):
        value = "N/A" if metric["value"] is None else f"{metric['value']:.4f}"
        draw.text((margin, table_y + line * index),
                  "%-30s %-11s %-21s %s" % (name, value, metric["band"] or "unbanded", metric["status"]),
                  font=font, fill=colors.get(metric["status"], "#c9a25e"))
    for index, note in enumerate(notes, len(rows) + 2):
        draw.text((margin, table_y + line * index), note, font=font, fill="#c9a25e")
    output.convert("RGB").save(out)
