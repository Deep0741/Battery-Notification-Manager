import math
import os
from PIL import Image, ImageDraw, ImageFilter

def create_battery_icon(is_alert=False, size=2048):
    # Create high-res 32-bit RGBA canvas
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    cx = size // 2
    cy = size // 2

    # Scale factors
    scale = size / 1024.0

    # Colors
    if not is_alert:
        # Modern Fluent Emerald & Electric Cyan palette
        primary_accent = (0, 220, 130)        # Electric Emerald
        secondary_accent = (0, 160, 255)      # Cyber Cyan
        body_outline = (255, 255, 255, 240)   # Crisp white outline
        body_fill = (16, 24, 38, 230)         # Deep frosted obsidian
        glow_color = (0, 210, 180, 140)
        symbol_fill = (255, 255, 255, 255)
    else:
        # High-intensity Alert Crimson & Amber palette
        primary_accent = (255, 50, 75)        # Electric Crimson
        secondary_accent = (255, 140, 0)      # Vivid Amber
        body_outline = (255, 255, 255, 250)
        body_fill = (40, 15, 20, 240)
        glow_color = (255, 60, 60, 160)
        symbol_fill = (255, 255, 255, 255)

    # Battery Terminal Cap (Top)
    cap_w = int(240 * scale)
    cap_h = int(70 * scale)
    cap_x0 = cx - cap_w // 2
    cap_y0 = int(90 * scale)
    cap_r = int(24 * scale)
    
    draw.rounded_rectangle(
        [cap_x0, cap_y0, cap_x0 + cap_w, cap_y0 + cap_h],
        radius=cap_r,
        fill=(220, 230, 245, 255),
        outline=(255, 255, 255, 220),
        width=int(12 * scale)
    )

    # Battery Main Chassis Outer
    body_w = int(580 * scale)
    body_h = int(770 * scale)
    body_x0 = cx - body_w // 2
    body_y0 = cap_y0 + cap_h + int(10 * scale)
    body_r = int(110 * scale)

    # Ambient glow backing
    glow_img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_img)
    glow_draw.rounded_rectangle(
        [body_x0 - int(20 * scale), body_y0 - int(20 * scale), 
         body_x0 + body_w + int(20 * scale), body_y0 + body_h + int(20 * scale)],
        radius=body_r + int(20 * scale),
        fill=glow_color
    )
    glow_img = glow_img.filter(ImageFilter.GaussianBlur(int(45 * scale)))
    img = Image.alpha_composite(glow_img, img)
    draw = ImageDraw.Draw(img)

    # Main Body Container Fill
    draw.rounded_rectangle(
        [body_x0, body_y0, body_x0 + body_w, body_y0 + body_h],
        radius=body_r,
        fill=body_fill,
        outline=body_outline,
        width=int(28 * scale)
    )

    # Inner Charge Level Pill (e.g. 85% full)
    pad = int(45 * scale)
    inner_x0 = body_x0 + pad
    inner_y0 = body_y0 + pad
    inner_w = body_w - (pad * 2)
    inner_h = body_h - (pad * 2)
    inner_r = body_r - int(25 * scale)

    # Charge fill height
    fill_fraction = 0.85 if not is_alert else 0.95
    fill_h = int(inner_h * fill_fraction)
    fill_y0 = inner_y0 + inner_h - fill_h

    # Draw gradient fill for battery level
    level_canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    level_draw = ImageDraw.Draw(level_canvas)

    for y in range(fill_y0, inner_y0 + inner_h):
        t = (y - fill_y0) / max(fill_h, 1)
        r = int(primary_accent[0] * (1 - t) + secondary_accent[0] * t)
        g = int(primary_accent[1] * (1 - t) + secondary_accent[1] * t)
        b = int(primary_accent[2] * (1 - t) + secondary_accent[2] * t)
        level_draw.line(
            [(inner_x0, y), (inner_x0 + inner_w, y)],
            fill=(r, g, b, 235),
            width=1
        )

    # Mask the gradient to rounded inner bounds
    mask = Image.new('L', (size, size), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.rounded_rectangle(
        [inner_x0, inner_y0, inner_x0 + inner_w, inner_y0 + inner_h],
        radius=inner_r,
        fill=255
    )
    img.paste(level_canvas, (0, 0), mask)

    # Draw Center Glyph
    draw = ImageDraw.Draw(img)

    if not is_alert:
        # High-tech Electric Lightning Bolt
        bolt_pts = [
            (cx + int(35 * scale), cy - int(210 * scale)),   # Top point
            (cx - int(120 * scale), cy + int(10 * scale)),   # Left notch
            (cx - int(10 * scale), cy + int(10 * scale)),    # Inward step
            (cx - int(45 * scale), cy + int(210 * scale)),   # Bottom point
            (cx + int(115 * scale), cy - int(10 * scale)),   # Right notch
            (cx + int(10 * scale), cy - int(10 * scale)),    # Inward step
        ]
        
        # Shadow/glow for bolt
        bolt_shadow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        bs_draw = ImageDraw.Draw(bolt_shadow)
        bs_draw.polygon(bolt_pts, fill=(0, 0, 0, 160))
        bolt_shadow = bolt_shadow.filter(ImageFilter.GaussianBlur(int(14 * scale)))
        img = Image.alpha_composite(img, bolt_shadow)
        draw = ImageDraw.Draw(img)

        # White bolt fill with crisp edges
        draw.polygon(bolt_pts, fill=symbol_fill)
        draw.line(bolt_pts + [bolt_pts[0]], fill=(255, 255, 255, 255), width=int(10 * scale))
    else:
        # Bold Warning Exclamation Mark (Urgent Alert)
        bar_w = int(85 * scale)
        bar_h = int(240 * scale)
        bar_y0 = cy - int(180 * scale)
        bar_r = int(35 * scale)

        dot_diam = int(90 * scale)
        dot_y0 = cy + int(110 * scale)

        # Draw warning exclamation bar
        draw.rounded_rectangle(
            [cx - bar_w // 2, bar_y0, cx + bar_w // 2, bar_y0 + bar_h],
            radius=bar_r,
            fill=symbol_fill,
            outline=(255, 230, 230, 255),
            width=int(6 * scale)
        )
        # Draw warning dot
        draw.ellipse(
            [cx - dot_diam // 2, dot_y0, cx + dot_diam // 2, dot_y0 + dot_diam],
            fill=symbol_fill,
            outline=(255, 230, 230, 255),
            width=int(6 * scale)
        )

    # Top Glass Reflection Highlight (Fluent/Glass styling)
    hl_pts = [
        (inner_x0 + int(10 * scale), inner_y0 + int(10 * scale)),
        (inner_x0 + inner_w - int(10 * scale), inner_y0 + int(10 * scale)),
        (inner_x0 + inner_w - int(10 * scale), inner_y0 + int(90 * scale)),
        (inner_x0 + int(10 * scale), inner_y0 + int(180 * scale)),
    ]
    draw.polygon(hl_pts, fill=(255, 255, 255, 45))

    return img

def main():
    os.makedirs('assets', exist_ok=True)
    os.makedirs('windows/runner/resources', exist_ok=True)

    print("Generating High-Resolution App Icons...")
    # Normal Icon
    normal_2k = create_battery_icon(is_alert=False, size=2048)
    normal_1k = normal_2k.resize((1024, 1024), Image.Resampling.LANCZOS)
    normal_1k.save('assets/app_icon.png', 'PNG')
    print("Saved assets/app_icon.png (1024x1024 RGBA)")

    # Alert Icon
    alert_2k = create_battery_icon(is_alert=True, size=2048)
    alert_1k = alert_2k.resize((1024, 1024), Image.Resampling.LANCZOS)
    alert_1k.save('assets/app_icon_alert.png', 'PNG')
    print("Saved assets/app_icon_alert.png (1024x1024 RGBA)")

    # Standard Windows Multi-Resolution Sizes
    ico_sizes = [(16, 16), (20, 20), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]

    # Export ICOs with all mipmaps
    normal_2k.save('assets/app_icon.ico', format='ICO', sizes=ico_sizes)
    print("Saved assets/app_icon.ico (8 multi-res mipmaps)")

    alert_2k.save('assets/app_icon_alert.ico', format='ICO', sizes=ico_sizes)
    print("Saved assets/app_icon_alert.ico (8 multi-res mipmaps)")

    # Also update Windows Runner resource icon so the compiled .exe and taskbar get the custom icon
    normal_2k.save('windows/runner/resources/app_icon.ico', format='ICO', sizes=ico_sizes)
    print("Saved windows/runner/resources/app_icon.ico")

if __name__ == '__main__':
    main()
