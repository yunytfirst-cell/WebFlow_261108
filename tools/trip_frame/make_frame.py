# 사진에서 액자만 남기고 유리 구멍을 투명하게 뚫는다. 가장자리는 검정으로 어둡게.
import math, sys
from PIL import Image, ImageDraw, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB'); W, H = im.size
# 유리 구멍 (원본 717x851 픽셀 기준)
L, R, CUT, BOT = 103, 581, 107, 766
TOP_R, TOP_CY = 320, 290      # 위쪽 곡선: 반지름, 세로 시작점
BOT_R, BOT_CY = 215, 551      # 아래쪽 곡선
GROW = 3                      # 구멍을 바깥으로 넓히는 픽셀 (사진 하늘 잔상 방지)
def inset(y):
    if y < TOP_CY:
        d = TOP_CY - y; return TOP_R - math.sqrt(max(TOP_R**2 - d*d, 0))
    if y > BOT_CY:
        d = y - BOT_CY; return BOT_R - math.sqrt(max(BOT_R**2 - d*d, 0))
    return 0
left = []; right = []
for y in range(CUT, BOT + 1):
    k = inset(y)
    if L + k > R - k: break
    left.append((L + k - GROW, y)); right.append((R - k + GROW, y))
poly = [(left[0][0], CUT - GROW)] + left + right[::-1] + [(right[0][0], CUT - GROW)]
hole = Image.new('L', (W, H), 0); ImageDraw.Draw(hole).polygon(poly, fill=255)
hole = hole.filter(ImageFilter.GaussianBlur(0.8))
alpha = Image.eval(hole, lambda v: 255 - v)
# 가장자리 검정 처리: 바깥 띠에서 검정으로
fade = Image.new('L', (W, H), 0); fd = ImageDraw.Draw(fade)
band = int(min(W, H) * 0.12)  # 가장자리 검정 띠 (짧은 변의 12%)
for i in range(band):
    v = int(255 * (i / band) ** 1.5)
    fd.rectangle([i, i, W - 1 - i, H - 1 - i], outline=v)
fd.rectangle([band, band, W - 1 - band, H - 1 - band], fill=255)
black = Image.new('RGB', (W, H), (0, 0, 0))
rgb = Image.composite(im, black, fade)
out_im = rgb.convert('RGBA'); out_im.putalpha(alpha)
out_im.save(out, optimize=True)
print(W, H, 'hole rows', len(left))
