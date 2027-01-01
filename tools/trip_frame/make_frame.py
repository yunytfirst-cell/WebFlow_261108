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
# 수치는 lib/client/modes/trip_window.dart 상수(그림 크기는 lib/common/trip_look.dart)와 같아야 한다.
import math, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')

S, SHIFT_Y = 1.078, -1        # reference 픽셀 → airframe 픽셀: x*S, y*S + SHIFT_Y
PAD_LEFT = 15                 # 왼쪽 투명 여백 (유리 가운데 = 이미지 가운데, v1.16.13 L·R 재측정으로 16 → 15)
# 유리 구멍 (reference 픽셀 기준 — 예전과 같은 값)
# v1.16.13 자체 점검: 103·581은 실제 유리보다 왼쪽 3px·오른쪽 2px 넓어 흰 테두리 반사광을 뚫었다 → 하늘 경계를 재서 107·578
L0, R0, BOT0 = 107, 578, 766
TOP0 = 110                    # 곧은 윗선: 사진 블라인드 아래 끝(103~110) 중 가장 아래
TOP_R0, TOP_CY0 = 320, 290
BOT_R0, BOT_CY0 = 215, 551
# 안쪽 그늘(입체감). v1.16.14 사용자 지적 "가장자리 얼룩": 예전엔 사진 밝기에서 그늘을 가져와(그 줄 하늘보다
# 어두운 만큼) 아래쪽 구름 무늬까지 검은 얼룩으로 찍혔다 → 사진과 무관하게 가장자리에서 고르게 옅어지는 그늘만 쓴다.
SHADE_BAND0 = 40              # 가장자리 그늘 폭 (reference 픽셀)
SHADE_MAX = 0.45              # 가장자리 바로 안쪽 그늘 진하기
SHADE_POW = 2.0               # 안쪽으로 옅어지는 곡선 (클수록 가장자리에만)
TOP_SHADE_H0 = 28             # 블라인드 바로 아래 그늘 높이
TOP_SHADE_MAX = 0.5
# 바깥 검정 그라데이션 (v1.16.15 사용자 지시 "외곽 부위 검정색 그라데이션 더 많이", 선택 "벽 전체"):
# 파일의 둥근 바깥 끝에서 안쪽으로 OUTER_FADE0(reference 픽셀)까지 투명(= 배경 검정) → 원래 색.
OUTER_FADE0 = 65              # 벽 폭 전체 (바깥 테두리 밝은 선은 바깥 끝에서 약 36~48px 안쪽 × 1.078)
OUTER_FADE_POW = 1.6          # 클수록 바깥쪽이 더 오래 어둡다
# v1.16.13 사용자 지적(위 모서리 뾰족한 선) → 원인: 위쪽 원(TOP_R0 320)이 실제 유리(하늘 둥근 모양)보다 훨씬 넓어
# 창문 회색 안쪽 벽까지 뚫리고, 원과 곧은 윗선이 각지게 만났다. 그래서 위쪽은 사진의 하늘 경계를 줄마다 잰다:
# 가운데 하늘 색에서 바깥으로 걸어가며 색 차이가 SKY_TOL을 넘는 곳 = 유리 끝. 수식 원보다 안쪽일 때만 쓴다.
SKY_TOL = 40                  # 하늘 색과 다르다고 보는 색 거리
SKY_MEASURE_TO0 = 320         # 이 높이(reference 픽셀)까지만 잰다 (아래는 구름이라 수식 원)
SKY_SMOOTH = 9                # 잰 경계를 세로로 고르게 (중앙값 창)
SKY_FIT_DEG = 4               # 잰 경계를 이 차수 곡선으로 맞춰 계단(반사광에서 잘못 잰 줄)을 없앤다
SKY_BLEND0 = 60               # 잰 구간 끝 이만큼(reference 픽셀)에서 수식 원으로 서서히 넘어간다

L, R = L0 * S, R0 * S
TOP, BOT = TOP0 * S + SHIFT_Y, BOT0 * S + SHIFT_Y
TOP_R, TOP_CY = TOP_R0 * S, TOP_CY0 * S + SHIFT_Y
BOT_R, BOT_CY = BOT_R0 * S, BOT_CY0 * S + SHIFT_Y

a = np.asarray(im).astype(float)
H, W = a.shape[:2]


