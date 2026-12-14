# Trip 액자 3종 만들기 (v1.19.0): Runway(GPT Image 2.6)로 만든 그림(유리 = 초록 #00FF00) → 유리만 투명하게 뚫은 PNG.
# 사용: python tools/trip_frame/cut_frames.py  → assets/images/trip_frame_{train,submarine,cockpit}.png
# 출력하는 glass 수치(폭 대비 비율)를 lib/widgets/modes/trip_frame.dart 에 옮긴다.
import os
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'images')
OUT_W = {'submarine': 1000, 'train': 1200, 'cockpit': 1400}
FADE = {'submarine': .03, 'train': .05, 'cockpit': .06}     # 바깥 → 배경으로 옅어지는 폭(폭 대비)
SHADE, SHADE_BAND = .5, .035                                # 유리 안쪽 가장자리 그늘(입체감)


def cut(name):
    im = np.asarray(Image.open(os.path.join(HERE, f'src_{name}.png')).convert('RGB')).astype(float)
    key = im[..., 1] - im[..., [0, 2]].max(-1)
    if name != 'cockpit':                                   # 창틀만 남기고 바깥 벽을 자른다 (구멍 기준)
        ys, xs = np.where(key > 128); cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
        gw, gh = np.ptp(xs), np.ptp(ys)
        if name == 'submarine':
            hw = hh = min(cy, im.shape[0] - cy, gw * .74)
        else:
            hw, hh = min(cx, im.shape[1] - cx, gw * .61), min(cy, im.shape[0] - cy, gh * .84)
        im = im[int(cy - hh):int(cy + hh), int(cx - hw):int(cx + hw)]
    else:                                                   # 조종석: 옆창은 조금만 남겨 앞창을 크게
        im = im[:, int(im.shape[1] * .085):int(im.shape[1] * .915)]
    w = OUT_W[name]; h = round(im.shape[0] * w / im.shape[1])
    im = np.asarray(Image.fromarray(im.astype('uint8')).resize((w, h), Image.LANCZOS)).astype(float)
    other = im[..., [0, 2]].max(-1); key = im[..., 1] - other
    lab, n = ndimage.label(key > 60)                        # 큰 초록(유리)만 뚫는다 — 계기판 초록 불빛은 남김
    big = np.isin(lab, 1 + np.where(ndimage.sum(lab > 0, lab, range(1, n + 1)) > .004 * w * h)[0])
    near = ndimage.binary_dilation(big, iterations=4); key = np.where(near, key, 0)
    glass = np.clip((key - 25) / 130, 0, 1)
    glass[ndimage.binary_erosion(key > 90, iterations=3)] = 1
    rgb = im.copy(); rgb[..., 1] = np.where(near, np.minimum(im[..., 1], other), im[..., 1])  # 초록 물 빼기
    solid = glass > .5
    inner = np.clip(1 - ndimage.distance_transform_edt(solid) / (SHADE_BAND * w), 0, 1) ** 2 * SHADE
    yy, xx = np.mgrid[0:h, 0:w]
    if name == 'submarine':
        edge = w / 2 - np.hypot(xx - w / 2 + .5, yy - h / 2 + .5)
    else:                                                    # 둥근 사각형 바깥 끝까지 거리
        r = .08 * w; qx = np.abs(xx - w / 2 + .5) - w / 2 + r; qy = np.abs(yy - h / 2 + .5) - h / 2 + r
        edge = r - np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - np.minimum(np.maximum(qx, qy), 0)
    fade = np.clip(edge / (FADE[name] * w), 0, 1) ** 1.6
    ys, xs = np.where(solid)
    alpha = (1 - glass) + glass * inner
    if name == 'cockpit':                                    # 옆창이 그림 끝까지 → 옆은 검정으로, 위아래만 투명하게
        rgb *= fade[..., None]; alpha = 1 - (1 - alpha) * fade
        out = (yy < ys.min() - 6) | (yy > ys.max() + 6); alpha = np.where(out, alpha * fade, alpha)
    else:
        alpha = alpha * fade
    rgb = rgb * (1 - glass)[..., None]
    Image.fromarray(np.dstack([rgb, alpha * 255]).clip(0, 255).astype('uint8'), 'RGBA').save(
        os.path.join(OUT, f'trip_frame_{name}.png'), optimize=True)
    mid = np.where(solid[(ys.min() + ys.max()) // 2])[0]
    # 모서리 반지름: 윗줄의 가로 길이로 잰다
    top = np.where(solid[ys.min() + 2])[0]
    print(name, (w, h), 'glass l,t,r,b', xs.min(), ys.min(), xs.max(), ys.max(), 'top row', top.min(), top.max(), 'mid', mid.min(), mid.max())


for n in OUT_W:
    cut(n)
