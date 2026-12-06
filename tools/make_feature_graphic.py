import os
import math
from PIL import Image, ImageDraw, ImageFont

def make_gradient(width, height, c1, c2, horizontal=False):
    base = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    for i in range(width if horizontal else height):
        ratio = i / float((width if horizontal else height) - 1)
        r = int(c1[0] * (1 - ratio) + c2[0] * ratio)
        g = int(c1[1] * (1 - ratio) + c2[1] * ratio)
        b = int(c1[2] * (1 - ratio) + c2[2] * ratio)
        a = int(c1[3] * (1 - ratio) + c2[3] * ratio) if len(c1) > 3 else 255
        line = Image.new('RGBA', (1, height) if horizontal else (width, 1), (r, g, b, a))
        base.paste(line, (i, 0) if horizontal else (0, i))
    return base

def create_feature_graphic_1024x500():
    w, h = 1024, 500
    # Deep navy background matching app dark theme
    c1 = (10, 15, 30, 255)    # #0A0F1E
    c2 = (17, 34, 64, 255)    # #112240
    im = make_gradient(w, h, c1, c2, horizontal=True)
    draw = ImageDraw.Draw(im)
    
    # Decorative subtle glowing ambient circle in background
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.ellipse([700, 100, 1150, 550], fill=(30, 64, 175, 70))
    glow_draw.ellipse([650, 50, 950, 350], fill=(59, 130, 246, 50))
    im = Image.alpha_composite(im, glow)
    draw = ImageDraw.Draw(im)
    
    # Sound-wave motif on the right side
    wave_cx = 780
    wave_cy = 250
    bars = [60, 110, 170, 260, 340, 240, 180, 290, 370, 270, 190, 120, 60]
    bar_spacing = 26
    start_x = wave_cx - (len(bars) * bar_spacing) // 2
    for i, b_h in enumerate(bars):
        bx = start_x + i * bar_spacing
        by1 = wave_cy - b_h // 2
        by2 = wave_cy + b_h // 2
        # Gradient bar color from cyan to royal blue
        ratio = i / float(len(bars) - 1)
        br = int(56 * (1 - ratio) + 96 * ratio)
        bg = int(189 * (1 - ratio) + 165 * ratio)
        bb = int(248 * (1 - ratio) + 250 * ratio)
        draw.line([bx, by1, bx, by2], fill=(br, bg, bb, 230), width=12)
        
    # Text fonts
    font_title_path = r'C:\Windows\Fonts\segoeuib.ttf'
    font_sub_path = r'C:\Windows\Fonts\segoeui.ttf'
    
    if os.path.exists(font_title_path):
        title_font = ImageFont.truetype(font_title_path, 68)
    else:
        title_font = ImageFont.load_default()
        
    if os.path.exists(font_sub_path):
        sub_font = ImageFont.truetype(font_sub_path, 34)
        tag_font = ImageFont.truetype(font_sub_path, 20)
    else:
        sub_font = ImageFont.load_default()
        tag_font = ImageFont.load_default()
    
    # Left side content
    text_x = 80
    
    # Title: Voice Studio AI
    draw.text((text_x, 150), "Voice Studio AI", font=title_font, fill=(255, 255, 255, 255))
    
    # Subtitle: Offline text to speech
    draw.text((text_x, 245), "Offline text to speech", font=sub_font, fill=(148, 163, 184, 255))
    
    # Feature pill highlights: '100% On-Device' and 'Natural Neural Voices' only
    pills = ["100% On-Device", "Natural Neural Voices"]
    px = text_x
    py = 325
    for pill in pills:
        bbox = tag_font.getbbox(pill)
        pw = bbox[2] - bbox[0] + 28
        draw.rounded_rectangle([px, py, px + pw, py + 36], radius=18, fill=(15, 23, 42, 220), outline=(59, 130, 246, 90), width=1)
        draw.text((px + 14, py + 8), pill, font=tag_font, fill=(203, 213, 225, 255))
        px += pw + 14
        
    return im.convert('RGB')

def main():
    base_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_path = os.path.join(base_dir, 'store_assets', 'feature_graphic_1024x500.png')
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    
    fg = create_feature_graphic_1024x500()
    fg.save(out_path, 'PNG')
    print(f"Generated: {out_path} - Size: {fg.size}")

if __name__ == '__main__':
    main()
