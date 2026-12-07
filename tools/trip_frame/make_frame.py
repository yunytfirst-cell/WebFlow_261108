# 사진에서 액자만 남기고 유리 구멍을 투명하게 뚫는다. 가장자리는 검정으로 어둡게.
import math, sys
from PIL import Image, ImageDraw, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')
# 유리 구멍 (원본 717x851 픽셀 기준)
L, R, CUT, BOT = 103, 581, 107, 766
# 좌우 대칭 (v1.16.1 사용자 지시 "우측 액자 스타일을 좌측과 동일하게, 대칭"):
# 사진은 오른쪽 테두리가 더 두껍고 밝다. 유리 가운데(L+R)/2 = 342를 기준으로
# 폭을 L+R(684)로 자르고, 왼쪽 절반을 거울처럼 뒤집어 오른쪽에 붙인다.
SYM_W = L + R
im = im.crop((0, 0, SYM_W, im.size[1]))
half = SYM_W // 2
im.paste(im.crop((0, 0, half, im.size[1])).transpose(Image.FLIP_LEFT_RIGHT), (SYM_W - half, 0))
W, H = im.size
TOP_R, TOP_CY = 320, 290      # 위쪽 곡선: 반지름, 세로 시작점
BOT_R, BOT_CY = 215, 551      # 아래쪽 곡선
GROW = 3                      # 구멍을 바깥으로 넓히는 픽셀 (사진 하늘 잔상 방지)
# 위 모서리 둥글게 (v1.16.10 사용자 지적 "위쪽 끝부분 테두리 폭이 뾰족"):
# 윗선(y=CUT)과 위쪽 큰 원호가 각지게 만나 테두리가 쐐기처럼 가늘어졌다.
# 반지름 FILLET 원을 윗선과 큰 원호 둘 다에 닿게 넣어 그 사이를 둥글게 잇는다.
FILLET = int(sys.argv[3]) if len(sys.argv) > 3 else 45
TOP = CUT - GROW                               # 구멍 윗선 (넓힌 만큼 위)
_bcx = TOP_R                                   # 큰 원 중심 x (L 기준 안쪽 거리)
_fcy = TOP + FILLET                            # 모서리 원 중심 y
_fcx = _bcx - math.sqrt((TOP_R - FILLET) ** 2 - (_fcy - TOP_CY) ** 2)
_ty = TOP_CY + (_fcy - TOP_CY) * TOP_R / (TOP_R - FILLET)   # 두 원이 닿는 점 y
def inset(y):
    if FILLET > 0 and y < _ty:
        d = y - _fcy; return _fcx - math.sqrt(max(FILLET**2 - d*d, 0))
    if y < TOP_CY:
        d = TOP_CY - y; return TOP_R - math.sqrt(max(TOP_R**2 - d*d, 0))
    if y > BOT_CY:
        d = y - BOT_CY; return BOT_R - math.sqrt(max(BOT_R**2 - d*d, 0))
    return 0
left = []; right = []
for y in range(TOP, BOT + 1):
    k = inset(y)
    if L + k > R - k: break
    left.append((L + k - GROW, y)); right.append((R - k + GROW, y))
poly = left + right[::-1]
hole = Image.new('L', (W, H), 0); ImageDraw.Draw(hole).polygon(poly, fill=255)
hole = hole.filter(ImageFilter.GaussianBlur(0.8))
# 바깥 벽: 사각형 모서리가 보이지 않게 창 테두리를 따라가는 둥근 모양으로 서서히 투명하게
# (v1.14.6 사용자 지시 "사각형 모서리부 라운드 그라데이션으로 처리해라 사각형 모형이 보인다")
OUTER_INSET_X, OUTER_INSET_Y = 0.035, 0.02   # × W, × H : 둥근 테두리 위치
OUTER_RADIUS = 0.45                           # × 짧은 변 : 모서리 라운드
OUTER_FADE = 0.06                             # × 짧은 변 : 흐림(가우시안 반지름)
outer = Image.new('L', (W, H), 0)
ox, oy = int(W * OUTER_INSET_X), int(H * OUTER_INSET_Y)
ImageDraw.Draw(outer).rounded_rectangle([ox, oy, W - 1 - ox, H - 1 - oy],
                                        radius=int(min(W, H) * OUTER_RADIUS), fill=255)
outer = outer.filter(ImageFilter.GaussianBlur(min(W, H) * OUTER_FADE))
alpha = Image.eval(hole, lambda v: 255 - v)
alpha = Image.composite(alpha, Image.new('L', (W, H), 0), outer)  # 구멍 × 둥근 페이드
# 둥근 페이드만으로는 이미지 끝에서 투명도가 0이 안 돼 흐린 사각형이 보였다(v1.14.6 실측).
# 그래서 이미지 끝 띠에서 0 → 1로 오르는 경사를 한 번 더 곱해, 끝은 반드시 완전 투명.
EDGE_BAND = 0.06                              # × 짧은 변
ramp = Image.new('L', (W, H), 255); rd = ImageDraw.Draw(ramp)
band = int(min(W, H) * EDGE_BAND)
for i in range(band):
    rd.rectangle([i, i, W - 1 - i, H - 1 - i], outline=int(255 * (i / band) ** 2))
alpha = Image.composite(alpha, Image.new('L', (W, H), 0), ramp)
out_im = im.convert('RGBA'); out_im.putalpha(alpha)
out_im.save(out, optimize=True)
print(W, H, 'hole rows', len(left))
