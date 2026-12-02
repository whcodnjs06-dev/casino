# 인쇄용 A4 PDF 생성: 룰렛판(지름 20mm), 바늘, 서보용 토끼 카드. 단위 = mm
# 사용: python3 make_print.py  -> print.html  (크롬에서 인쇄 또는 playwright로 PDF)
import math

def pt(a, r):
    t = math.radians(a - 90)
    return r * math.cos(t), r * math.sin(t)

def wheel(cx, cy, numbers_cw, label):
    R, HUB = 10.0, 4.8          # 판 반지름 10mm, 가운데 흰 허브 반지름 약 4.8mm
    cols = ['#5cc98a', '#ff8f8f', '#8fb8ff']
    o = [f'<g transform="translate({cx},{cy})">']
    for n in range(10):
        a0 = (n * 36 - 18) if numbers_cw else (-n * 36 - 18)
        x0, y0 = pt(a0, R); x1, y1 = pt(a0 + 36, R)
        col = cols[0] if n == 0 else (cols[1] if n % 2 else cols[2])
        o.append(f'<path d="M0,0 L{x0:.3f},{y0:.3f} A{R},{R} 0 0,1 {x1:.3f},{y1:.3f} Z" fill="{col}" stroke="#222" stroke-width="0.12"/>')
        ac = a0 + 18
        tx, ty = pt(ac, 7.45)
        ul = ' text-decoration="underline"' if n in (6, 9) else ''
        o.append(f'<text x="{tx:.3f}" y="{ty:.3f}" transform="rotate({ac:.1f},{tx:.3f},{ty:.3f})" font-size="3.4" '
                 f'font-weight="700" text-anchor="middle" dominant-baseline="central" class="num"{ul}>{n}</text>')
    o.append(f'<circle r="{R}" fill="none" stroke="#000" stroke-width="0.22"/>')
    o.append(f'<circle r="{HUB}" fill="#fff" stroke="#666" stroke-width="0.12" stroke-dasharray="0.5,0.4"/>')
    o.append('<path d="M-0.8,0 H0.8 M0,-0.8 V0.8" stroke="#000" stroke-width="0.1"/>')
    o.append(f'<text y="{R + 3.6}" font-size="2.4" text-anchor="middle">{label}</text></g>')
    return '\n'.join(o)

def pointer(x, y):
    return (f'<g transform="translate({x},{y})"><rect x="-2.5" y="-7" width="5" height="7" fill="#fff" stroke="#000" stroke-width="0.15"/>'
            f'<path d="M0,4 L-2.5,0 L2.5,0 Z" fill="#e11" stroke="#000" stroke-width="0.15"/>'
            f'<text y="-3" font-size="1.6" text-anchor="middle">풀칠</text></g>')

# ---- 토끼 딜러 (원작 캐릭터 아님, 직접 그린 그림). 상자 26 x 32 mm ----
BODY, EAR_IN, LINE = '#fffaf0', '#ffb7c8', '#4a3a3a'
def bunny_shapes():
    return ('<ellipse cx="8.2" cy="8.5" rx="3.1" ry="7.6" transform="rotate(-12,8.2,8.5)"/>'
            '<ellipse cx="17.8" cy="8.5" rx="3.1" ry="7.6" transform="rotate(12,17.8,8.5)"/>'
            '<ellipse cx="13" cy="21.5" rx="11" ry="9.8"/>')