def inset(y):
    if y < TOP_CY:
        d = TOP_CY - y; return TOP_R - math.sqrt(max(TOP_R ** 2 - d * d, 0))
    if y > BOT_CY:
        d = y - BOT_CY; return BOT_R - math.sqrt(max(BOT_R ** 2 - d * d, 0))
    return 0


cx = int((L + R) / 2)
y_meas = int(SKY_MEASURE_TO0 * S + SHIFT_Y)
meas = {}
for y in range(math.ceil(TOP), y_meas + 1):
    c = a[y, cx - 20:cx + 20, :3].mean(0)
    def walk(step):
        x = cx
        while 0 < x < W - 1 and np.linalg.norm(a[y, x, :3] - c) <= SKY_TOL:
            x += step
        return x
    meas[y] = (walk(-1), walk(1))
ys = sorted(meas)
ml = ndimage.median_filter(np.array([meas[y][0] for y in ys], float), SKY_SMOOTH, mode='nearest')
mr = ndimage.median_filter(np.array([meas[y][1] for y in ys], float), SKY_SMOOTH, mode='nearest')
# 계단 없애기 (v1.16.13 자체 점검: y≈194 왼쪽 반사광에서 6px, 잰 구간 끝에서 3px 계단)
yv = np.array(ys, float)
ml = np.polyval(np.polyfit(yv, ml, SKY_FIT_DEG), yv)
mr = np.polyval(np.polyfit(yv, mr, SKY_FIT_DEG), yv)
blend = SKY_BLEND0 * S
w = np.clip((y_meas - yv) / blend, 0, 1)          # 1 = 잰 값, 0 = 수식 원
fl = np.array([L + inset(y) for y in ys]); fr = np.array([R - inset(y) for y in ys])
raw_l = np.array([meas[y][0] for y in ys]); raw_r = np.array([meas[y][1] for y in ys])
# 곡선이 잰 경계보다 바깥으로 나가지 않게(하늘 밖을 뚫지 않게)
ml = np.maximum(ml, raw_l); mr = np.minimum(mr, raw_r)
ml = w * np.maximum(ml, fl) + (1 - w) * fl
mr = w * np.minimum(mr, fr) + (1 - w) * fr
meas = {y: (l, r) for y, l, r in zip(ys, ml, mr)}

mask = np.zeros((H, W))
for y in range(math.ceil(TOP), int(BOT) + 1):
    k = inset(y)
    x0, x1 = math.ceil(L + k), int(R - k)
    if y in meas:
        x0, x1 = max(x0, math.ceil(meas[y][0])), min(x1, int(meas[y][1]))
    if x0 <= x1:
        mask[y, x0:x1 + 1] = 1
hole = np.asarray(Image.fromarray((mask * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))) / 255.0
if len(sys.argv) > 3:  # 점검용: 구멍 모양만 따로 저장 (python make_frame.py src out mask.png)
    Image.fromarray((mask * 255).astype('uint8')).save(sys.argv[3])


band = np.clip(1 - ndimage.distance_transform_edt(mask) / (SHADE_BAND0 * S), 0, 1)
yy = np.arange(H)[:, None]
top_band = np.clip(1 - (yy - TOP) / (TOP_SHADE_H0 * S), 0, 1)
shade_alpha = np.maximum(SHADE_MAX * band ** SHADE_POW, TOP_SHADE_MAX * top_band ** SHADE_POW) * mask

src_alpha = a[..., 3] / 255.0
# 파일의 둥근 모양이 이미지 끝에 닿아 있어 이미지 끝도 바깥으로 센다(1px 투명 테두리를 두르고 거리 계산)
inside = ndimage.distance_transform_edt(np.pad(src_alpha > 0.5, 1))[1:-1, 1:-1]
src_alpha = src_alpha * np.clip(inside / (OUTER_FADE0 * S), 0, 1) ** OUTER_FADE_POW
alpha = src_alpha * ((1 - hole) + hole * shade_alpha)
rgb = a[..., :3] * (1 - hole[..., None])     # 유리 쪽은 검정 그늘만

frame = np.zeros((H, W + PAD_LEFT, 4))
frame[:, PAD_LEFT:, :3] = rgb
frame[:, PAD_LEFT:, 3] = alpha * 255
Image.fromarray(frame.clip(0, 255).astype('uint8'), 'RGBA').save(out, optimize=True)
print(W + PAD_LEFT, H, 'glass center', (L + R) / 2 + PAD_LEFT, 'image center', (W + PAD_LEFT) / 2)
