# Trip 창문 액자 PNG 만들기 (v1.16.11, 사용자 선택 "사진 그대로(②)" + "모서리 4개 라운드 그라데이션").
# 사용: python tools/trip_frame/make_frame.py tools/trip_frame/reference.png assets/images/trip_window_frame.png
#
# 1. 사진을 그대로 쓴다(좌우 거울 없음). 유리 가운데(L+R)/2 = 342가 이미지 가운데가 되도록
#    폭만 L+R = 684로 자른다(오른쪽 벽 33px만 잘림, 테두리는 남음) → 화면 정중앙 규칙(v1.16.1) 유지.
# 2. 유리 구멍: 옆·아래는 사진 유리 곡선(수식), 위는 사진의 블라인드 아래 끝을 열마다 따라간다.
#    블라인드 끝의 밝은 테두리 선(1~2px)은 액자에 남긴다.
# 3. 입체감: 사진 유리 가장자리의 그늘(그 줄 하늘보다 어두운 만큼)을 반투명 검정으로 남겨 영상 위에 얹는다.
# 4. 바깥: 사각형 모서리가 보이지 않게 둥근 사각형으로 서서히 투명하게(벽은 보이게 얇게).
import math, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')

# 유리 구멍 (원본 사진 픽셀 기준) — lib/widgets/modes/trip_window.dart 상수와 같아야 한다
L, R, BOT = 103, 581, 766
TOP_R, TOP_CY = 320, 290      # 위쪽 곡선: 반지름, 곡선이 끝나는 세로 위치
BOT_R, BOT_CY = 215, 551      # 아래쪽 곡선
EDGE_SCAN = (95, 125)         # 블라인드 아래 끝을 찾는 세로 범위
EDGE_JUMP = 18                # 이만큼 밝아지면 블라인드 끝
EDGE_KEEP = 2                 # 끝의 밝은 테두리 선을 액자에 남길 픽셀
EDGE_SMOOTH = 15              # 열마다 찾은 끝을 고르게 (픽셀 폭)
SHADE_BAND = 50               # 유리 가장자리 그늘을 가져올 띠 폭
SHADE_GAIN, SHADE_MAX = 1.3, 0.85
SKY_MARGIN, SKY_PCT = 60, 80  # 그 줄 하늘 밝기 = 가장자리 60px 안쪽 밝기의 80번째 백분위

# 바깥 둥근 그라데이션 (× 짧은 변)
OUTER_INSET = 0.006           # 둥근 사각형 위치
OUTER_RADIUS = 0.14           # 모서리 라운드
OUTER_FADE = 0.02             # 흐림(가우시안 반지름)
EDGE_BAND = 0.03              # 이미지 끝 띠: 끝은 반드시 완전 투명

SYM_W = L + R
im = im.crop((0, 0, SYM_W, im.size[1]))
W, H = im.size
a = np.asarray(im).astype(float)
lum = a.mean(2)


def inset(y):
    if y < TOP_CY:
        d = TOP_CY - y; return TOP_R - math.sqrt(max(TOP_R ** 2 - d * d, 0))
    if y > BOT_CY:
        d = y - BOT_CY; return BOT_R - math.sqrt(max(BOT_R ** 2 - d * d, 0))
    return 0


# 블라인드 아래 끝 (열마다)
edge = np.full(W, float(EDGE_SCAN[0]))
for x in range(L, R + 1):
    col = lum[EDGE_SCAN[0]:EDGE_SCAN[1], x]
    edge[x] = EDGE_SCAN[0] + int(np.argmax(np.diff(col) > EDGE_JUMP)) + EDGE_KEEP
pad = EDGE_SMOOTH // 2
edge = np.convolve(np.pad(edge, pad, mode='edge'), np.ones(EDGE_SMOOTH) / EDGE_SMOOTH, 'valid')

mask = np.zeros((H, W))
for y in range(0, BOT + 1):
    k = inset(y)
    x0, x1 = int(L + k), int(R - k)
    for x in range(x0, x1 + 1):
        if y >= edge[x]:
            mask[y, x] = 1
hole = np.asarray(Image.fromarray((mask * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))) / 255.0

# 사진 유리 가장자리 그늘
def sky(y):
    k = inset(y)
    lo, hi = int(L + k) + SKY_MARGIN, int(R - k) - SKY_MARGIN
    return np.percentile(lum[y, lo:hi] if hi - lo > 20 else lum[y, L:R], SKY_PCT)
ref = np.array([sky(y) for y in range(H)])
shade = np.clip(1 - lum / np.maximum(ref[:, None], 1), 0, 1)
band = np.clip(1 - ndimage.distance_transform_edt(mask) / SHADE_BAND, 0, 1)
shade_alpha = np.clip(shade * SHADE_GAIN, 0, SHADE_MAX) * band * mask

alpha = (1 - hole) + hole * shade_alpha
rgb = a * (1 - hole[..., None])          # 유리 쪽은 검정 그늘만

# 바깥 둥근 그라데이션
from PIL import ImageDraw
m = min(W, H)
outer = Image.new('L', (W, H), 0)
o = int(m * OUTER_INSET)
ImageDraw.Draw(outer).rounded_rectangle([o, o, W - 1 - o, H - 1 - o], radius=int(m * OUTER_RADIUS), fill=255)
outer = np.asarray(outer.filter(ImageFilter.GaussianBlur(m * OUTER_FADE))) / 255.0
band_px = int(m * EDGE_BAND)
yy, xx = np.mgrid[0:H, 0:W]
d_edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy))
ramp = np.clip(d_edge / band_px, 0, 1) ** 2
alpha = alpha * outer * ramp

Image.fromarray(np.dstack([rgb, alpha * 255]).clip(0, 255).astype('uint8'), 'RGBA').save(out, optimize=True)
print(W, H, 'glass top', round(edge[L:R + 1].min(), 1), '~', round(edge[L:R + 1].max(), 1))
