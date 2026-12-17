import os
from PIL import Image, ImageDraw

def create_icon():
    os.makedirs("assets/icon", exist_ok=True)
    size = 1024
    bg_color = (30, 94, 255, 255)  # #1E5EFF
    fg_color = (255, 255, 255, 255)

    img = Image.new("RGBA", (size, size), bg_color)
    draw = ImageDraw.Draw(img)

    # 굵은 'W' 폴리곤 좌표 (1024x1024 기준 중앙 정렬)
    points = [
        (210, 290),
        (315, 290),
        (395, 595),
        (475, 360),
        (549, 360),
        (629, 595),
        (709, 290),
        (814, 290),
        (680, 745),
        (585, 745),
        (512, 520),
        (439, 745),
        (344, 745),
    ]
    draw.polygon(points, fill=fg_color)
    img.save("assets/icon/app_icon.png", "PNG")
    print("Generated assets/icon/app_icon.png successfully.")

if __name__ == "__main__":
    create_icon()
