# Illustrations CarAudit365 (vectorielles, faites maison).
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'illustrations')
os.makedirs(OUT,exist_ok=True)
INK='#1F2430'; Y='#FFD428'; Y2='#F5B400'; G='#9AA3B2'; L='#E9ECF2'; W='#FFFFFF'

def svg(name, body, bg=('#FFF7D1','#FFE680')):
    op='.06' if bg[0].startswith('#2') else '.35'
    s=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="200" height="200">
<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg[0]}"/><stop offset="1" stop-color="{bg[1]}"/></linearGradient></defs>
<rect width="200" height="200" rx="36" fill="url(#bg)"/>
<circle cx="160" cy="40" r="46" fill="#FFFFFF" opacity="{op}"/>
<ellipse cx="100" cy="172" rx="70" ry="8" fill="{INK}" opacity=".10"/>
{body}
</svg>'''
    open(f'{OUT}/{name}.svg','w').write(s)

def wheel(cx,cy,r=14):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{INK}"/><circle cx="{cx}" cy="{cy}" r="{r*.55}" fill="{G}"/><circle cx="{cx}" cy="{cy}" r="{r*.2}" fill="{INK}"/>'

def car_side(x=0,y=0,s=1,body=Y,glass='#BFE3F5',kind='hatch'):
    # voiture vue de profil, ~160 de long, sol à y=150
    shapes={
     'hatch':'M22 128 L26 104 Q30 96 42 94 L62 92 L84 72 Q90 67 100 67 L132 67 Q142 67 148 76 L160 94 Q176 97 178 108 L178 128 Z',
     'sedan':'M14 128 L16 108 Q20 98 34 96 L56 94 L78 74 Q84 69 94 69 L126 69 Q134 69 140 75 L156 94 L176 96 Q186 98 186 110 L186 128 Z',
     'suv':'M18 130 L18 98 Q20 88 32 86 L52 84 L66 62 Q70 56 80 56 L148 56 Q156 56 160 64 L170 84 Q182 88 182 100 L182 130 Z',
     'pickup':'M14 130 L14 104 Q16 96 26 94 L48 92 L62 66 Q66 60 74 60 L104 60 Q110 60 110 68 L110 94 L186 94 L186 130 Z',
     'van':'M16 130 L16 70 Q16 54 32 54 L140 54 Q150 54 156 64 L176 92 Q184 96 184 108 L184 130 Z',
     'coupe':'M16 128 L18 110 Q22 100 36 98 L66 94 L92 76 Q98 72 108 72 L128 72 Q138 72 146 80 L162 96 Q184 100 184 112 L184 128 Z',
    }
    win={
     'hatch':'<path d="M68 92 L88 74 Q92 71 98 71 L112 71 L112 92 Z" fill="{g}"/><path d="M118 71 L130 71 Q138 71 142 78 L152 92 L118 92 Z" fill="{g}"/>',
     'sedan':'<path d="M62 94 L82 77 Q86 73 92 73 L108 73 L108 94 Z" fill="{g}"/><path d="M114 73 L124 73 Q131 73 135 78 L148 94 L114 94 Z" fill="{g}"/>',
     'suv':'<path d="M58 84 L70 64 Q73 60 80 60 L104 60 L104 84 Z" fill="{g}"/><path d="M110 60 L136 60 L136 84 L110 84 Z" fill="{g}"/><path d="M142 60 L146 60 Q152 60 155 66 L164 84 L142 84 Z" fill="{g}"/>',
     'pickup':'<path d="M54 92 L66 68 Q69 64 76 64 L104 64 L104 92 Z" fill="{g}"/>',
     'van':'<path d="M134 60 L142 60 Q148 60 152 66 L168 90 L134 90 Z" fill="{g}"/><rect x="28" y="62" width="96" height="26" rx="4" fill="{g}" opacity=".6"/>',
     'coupe':'<path d="M74 94 L96 79 Q100 76 108 76 L118 76 L118 94 Z" fill="{g}"/><path d="M124 76 L128 76 Q136 76 141 82 L152 94 L124 94 Z" fill="{g}"/>',
    }
    wx={'hatch':(52,150),'sedan':(48,152),'suv':(50,150),'pickup':(46,154),'van':(46,152),'coupe':(50,152)}[kind]
    b=f'<g transform="translate({x} {y}) scale({s})">'
    b+=f'<path d="{shapes[kind]}" fill="{body}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
    b+=win[kind].format(g=glass)
    b+=f'<rect x="{wx[1]+12}" y="104" width="10" height="5" rx="2" fill="#FFFFFF"/><rect x="18" y="106" width="8" height="5" rx="2" fill="#E0463A"/>'
    b+=f'<path d="M30 116 L172 116" stroke="{INK}" stroke-width="2" opacity=".25"/>'
    b+=wheel(wx[0],128,15)+wheel(wx[1],128,15)+'</g>'
    return b

def wrench(x,y,rot=0,s=1,c=G):
    return f'<g transform="translate({x} {y}) rotate({rot}) scale({s})"><rect x="-5" y="-4" width="56" height="10" rx="5" fill="{c}" stroke="{INK}" stroke-width="2.5"/><path d="M50 -12 a14 14 0 1 1 0 26 l0 -8 l8 0 l0 -10 l-8 0 Z" fill="{c}" stroke="{INK}" stroke-width="2.5"/></g>'

def bubble(cx,cy,r,c=W):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{c}" stroke="{INK}" stroke-width="3"/>'

# ---------- catégories
svg('cat_oil', f'''
<rect x="36" y="96" width="88" height="62" rx="10" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="46" y="80" width="68" height="20" rx="6" fill="{L}" stroke="{INK}" stroke-width="3"/>
<rect x="54" y="108" width="18" height="40" rx="4" fill="{INK}" opacity=".25"/><rect x="88" y="108" width="18" height="40" rx="4" fill="{INK}" opacity=".25"/>
<circle cx="80" cy="74" r="7" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<g transform="rotate(-28 140 70)"><path d="M118 52 L162 52 Q168 52 168 58 L168 96 Q168 102 162 102 L118 102 Q112 102 112 96 L112 58 Q112 52 118 52 Z" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<rect x="132" y="38" width="16" height="16" rx="3" fill="{INK}"/><rect x="122" y="66" width="36" height="20" rx="3" fill="{W}"/><text x="140" y="81" font-family="Arial" font-weight="bold" font-size="12" text-anchor="middle" fill="{INK}">5W40</text></g>
<path d="M98 66 Q92 76 96 84 Q100 90 104 84 Q108 76 98 66 Z" fill="#C98B12" stroke="{INK}" stroke-width="2.5"/>
''')
svg('cat_filters', f'''
<rect x="52" y="58" width="56" height="96" rx="12" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<rect x="52" y="58" width="56" height="16" rx="8" fill="{INK}"/><rect x="52" y="138" width="56" height="16" rx="8" fill="{INK}"/>
{''.join(f'<path d="M{60+i*8} 78 L{60+i*8} 134" stroke="{INK}" stroke-width="2" opacity=".5"/>' for i in range(6))}
<rect x="116" y="88" width="56" height="62" rx="6" fill="{W}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M{122+i*9} 94 l4 50" stroke="{G}" stroke-width="3"/>' for i in range(5))}
''')
svg('cat_brakes', f'''
<circle cx="96" cy="104" r="54" fill="{L}" stroke="{INK}" stroke-width="3"/>
<circle cx="96" cy="104" r="22" fill="{G}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<circle cx="{96+13*__import__("math").cos(a*1.2566)}" cy="{104+13*__import__("math").sin(a*1.2566)}" r="3.5" fill="{INK}"/>' for a in range(5))}
{''.join(f'<circle cx="{96+38*__import__("math").cos(a*0.524)}" cy="{104+38*__import__("math").sin(a*0.524)}" r="3" fill="{G}"/>' for a in range(12))}
<path d="M138 62 Q166 80 166 112 Q166 140 140 154 L128 140 Q146 128 146 106 Q146 86 126 74 Z" fill="#E0463A" stroke="{INK}" stroke-width="3"/>
<text x="150" y="112" font-family="Arial" font-weight="bold" font-size="11" fill="{W}" text-anchor="middle" transform="rotate(80 150 108)">CA365</text>
''')
svg('cat_tires', f'''
<circle cx="100" cy="102" r="60" fill="{INK}"/>
{''.join(f'<rect x="96" y="40" width="8" height="12" rx="2" fill="#3A4150" transform="rotate({a*20} 100 102)"/>' for a in range(18))}
<circle cx="100" cy="102" r="36" fill="{G}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M100 102 L100 70" stroke="{L}" stroke-width="8" stroke-linecap="round" transform="rotate({a*72} 100 102)"/>' for a in range(5))}
<circle cx="100" cy="102" r="9" fill="{Y}" stroke="{INK}" stroke-width="3"/>
''')
svg('cat_timing', f'''
<circle cx="68" cy="76" r="28" fill="{G}" stroke="{INK}" stroke-width="3"/><circle cx="68" cy="76" r="8" fill="{INK}"/>
<circle cx="138" cy="76" r="28" fill="{G}" stroke="{INK}" stroke-width="3"/><circle cx="138" cy="76" r="8" fill="{INK}"/>
<circle cx="100" cy="140" r="18" fill="{L}" stroke="{INK}" stroke-width="3"/><circle cx="100" cy="140" r="6" fill="{INK}"/>
<path d="M40 76 A28 28 0 0 1 96 72 L118 52 A28 28 0 0 1 166 80 L118 142 A18 18 0 0 1 82 142 Z" fill="none" stroke="{Y2}" stroke-width="8" stroke-linejoin="round"/>
<path d="M40 76 A28 28 0 0 1 96 72 L118 52 A28 28 0 0 1 166 80 L118 142 A18 18 0 0 1 82 142 Z" fill="none" stroke="{INK}" stroke-width="2" stroke-dasharray="3 5"/>
''')
svg('cat_engine', f'''
<rect x="44" y="74" width="104" height="70" rx="10" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="58" y="56" width="76" height="22" rx="6" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<rect x="20" y="92" width="26" height="30" rx="5" fill="{L}" stroke="{INK}" stroke-width="3"/>
<rect x="146" y="88" width="28" height="12" rx="4" fill="{L}" stroke="{INK}" stroke-width="3"/>
<rect x="146" y="114" width="28" height="12" rx="4" fill="{L}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<circle cx="{70+i*18}" cy="67" r="4" fill="{INK}"/>' for i in range(4))}
<path d="M60 96 h72 M60 110 h72 M60 124 h72" stroke="{INK}" stroke-width="3" opacity=".35"/>
''')
svg('cat_cooling', f'''
<rect x="34" y="60" width="116" height="84" rx="8" fill="{L}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M{44+i*10} 68 L{44+i*10} 136" stroke="{G}" stroke-width="4"/>' for i in range(11))}
<path d="M156 52 Q170 74 156 92 Q142 74 156 52 Z" fill="#3BA3E0" stroke="{INK}" stroke-width="3"/>
<path d="M170 100 Q180 116 170 128 Q160 116 170 100 Z" fill="#3BA3E0" stroke="{INK}" stroke-width="3"/>
<rect x="84" y="44" width="16" height="18" rx="4" fill="{Y}" stroke="{INK}" stroke-width="3"/>
''', bg=('#E3F3FF','#B9DFFA'))
svg('cat_transmission', f'''
<rect x="84" y="96" width="32" height="58" rx="8" fill="{G}" stroke="{INK}" stroke-width="3"/>
<path d="M100 96 L100 60" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>
<circle cx="100" cy="54" r="20" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<text x="100" y="60" font-family="Arial" font-weight="bold" font-size="16" text-anchor="middle" fill="{INK}">1-6</text>
<path d="M40 70 v60 M40 100 h34 M160 70 v60 M126 100 h34 M60 70 v30 M140 100 v30" stroke="{INK}" stroke-width="5" stroke-linecap="round" opacity=".55"/>
''')
svg('cat_suspension', f'''
<rect x="88" y="34" width="24" height="40" rx="6" fill="{G}" stroke="{INK}" stroke-width="3"/>
<path d="M76 78 L124 86 L76 96 L124 104 L76 114 L124 122 L76 132 L124 140" fill="none" stroke="#E0463A" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="94" y="70" width="12" height="90" rx="4" fill="{INK}" opacity=".85"/>
<rect x="70" y="150" width="60" height="12" rx="5" fill="{Y}" stroke="{INK}" stroke-width="3"/>
''')
svg('cat_battery', f'''
<rect x="40" y="70" width="120" height="82" rx="10" fill="{INK}"/>
<rect x="40" y="70" width="120" height="22" rx="10" fill="#3A4150"/>
<rect x="56" y="56" width="20" height="16" rx="3" fill="#E0463A" stroke="{INK}" stroke-width="3"/>
<rect x="124" y="56" width="20" height="16" rx="3" fill="{G}" stroke="{INK}" stroke-width="3"/>
<path d="M104 100 L88 124 L102 124 L94 146 L116 116 L102 116 L110 100 Z" fill="{Y}" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>
<text x="66" y="88" font-family="Arial" font-weight="bold" font-size="14" fill="{W}" text-anchor="middle">+</text><text x="134" y="88" font-family="Arial" font-weight="bold" font-size="14" fill="{W}" text-anchor="middle">−</text>
''')
svg('cat_aircon', f'''
<g stroke="#3BA3E0" stroke-width="7" stroke-linecap="round">
{''.join(f'<path d="M100 104 L100 52 M100 66 L88 56 M100 66 L112 56" transform="rotate({a*60} 100 104)"/>' for a in range(6))}</g>
<circle cx="100" cy="104" r="12" fill="{W}" stroke="{INK}" stroke-width="3"/>
<path d="M30 160 Q50 150 70 160 T110 160 T150 160" fill="none" stroke="{INK}" stroke-width="3" opacity=".3"/>
''', bg=('#E3F3FF','#B9DFFA'))
svg('cat_electrical', f'''
<path d="M64 60 Q64 120 100 120 Q136 120 136 60" fill="none" stroke="{INK}" stroke-width="6"/>
<rect x="52" y="38" width="24" height="26" rx="4" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="124" y="38" width="24" height="26" rx="4" fill="{G}" stroke="{INK}" stroke-width="3"/>
<path d="M100 120 L100 150" stroke="{INK}" stroke-width="6"/>
<circle cx="100" cy="150" r="12" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<path d="M150 90 L138 110 L150 110 L142 130" fill="none" stroke="{Y2}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>
''')
svg('cat_body', car_side(10,10,0.9,body='#6C7A8C',kind='hatch')+f'''
<g transform="rotate(-35 150 60)"><rect x="140" y="20" width="20" height="56" rx="6" fill="{Y}" stroke="{INK}" stroke-width="3"/><rect x="144" y="74" width="12" height="26" rx="3" fill="{G}" stroke="{INK}" stroke-width="3"/><path d="M146 100 l8 0 l-4 12 Z" fill="{INK}"/></g>
<path d="M120 88 q14 -4 18 6" stroke="{W}" stroke-width="4" fill="none" stroke-linecap="round"/>
''')
svg('cat_diagnostic', f'''
<rect x="36" y="50" width="128" height="92" rx="12" fill="{INK}"/>
<rect x="46" y="60" width="108" height="64" rx="6" fill="#0E3B2E"/>
<path d="M50 96 L74 96 L82 76 L92 116 L102 86 L110 96 L150 96" fill="none" stroke="#3EE08F" stroke-width="4" stroke-linejoin="round"/>
<rect x="84" y="142" width="32" height="12" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="64" y="152" width="72" height="10" rx="4" fill="{Y}" stroke="{INK}" stroke-width="3"/>
''')
svg('cat_service', f'''
<rect x="40" y="56" width="120" height="96" rx="12" fill="{W}" stroke="{INK}" stroke-width="3"/>
<rect x="40" y="56" width="120" height="24" rx="12" fill="{Y}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<rect x="54" y="{92+i*18}" width="12" height="12" rx="3" fill="#16A34A"/><path d="M57 {98+i*18} l3 3 l5 -6" stroke="{W}" stroke-width="2.5" fill="none"/><rect x="74" y="{95+i*18}" width="{70-i*10}" height="6" rx="3" fill="{G}"/>' for i in range(3))}
'''+wrench(120,140,-40,0.9))
svg('cat_inspection', f'''
<rect x="50" y="40" width="100" height="124" rx="10" fill="{W}" stroke="{INK}" stroke-width="3"/>
<rect x="76" y="32" width="48" height="18" rx="6" fill="{G}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M64 {72+i*22} l5 5 l9 -10" stroke="#16A34A" stroke-width="4" fill="none" stroke-linecap="round"/><rect x="86" y="{68+i*22}" width="50" height="7" rx="3" fill="{G}"/>' for i in range(4))}
<circle cx="146" cy="146" r="22" fill="#16A34A" stroke="{INK}" stroke-width="3"/><path d="M135 146 l8 8 l14 -16" stroke="{W}" stroke-width="5" fill="none" stroke-linecap="round"/>
''')
svg('cat_repair', car_side(6,0,0.92,body=Y,kind='sedan')+f'''
<rect x="18" y="150" width="164" height="8" rx="4" fill="{G}" stroke="{INK}" stroke-width="2.5"/>
'''+wrench(118,40,30,0.9,c=L))
svg('cat_accident', car_side(-4,52,0.6,body='#E0463A',kind='hatch')+car_side(86,52,0.6,body='#3BA3E0',kind='sedan')+f'''
<path d="M94 80 l6 14 l12 -8 l-4 14 l14 2 l-12 8 l8 12 l-14 -4 l-2 14 l-8 -12 l-10 8 l2 -14 l-12 -2 l12 -8 l-6 -12 l12 4 Z" fill="{Y}" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>
''', bg=('#FFE9E6','#FFC2BA'))
svg('cat_theft', car_side(10,14,0.9,body='#6C7A8C',kind='suv')+f'''
<circle cx="150" cy="50" r="28" fill="#E0463A" stroke="{INK}" stroke-width="3"/>
<rect x="138" y="44" width="24" height="18" rx="3" fill="{W}"/><path d="M142 44 v-6 a8 8 0 0 1 16 0 v6" stroke="{W}" stroke-width="4" fill="none"/>
''', bg=('#FFE9E6','#FFC2BA'))
svg('cat_other', f'''
{wrench(40,70,20,1.1)}
<g transform="rotate(-30 120 110)"><rect x="112" y="60" width="16" height="70" rx="4" fill="{Y}" stroke="{INK}" stroke-width="3"/><rect x="116" y="126" width="8" height="34" fill="{G}" stroke="{INK}" stroke-width="2.5"/></g>
<circle cx="150" cy="150" r="10" fill="{G}" stroke="{INK}" stroke-width="3"/><circle cx="62" cy="146" r="7" fill="{G}" stroke="{INK}" stroke-width="3"/>
''')
# ---------- catégories ajoutées
import math as _m
svg('cat_clutch', f"""
<circle cx="100" cy="102" r="56" fill="{G}" stroke="{INK}" stroke-width="3"/>
<circle cx="100" cy="102" r="40" fill="{L}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M100 102 L{100+38*_m.cos(a*_m.pi/3):.1f} {102+38*_m.sin(a*_m.pi/3):.1f}" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>' for a in range(6))}
<circle cx="100" cy="102" r="14" fill="{Y}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<circle cx="{100+48*_m.cos(a*_m.pi/4):.1f}" cy="{102+48*_m.sin(a*_m.pi/4):.1f}" r="3" fill="{INK}"/>' for a in range(8))}
""")
svg('cat_exhaust', f"""
<path d="M24 120 L96 120 Q104 120 108 114 L118 100 L170 100" fill="none" stroke="{G}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M24 120 L96 120 Q104 120 108 114 L118 100 L170 100" fill="none" stroke="{INK}" stroke-width="2.5" stroke-dasharray="1 0" opacity=".0"/>
<rect x="58" y="104" width="44" height="32" rx="14" fill="{L}" stroke="{INK}" stroke-width="3"/>
<rect x="150" y="90" width="30" height="20" rx="6" fill="{INK}"/>
{''.join(f'<circle cx="{c[0]}" cy="{c[1]}" r="{c[2]}" fill="#C9CED8" stroke="{INK}" stroke-width="2.5"/>' for c in [(184,74,10),(168,56,8),(186,42,6)])}
""")
svg('cat_steering', f"""
<circle cx="100" cy="100" r="58" fill="none" stroke="{INK}" stroke-width="14"/>
<circle cx="100" cy="100" r="58" fill="none" stroke="{G}" stroke-width="8"/>
<path d="M44 96 Q100 76 156 96 L132 116 L68 116 Z" fill="{G}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
<path d="M88 116 L94 156 L106 156 L112 116 Z" fill="{G}" stroke="{INK}" stroke-width="3"/>
<circle cx="100" cy="104" r="14" fill="{Y}" stroke="{INK}" stroke-width="3"/>
""")
svg('cat_ignition', f"""
<g transform="rotate(20 100 100)">
<rect x="88" y="30" width="24" height="26" rx="4" fill="{L}" stroke="{INK}" stroke-width="3"/>
<rect x="82" y="56" width="36" height="54" rx="8" fill="{W}" stroke="{INK}" stroke-width="3"/>
<path d="M86 70 h28 M86 82 h28 M86 94 h28" stroke="{G}" stroke-width="3"/>
<rect x="84" y="110" width="32" height="14" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="92" y="124" width="16" height="26" fill="{G}" stroke="{INK}" stroke-width="3"/>
<path d="M100 150 v10 h10" stroke="{INK}" stroke-width="4" fill="none"/></g>
<path d="M142 150 l10 -16 l-8 0 l10 -18" stroke="{Y2}" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M150 170 l14 -8 M158 176 l16 0" stroke="{Y2}" stroke-width="4" stroke-linecap="round"/>
""")
svg('cat_fuel', f"""
<rect x="40" y="96" width="90" height="56" rx="10" fill="{G}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<rect x="{52+i*20}" y="60" width="12" height="40" rx="4" fill="{Y}" stroke="{INK}" stroke-width="3"/><path d="M{58+i*20} 60 v-10" stroke="{INK}" stroke-width="4"/>' for i in range(4))}
<path d="M130 120 h20 q12 0 12 12 v20" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>
<path d="M162 158 q-8 12 0 16 q8 -4 0 -16 Z" fill="#C98B12" stroke="{INK}" stroke-width="2.5"/>
""")
svg('cat_lpg', f"""
<rect x="34" y="70" width="132" height="66" rx="33" fill="#16A34A" stroke="{INK}" stroke-width="3"/>
<rect x="34" y="70" width="132" height="20" rx="10" fill="{W}" opacity=".25"/>
<rect x="88" y="52" width="24" height="20" rx="4" fill="{G}" stroke="{INK}" stroke-width="3"/>
<circle cx="100" cy="48" r="8" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<text x="100" y="114" font-family="Arial" font-weight="bold" font-size="22" text-anchor="middle" fill="{W}">GPL</text>
<rect x="50" y="136" width="16" height="18" fill="{INK}"/><rect x="134" y="136" width="16" height="18" fill="{INK}"/>
""", bg=('#E4F8EC','#B6EBCB'))
svg('cat_lighting', f"""
<path d="M60 60 Q120 56 132 100 Q120 144 60 140 Z" fill="{W}" stroke="{INK}" stroke-width="3"/>
<path d="M60 60 L60 140" stroke="{INK}" stroke-width="3"/>
<circle cx="92" cy="100" r="16" fill="{Y}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M142 {72+i*18} l34 {-6+i*4}" stroke="{Y2}" stroke-width="6" stroke-linecap="round"/>' for i in range(4))}
""")
svg('cat_glass', f"""
<path d="M36 140 L56 66 Q60 56 72 56 L128 56 Q140 56 144 66 L164 140 Z" fill="#BFE3F5" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
<path d="M70 70 L60 110" stroke="{W}" stroke-width="6" stroke-linecap="round" opacity=".8"/>
<path d="M112 84 l10 14 l-14 6 l12 12 l-10 12" stroke="{INK}" stroke-width="2.5" fill="none" stroke-linejoin="round"/>
<circle cx="112" cy="84" r="5" fill="{INK}"/>
<rect x="30" y="140" width="140" height="10" rx="5" fill="{INK}"/>
""", bg=('#E3F3FF','#B9DFFA'))
svg('cat_wipers', f"""
<path d="M30 150 A80 80 0 0 1 170 150 Z" fill="#BFE3F5" stroke="{INK}" stroke-width="3"/>
<path d="M60 150 L120 74" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>
<path d="M96 104 L136 54" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>
<circle cx="60" cy="150" r="7" fill="{Y}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<path d="M{x} {y} q-5 8 0 11 q5 -3 0 -11 Z" fill="#3BA3E0"/>' for x,y in [(150,100),(132,126),(80,96),(156,130)])}
""", bg=('#E3F3FF','#B9DFFA'))
svg('cat_interior', f"""
<path d="M74 40 Q64 40 64 52 L64 112 Q64 120 72 120 L118 120 Q126 120 126 112 L126 52 Q126 40 116 40 Z" fill="{INK}" stroke="{INK}" stroke-width="3"/>
<rect x="76" y="50" width="38" height="58" rx="8" fill="#3A4150"/>
<path d="M56 120 L140 120 Q152 120 152 132 L152 140 Q152 148 144 148 L56 148 Q48 148 48 140 L48 132 Q48 120 56 120 Z" fill="{INK}"/>
<rect x="84" y="24" width="22" height="18" rx="6" fill="#3A4150" stroke="{INK}" stroke-width="3"/>
<path d="M90 148 L84 166 M110 148 L116 166" stroke="{G}" stroke-width="6" stroke-linecap="round"/>
<path d="M80 60 v40 M95 60 v40 M110 60 v40" stroke="{Y}" stroke-width="2" opacity=".6"/>
""")
svg('cat_fluids', f"""
<path d="M40 150 L40 92 Q40 80 52 80 L66 80 L66 66 L82 66 L82 80 L92 80 Q104 80 104 92 L104 150 Z" fill="#3BA3E0" stroke="{INK}" stroke-width="3"/>
<rect x="48" y="104" width="48" height="26" rx="4" fill="{W}"/>
<path d="M112 150 L112 100 Q112 90 122 90 L132 90 L132 76 L148 76 L148 90 L156 90 Q166 90 166 100 L166 150 Z" fill="#E0463A" stroke="{INK}" stroke-width="3"/>
<rect x="118" y="110" width="42" height="22" rx="4" fill="{W}"/>
<path d="M60 112 h24 M60 120 h16 M124 118 h30 M124 125 h18" stroke="{G}" stroke-width="3"/>
""", bg=('#E3F3FF','#B9DFFA'))
svg('cat_recall', f"""
<path d="M44 86 L44 118 L70 118 L118 146 L118 58 L70 86 Z" fill="{Y}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
<path d="M60 118 L68 152 L84 152 L80 122" fill="{G}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
<path d="M134 84 q14 18 0 36 M146 72 q26 30 0 60" stroke="{INK}" stroke-width="5" fill="none" stroke-linecap="round"/>
<circle cx="150" cy="46" r="16" fill="#E0463A" stroke="{INK}" stroke-width="3"/><text x="150" y="53" font-family="Arial" font-weight="bold" font-size="20" text-anchor="middle" fill="{W}">!</text>
""")

# ---------- dépenses
svg('exp_fuel', f'''
<rect x="50" y="52" width="72" height="104" rx="10" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<rect x="62" y="64" width="48" height="30" rx="4" fill="{W}" stroke="{INK}" stroke-width="3"/>
<text x="86" y="85" font-family="Arial" font-weight="bold" font-size="13" text-anchor="middle" fill="{INK}">45 L</text>
<rect x="40" y="150" width="92" height="12" rx="4" fill="{INK}"/>
<path d="M122 80 h16 q10 0 10 10 v40 q0 8 8 8 q8 0 8 -8 v-46 l-12 -14" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
''')
svg('exp_insurance', f'''
<path d="M100 36 L152 56 L152 98 Q152 140 100 166 Q48 140 48 98 L48 56 Z" fill="#16A34A" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
<path d="M100 50 L140 66 L140 98 Q140 130 100 152 Z" fill="{W}" opacity=".25"/>
'''+car_side(58,62,0.42,body=Y,kind='hatch')+f'''
<path d="M80 136 l12 10 l26 -24" stroke="{W}" stroke-width="7" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
''', bg=('#E4F8EC','#B6EBCB'))
svg('exp_toll', f'''
<rect x="30" y="60" width="40" height="96" rx="6" fill="{G}" stroke="{INK}" stroke-width="3"/>
<rect x="38" y="72" width="24" height="18" rx="3" fill="#BFE3F5" stroke="{INK}" stroke-width="2.5"/>
<rect x="66" y="84" width="110" height="14" rx="7" fill="{W}" stroke="{INK}" stroke-width="3"/>
{''.join(f'<rect x="{80+i*24}" y="84" width="12" height="14" fill="#E0463A"/>' for i in range(4))}
<circle cx="140" cy="136" r="20" fill="{Y}" stroke="{INK}" stroke-width="3"/><text x="140" y="142" font-family="Arial" font-weight="bold" font-size="14" text-anchor="middle" fill="{INK}">DA</text>
''')
svg('exp_washing', car_side(10,20,0.9,body='#3BA3E0',kind='hatch')+f'''
{''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{W}" stroke="{INK}" stroke-width="2.5"/>' for x,y,r in [(40,50,12),(62,38,9),(150,46,14),(126,30,8),(170,72,7),(90,44,6)])}
''', bg=('#E3F3FF','#B9DFFA'))
svg('exp_tax', f'''
<rect x="40" y="56" width="120" height="90" rx="12" fill="{W}" stroke="{INK}" stroke-width="3"/>
<circle cx="100" cy="100" r="30" fill="{Y}" stroke="{INK}" stroke-width="3"/>
<text x="100" y="108" font-family="Arial" font-weight="bold" font-size="20" text-anchor="middle" fill="{INK}">2026</text>
<rect x="52" y="128" width="40" height="6" rx="3" fill="{G}"/><rect x="108" y="128" width="40" height="6" rx="3" fill="{G}"/>
''')
svg('exp_other', f'''
<rect x="44" y="64" width="112" height="78" rx="12" fill="{INK}"/>
<rect x="44" y="80" width="112" height="14" fill="{Y}"/>
<rect x="58" y="112" width="40" height="8" rx="4" fill="{G}"/><circle cx="132" cy="120" r="10" fill="#E0463A" opacity=".9"/><circle cx="144" cy="120" r="10" fill="{Y2}" opacity=".9"/>
''')
# ---------- voitures variées
cars=[('car_citadine','hatch','#E0463A',('#FFF1EE','#FFD2CB')),('car_berline','sedan','#2E3A4D',('#EEF1F6','#CDD5E2')),
      ('car_suv','suv','#FFFFFF',('#E3F3FF','#B9DFFA')),('car_pickup','pickup','#7A8B5A',('#F2F5E8','#D8E2BF')),
      ('car_utilitaire','van','#FFFFFF',('#FFF7D1','#FFE680')),('car_coupe','coupe',Y,('#2E3440','#1B1F27')),
      ('car_gris','hatch','#8A939E',('#F1F2F4','#D5D9DF')),('car_bleu','sedan','#2F6FD6',('#E6EEFF','#BFD2FF'))]
for n,k,c,bg in cars: svg(n, car_side(0,10,1,body=c,kind=k), bg=bg)
print(len(os.listdir(OUT)))
