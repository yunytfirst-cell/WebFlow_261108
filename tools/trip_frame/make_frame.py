# Trip 창문 액자 PNG 만들기 (v1.16.12, 사용자 지시 "image/airframe.png 파일 그대로 적용").
# 사용: python tools/trip_frame/make_frame.py tools/trip_frame/airframe.png assets/images/trip_window_frame.png
#
# airframe.png = 사용자가 원본 사진(reference.png, 717x851)을 1.078배로 키우고 바깥을 둥근 창 모양으로
# 오려 낸 이미지(753x916, 바깥 투명). 맞춰 본 결과: airframe(x, y) = reference(x / S, (y + 1) / S).
# 1. 파일 픽셀과 둥근 바깥 모양(알파)을 그대로 쓴다. 바깥 흐림 처리 없음.
# 2. 유리(하늘 사진)만 투명하게 뚫는다. 옆·아래는 사진 유리 곡선(수식), 위는 블라인드 아래에서 곧은 선
#    (사용자 지시 "블라인드 끝을 따라 자르지 말 것" — 파일의 블라인드·테두리 픽셀을 건드리지 않는다).
# 3. 입체감: 유리 가장자리의 그늘(그 줄 하늘보다 어두운 만큼)을 반투명 검정으로 남긴다.
# 4. 유리 가운데가 이미지 가운데보다 8px 왼쪽이라 왼쪽에 투명 여백 PAD_LEFT를 붙여 정중앙을 맞춘다.
# 수치는 lib/widgets/modes/trip_window.dart 상수와 같아야 한다.
import math, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')

S, SHIFT_Y = 1.078, -1        # reference 픽셀 → airframe 픽셀: x*S, y*S + SHIFT_Y
PAD_LEFT = 16                 # 왼쪽 투명 여백 (유리 가운데 = 이미지 가운데)
# 유리 구멍 (reference 픽셀 기준 — 예전과 같은 값)
L0, R0, BOT0 = 103, 581, 766
TOP0 = 110                    # 곧은 윗선: 사진 블라인드 아래 끝(103~110) 중 가장 아래
TOP_R0, TOP_CY0 = 320, 290
BOT_R0, BOT_CY0 = 215, 551
SHADE_BAND0 = 50              # 그늘을 가져올 가장자리 띠 폭
SHADE_GAIN, SHADE_MAX = 1.3, 0.85
SKY_MARGIN0, SKY_PCT = 60, 80

L, R = L0 * S, R0 * S
TOP, BOT = TOP0 * S + SHIFT_Y, BOT0 * S + SHIFT_Y
TOP_R, TOP_CY = TOP_R0 * S, TOP_CY0 * S + SHIFT_Y
BOT_R, BOT_CY = BOT_R0 * S, BOT_CY0 * S + SHIFT_Y

a = np.asarray(im).astype(float)
H, W = a.shape[:2]
lum = a[..., :3].mean(2)


def inset(y):
    if y < TOP_CY:
        d = TOP_CY - y; return TOP_R - math.sqrt(max(TOP_R ** 2 - d * d, 0))
    if y > BOT_CY:
        d = y - BOT_CY; return BOT_R - math.sqrt(max(BOT_R ** 2 - d * d, 0))
    return 0


mask = np.zeros((H, W))
for y in range(math.ceil(TOP), int(BOT) + 1):
    k = inset(y)
    x0, x1 = math.ceil(L + k), int(R - k)
    if x0 <= x1:
        mask[y, x0:x1 + 1] = 1
hole = np.asarray(Image.fromarray((mask * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))) / 255.0


def sky(y):
    k = inset(y)
    lo, hi = int(L + k + SKY_MARGIN0 * S), int(R - k - SKY_MARGIN0 * S)
    return np.percentile(lum[y, lo:hi] if hi - lo > 20 else lum[y, int(L):int(R)], SKY_PCT)


ref = np.array([sky(y) for y in range(H)])
shade = np.clip(1 - lum / np.maximum(ref[:, None], 1), 0, 1)
band = np.clip(1 - ndimage.distance_transform_edt(mask) / (SHADE_BAND0 * S), 0, 1)
shade_alpha = np.clip(shade * SHADE_GAIN, 0, SHADE_MAX) * band * mask

src_alpha = a[..., 3] / 255.0
alpha = src_alpha * ((1 - hole) + hole * shade_alpha)
rgb = a[..., :3] * (1 - hole[..., None])     # 유리 쪽은 검정 그늘만

frame = np.zeros((H, W + PAD_LEFT, 4))
frame[:, PAD_LEFT:, :3] = rgb
frame[:, PAD_LEFT:, 3] = alpha * 255
Image.fromarray(frame.clip(0, 255).astype('uint8'), 'RGBA').save(out, optimize=True)
print(W + PAD_LEFT, H, 'glass center', (L + R) / 2 + PAD_LEFT, 'image center', (W + PAD_LEFT) / 2)