def bunny(x, y, back=False):
    o = [f'<g transform="translate({x},{y})">']
    # 자르는 선(검정) + 흰 여백 1mm
    o.append(f'<g fill="#fff" stroke="#000" stroke-width="2.3" stroke-linejoin="round">{bunny_shapes()}</g>')
    o.append(f'<g fill="#fff" stroke="#fff" stroke-width="1.9" stroke-linejoin="round">{bunny_shapes()}</g>')
    o.append(f'<g fill="{BODY}" stroke="{LINE}" stroke-width="0.35">{bunny_shapes()}</g>')
    o.append(f'<ellipse cx="13" cy="21.5" rx="10.8" ry="9.6" fill="{BODY}"/>')   # 귀와 몸 경계선 지우기
    if not back:
        o.append(f'<ellipse cx="8.2" cy="9" rx="1.5" ry="5.6" transform="rotate(-12,8.2,9)" fill="{EAR_IN}"/>'
                 f'<ellipse cx="17.8" cy="9" rx="1.5" ry="5.6" transform="rotate(12,17.8,9)" fill="{EAR_IN}"/>')
        o.append('<ellipse cx="9.3" cy="19.6" rx="1.05" ry="1.35" fill="#2b1d1d"/><circle cx="9.6" cy="19.1" r="0.38" fill="#fff"/>'
                 '<ellipse cx="16.7" cy="19.6" rx="1.05" ry="1.35" fill="#2b1d1d"/><circle cx="17" cy="19.1" r="0.38" fill="#fff"/>')
        o.append('<ellipse cx="6.9" cy="22.3" rx="1.7" ry="0.95" fill="#ffb3c1" opacity="0.85"/>'
                 '<ellipse cx="19.1" cy="22.3" rx="1.7" ry="0.95" fill="#ffb3c1" opacity="0.85"/>')
        o.append(f'<path d="M12.2,21.3 Q12.6,22.2 13,21.5 Q13.4,22.2 13.8,21.3" fill="none" stroke="{LINE}" stroke-width="0.3" stroke-linecap="round"/>')
        # 딜러 나비넥타이
        o.append('<path d="M13,25.2 L10.4,24 L10.4,26.4 Z M13,25.2 L15.6,24 L15.6,26.4 Z" fill="#d62839" stroke="#7a1020" stroke-width="0.15"/>'
                 '<circle cx="13" cy="25.2" r="0.7" fill="#a01528"/>')
        # 두 손으로 든 칩
        o.append('<circle cx="13" cy="28.6" r="2.3" fill="#1d6fd6" stroke="#0b3f80" stroke-width="0.2"/>'
                 '<circle cx="13" cy="28.6" r="1.45" fill="none" stroke="#fff" stroke-width="0.35" stroke-dasharray="0.6,0.55"/>'
                 '<text x="13" y="28.65" font-size="1.4" font-weight="700" text-anchor="middle" dominant-baseline="central" fill="#fff" class="num">7</text>')
        o.append(f'<ellipse cx="10.4" cy="28.4" rx="1.3" ry="1.05" fill="{BODY}" stroke="{LINE}" stroke-width="0.25"/>'
                 f'<ellipse cx="15.6" cy="28.4" rx="1.3" ry="1.05" fill="{BODY}" stroke="{LINE}" stroke-width="0.25"/>')
    else:
        # 뒷모습: 동그란 꼬리, 나비넥타이 끈
        o.append('<path d="M3.2,24.3 Q13,26.6 22.8,24.3" fill="none" stroke="#d62839" stroke-width="0.7"/>')
        o.append(f'<circle cx="13" cy="28" r="2.2" fill="#fff" stroke="{LINE}" stroke-width="0.25"/>')
    o.append('</g>')
    return '\n'.join(o)

def l_tab(x, y):
    # 앞·뒤 토끼 사이에 끼우는 날개 12 x 24mm: 위 14mm는 토끼 사이에 풀칠, 아래 10mm는 접어서 서보 혼 위에 붙임
    return (f'<g transform="translate({x},{y})"><rect width="12" height="24" fill="#f2f2f2" stroke="#000" stroke-width="0.25"/>'
            f'<line x1="0" y1="14" x2="12" y2="14" stroke="#c00" stroke-width="0.25" stroke-dasharray="1,0.7"/>'
            f'<text x="6" y="7" font-size="1.9" text-anchor="middle">토끼 사이</text><text x="6" y="9.6" font-size="1.9" text-anchor="middle">풀칠</text>'
            f'<text x="6" y="19.6" font-size="1.9" text-anchor="middle">혼에 붙임</text></g>')

def frame_card(x, y):
    W, H = 25, 30
    return (f'<g transform="translate({x},{y})"><rect width="{W}" height="{H}" fill="#fff" stroke="#000" stroke-width="0.25"/>'
            f'<text x="{W/2}" y="{H/2-1}" font-size="2.3" text-anchor="middle">직접 고른 그림</text>'
            f'<text x="{W/2}" y="{H/2+2.5}" font-size="2.3" text-anchor="middle">25 x 30 mm</text></g>')

S = []
S.append('<text x="12" y="13" font-size="5.6" font-weight="700">21조 미니 카지노 · 보드에 붙이는 종이 (A4)</text>')
S.append('<text x="12" y="19.5" font-size="3.2">반드시 배율 100% / "실제 크기"로 인쇄. 인쇄 후 아래 눈금이 정확히 50mm인지 자로 확인하세요.</text>')
S.append('<g transform="translate(12,23)"><line x1="0" y1="2.5" x2="50" y2="2.5" stroke="#000" stroke-width="0.3"/>'
         + ''.join(f'<line x1="{i}" y1="{0 if i % 10 == 0 else 1.3}" x2="{i}" y2="2.5" stroke="#000" stroke-width="0.2"/>' for i in range(0, 51, 5))
         + '<text x="53" y="3" font-size="3">50 mm</text></g>')

# ① 룰렛판
S.append('<text x="12" y="38" font-size="4.3" font-weight="700">① 스텝모터 룰렛판 · 지름 20mm (보드 원판과 같은 크기)</text>')
S.append('<text x="12" y="43.5" font-size="2.9">한 칸 36° · 0번 칸 가운데가 12시. 가운데 점선 원(지름 9.6mm)은 보드의 흰 가운데 부분 크기예요.</text>')
S.append('<text x="12" y="47.8" font-size="2.9">가운데가 튀어나와 종이가 뜨면 점선을 따라 구멍을 내세요. 6과 9는 밑줄로 구분. 오려서 양면테이프로 붙이기.</text>')
S.append('<text x="12" y="55" font-size="3.4" font-weight="700">A. 판이 시계방향으로 돌 때</text>')
for i in range(5): S.append(wheel(24 + i * 26, 69, False, f'A-{i+1}'))
S.append('<text x="12" y="90" font-size="3.4" font-weight="700">B. 판이 반시계방향으로 돌 때</text>')
for i in range(5): S.append(wheel(24 + i * 26, 104, True, f'B-{i+1}'))
S.append('<text x="12" y="124" font-size="2.9">도는 방향 확인: DIP3 올리고 키 2 = 한 칸. 바늘은 판 바로 위(12시)에 흰 부분을 풀칠해 보드에 고정 →</text>')
for i in range(4): S.append(pointer(146 + i * 9, 131))

# ② 토끼 카드
S.append('<text x="12" y="146" font-size="4.3" font-weight="700">② 서보모터 토끼 딜러 (깃발 대신) · 높이 32mm</text>')
S.append('<text x="12" y="151.5" font-size="2.9">서보 혼은 보드 위에서 수평으로 돌아요. 카드를 혼 위에 세워 두면 이기면 토끼가 돌아서 인사해요.</text>')
S.append('<text x="12" y="155.8" font-size="2.9">폭 26mm라 돌 때 반지름 13mm만 쓰므로 옆 스텝모터(약 45mm 떨어짐)·LED에 닿지 않아요.</text>')
S.append('<text x="12" y="160.1" font-size="2.9">만드는 법: 앞·뒤 토끼를 검은 선대로 오림 → 날개 위쪽을 둘 사이에 끼워 풀칠 → 빨간 점선을 90° 접어 혼 위에 양면테이프.</text>')
labels = ['앞', '뒤', '날개']
for k in range(2):
    bx = 16 + k * 64
    S.append(bunny(bx, 166))
    S.append(bunny(bx + 30, 166, back=True))
    S.append(l_tab(bx + 9, 202))
    S.append(f'<text x="{bx+13}" y="164.6" font-size="2.2" text-anchor="middle">앞</text>'
             f'<text x="{bx+43}" y="164.6" font-size="2.2" text-anchor="middle">뒤</text>')
# 직접 고른 그림 틀
S.append('<text x="146" y="164.6" font-size="2.4">직접 고른 그림(예: 우사기)을 쓸 때</text>')
S.append(frame_card(146, 168)); S.append(frame_card(175, 168))
S.append('<text x="146" y="203" font-size="2.3">Word/PPT에서 그림을 너비 2.5cm,</text>'
         '<text x="146" y="206.3" font-size="2.3">높이 3cm로 맞춰 100% 인쇄 →</text>'
         '<text x="146" y="209.6" font-size="2.3">이 칸에 붙이고 같은 날개 사용</text>')

# 크기 근거
S.append('<text x="12" y="238" font-size="3.4" font-weight="700">크기 근거</text>')
notes = ['· 룰렛 원판: 직접 잰 반지름 10mm. 보드 사진 비율로 흰 가운데는 원판 지름의 약 48% → 9.6mm.',
         '· 서보: Hitec HS-322HD(몸통 폭 19.8mm). 원형 혼은 약 22~24mm라 날개 폭 12mm면 혼 안에 들어가요.',
         '· 토끼 26 x 32mm, 종이 2장 + 날개 정도면 서보가 충분히 돌릴 수 있는 무게예요.',
         '· 인쇄가 실제 크기와 다르면 판이 원판보다 커지거나 작아지니, 50mm 눈금을 꼭 먼저 확인하세요.']
for i, t in enumerate(notes): S.append(f'<text x="12" y="{244 + i * 5}" font-size="2.9">{t}</text>')

html = f'''<!doctype html><html><head><meta charset="utf-8"><title>룰렛판 인쇄</title>
<style>@page{{size:A4;margin:0}} html,body{{margin:0;background:#fff}}
text{{font-family:"WenQuanYi Zen Hei","Malgun Gothic",sans-serif;fill:#111}} .num{{font-family:"DejaVu Sans",Arial,sans-serif}}</style></head>
<body><svg xmlns="http://www.w3.org/2000/svg" width="210mm" height="297mm" viewBox="0 0 210 297">{"".join(S)}</svg></body></html>'''
open('print.html', 'w', encoding='utf-8').write(html)
