"""Flat figures in Material Expressive style: rounded shapes, two tones
per colour (light on the left, shadow on the right) and a background shape that
frames them. They replace the clay figures.

The SCPs follow their wiki files (see CREDITS.md); the rest are the game's
own creatures and follow their archive text.
"""
import itertools
import math
def blob(cx,cy,r,lobes,depth,rot=0):
    d=''
    for i in range(0,361,3):
        a=math.radians(i); rr=r+depth*math.cos(lobes*(a+math.radians(rot)))
        d+=('L' if i else 'M')+'%.1f %.1f'%(cx+rr*math.cos(a),cy+rr*math.sin(a))
    return d+'Z'
def gem(cx,cy,r):
    pts=[(cx,cy-r),(cx+r*.95,cy-r*.25),(cx+r*.6,cy+r*.9),(cx-r*.6,cy+r*.9),(cx-r*.95,cy-r*.25)]
    return 'M'+' L'.join('%.1f %.1f'%p for p in pts)+'Z'

ink = '#1a1110'


def eyes(x1, x2, y, r=5, c=ink):
    return f'<g class="blink"><circle cx="{x1}" cy="{y}" r="{r}" fill="{c}"></circle><circle cx="{x2}" cy="{y}" r="{r}" fill="{c}"></circle></g>'


FIG={
'agent':(f'<path d="{blob(120,130,104,9,5)}" fill="#5c1a15" class="morph"></path>',
 f'''<g class="bob"><rect x="96" y="232" width="20" height="40" rx="10" fill="#141a30"></rect><rect x="124" y="232" width="20" height="40" rx="10" fill="#141a30"></rect>
<rect x="76" y="132" width="88" height="116" rx="44" fill="#2f3f6e"></rect><path d="M120 132 L120 248 L132 248 A44 44 0 0 0 164 204 L164 176 A44 44 0 0 0 132 132 Z" fill="#243258"></path>
<rect x="88" y="176" width="26" height="20" rx="8" fill="#1c2646"></rect><rect x="126" y="176" width="26" height="20" rx="8" fill="#1c2646"></rect>
<rect x="56" y="140" width="24" height="76" rx="12" fill="#2f3f6e"></rect><rect x="160" y="140" width="24" height="76" rx="12" fill="#243258"></rect>
<rect x="166" y="190" width="14" height="70" rx="7" fill="#45456b" transform="rotate(-24 173 210)"></rect>
<circle cx="120" cy="92" r="44" fill="#2f3f6e"></circle><path d="M76 92 A44 44 0 0 1 164 92 L164 80 A44 44 0 0 0 76 80 Z" fill="#141a30"></path>
<rect x="84" y="88" width="72" height="34" rx="17" fill="#141a30"></rect><circle cx="104" cy="105" r="11" fill="#5ee3f0" class="glow"></circle><circle cx="136" cy="105" r="11" fill="#5ee3f0" class="glow"></circle>
<path d="M120 154 L132 176 L108 176 Z" fill="none" stroke="#ffdad5" stroke-width="4" stroke-linejoin="round"></path></g>'''),
'inv':(f'<path d="{blob(120,130,100,4,16,45)}" fill="#1f3a57" class="morph"></path>',
 f'''<g class="bob"><rect x="98" y="236" width="18" height="36" rx="9" fill="#2b2f4a"></rect><rect x="124" y="236" width="18" height="36" rx="9" fill="#2b2f4a"></rect>
<path d="M74 250 L74 176 A46 46 0 0 1 166 176 L166 250 Z" fill="#f1eff8"></path><path d="M120 130 A46 46 0 0 1 166 176 L166 250 L120 250 Z" fill="#cfcbe3"></path>
<path d="M104 134 L120 176 L136 134" fill="#2f5479"></path><rect x="132" y="186" width="20" height="26" rx="6" fill="#a3c9ff"></rect>
<rect x="56" y="150" width="22" height="70" rx="11" fill="#f1eff8"></rect><rect x="162" y="150" width="22" height="70" rx="11" fill="#cfcbe3"></rect>
<rect x="40" y="176" width="44" height="58" rx="12" fill="#c9a26b" transform="rotate(-8 62 205)"></rect><rect x="48" y="186" width="28" height="38" rx="6" fill="#fff" transform="rotate(-8 62 205)"></rect>
<circle cx="120" cy="96" r="40" fill="#f1c6a0"></circle><path d="M80 92 A40 40 0 0 1 160 92 C150 76 90 76 80 92 Z" fill="#5a3b2a"></path><path d="M80 92 A40 40 0 0 1 120 56 L120 66 C100 66 86 76 80 92 Z" fill="#4a2f22"></path>
<circle cx="104" cy="100" r="12" fill="none" stroke="{ink}" stroke-width="4"></circle><circle cx="136" cy="100" r="12" fill="none" stroke="{ink}" stroke-width="4"></circle><path d="M116 100 L124 100" stroke="{ink}" stroke-width="4"></path>
{eyes(104,136,100,4)}<path d="M110 120 Q120 116 130 120" stroke="#b07f5e" stroke-width="3.5" fill="none" stroke-linecap="round"></path></g>'''),
'dclass':(f'<rect x="20" y="30" width="200" height="200" rx="64" fill="#21401f" class="morph"></rect>',
 f'''<g class="bob"><rect x="98" y="232" width="20" height="40" rx="10" fill="#c26a00"></rect><rect x="124" y="232" width="20" height="40" rx="10" fill="#c26a00"></rect>
<rect x="78" y="134" width="86" height="112" rx="43" fill="#ff9f1c"></rect><path d="M121 134 L132 134 A43 43 0 0 1 164 177 L164 203 A43 43 0 0 1 132 246 L121 246 Z" fill="#e08400"></path>
<rect x="98" y="160" width="46" height="22" rx="8" fill="#fff6dc"></rect><rect x="104" y="168" width="34" height="6" rx="3" fill="{ink}" opacity=".7"></rect>
<rect x="58" y="142" width="22" height="72" rx="11" fill="#ff9f1c"></rect><rect x="162" y="142" width="22" height="72" rx="11" fill="#e08400"></rect>
<circle cx="69" cy="218" r="11" fill="#b77a52"></circle><circle cx="173" cy="218" r="11" fill="#9c6440"></circle>
<circle cx="121" cy="96" r="40" fill="#b77a52"></circle><path d="M121 56 A40 40 0 0 1 121 136 A26 40 0 0 0 121 56 Z" fill="#9c6440"></path>
<path d="M98 84 L112 90 M144 84 L130 90" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path>{eyes(106,136,98,4.5)}
<path d="M108 120 Q121 112 134 120" stroke="{ink}" stroke-width="4" fill="none" stroke-linecap="round"></path><circle cx="144" cy="110" r="7" fill="#7a4aa8" opacity=".5"></circle></g>'''),
'tech':(f'<path d="{blob(120,130,104,12,5)}" fill="#3d2a5c" class="morph"></path>',
 f'''<g class="bob"><rect x="98" y="232" width="20" height="40" rx="10" fill="#2a3d1a"></rect><rect x="124" y="232" width="20" height="40" rx="10" fill="#2a3d1a"></rect>
<rect x="78" y="134" width="86" height="112" rx="43" fill="#5a7d3a"></rect><path d="M121 134 L132 134 A43 43 0 0 1 164 177 L164 203 A43 43 0 0 1 132 246 L121 246 Z" fill="#46632c"></path>
<rect x="78" y="178" width="86" height="10" fill="#d9f26b"></rect><rect x="84" y="208" width="74" height="12" rx="6" fill="#2a3d1a"></rect><rect x="90" y="214" width="18" height="22" rx="6" fill="#33491f"></rect><rect x="134" y="214" width="18" height="22" rx="6" fill="#33491f"></rect>
<rect x="58" y="142" width="22" height="72" rx="11" fill="#5a7d3a"></rect><rect x="162" y="142" width="22" height="72" rx="11" fill="#46632c"></rect>
<g class="wrench"><rect x="170" y="150" width="14" height="74" rx="7" fill="#a3aac2" transform="rotate(16 177 187)"></rect><circle cx="186" cy="146" r="16" fill="none" stroke="#a3aac2" stroke-width="10"></circle></g>
<circle cx="69" cy="218" r="11" fill="#3a3a3a"></circle><circle cx="121" cy="98" r="38" fill="#e0b08a"></circle>
<path d="M79 92 A42 40 0 0 1 163 92 Z" fill="#e8c349"></path><rect x="70" y="88" width="102" height="12" rx="6" fill="#c9a22e"></rect><circle cx="121" cy="66" r="8" fill="#fff6dc" class="glow"></circle>
{eyes(108,134,110,4.5)}<path d="M110 124 Q121 130 132 124" stroke="#8a5a3a" stroke-width="3.5" fill="none" stroke-linecap="round"></path></g>'''),
'173':(f'<rect x="20" y="30" width="200" height="200" rx="44" fill="#322827" class="morph"></rect>',
 f'''<g class="tp"><ellipse cx="120" cy="268" rx="70" ry="10" fill="#5a2f1e" opacity=".8"></ellipse>
<path d="M88 266 L94 160 L146 160 L152 266 Z" fill="#9c978b"></path><path d="M120 160 L146 160 L152 266 L120 266 Z" fill="#827d72"></path>
<rect x="72" y="118" width="96" height="74" rx="30" fill="#b3aea1"></rect><path d="M120 118 L138 118 A30 30 0 0 1 168 148 L168 162 A30 30 0 0 1 138 192 L120 192 Z" fill="#9c978b"></path>
<rect x="52" y="128" width="24" height="62" rx="12" fill="#b3aea1"></rect><rect x="164" y="128" width="24" height="62" rx="12" fill="#9c978b"></rect>
<ellipse cx="120" cy="84" rx="40" ry="44" fill="#c4bfb2"></ellipse><path d="M120 40 A40 44 0 0 1 120 128 A26 44 0 0 0 120 40 Z" fill="#a9a497"></path>
<path d="M92 78 C100 68 112 68 116 78 C108 84 98 84 92 78 Z" fill="#2fa04a"></path><path d="M124 78 C130 68 142 68 148 78 C140 84 130 84 124 78 Z" fill="#2fa04a"></path>
<path d="M98 104 C110 114 130 114 142 104 C134 118 106 118 98 104 Z" fill="#c8402e"></path>
<path d="M76 140 L58 132 M164 150 L184 142 M100 200 L88 212 M138 230 L154 238" stroke="#9a5530" stroke-width="5" stroke-linecap="round"></path></g>'''),
'049':(f'<path d="{blob(120,130,100,6,10)}" fill="#2b2240" class="morph"></path>',
 f'''<g class="bob"><path d="M64 270 C70 210 74 170 84 140 L156 140 C166 170 170 210 176 270 Z" fill="#3a2f5c"></path><path d="M120 140 L156 140 C166 170 170 210 176 270 L120 270 Z" fill="#2b2246"></path>
<path d="M84 140 C96 122 144 122 156 140 L160 170 L80 170 Z" fill="#4a3d74"></path>
<rect x="150" y="174" width="18" height="60" rx="9" fill="#2b2246" transform="rotate(-20 159 204)"></rect><circle cx="170" cy="230" r="10" fill="#16131f"></circle>
<g class="glint"><rect x="166" y="230" width="52" height="9" rx="4.5" fill="#cfe3e8" transform="rotate(-30 170 234)"></rect><rect x="196" y="227" width="20" height="4" rx="2" fill="#fff" transform="rotate(-30 170 234)"></rect></g>
<circle cx="116" cy="86" r="40" fill="#efe6d2"></circle><path d="M116 46 A40 40 0 0 1 116 126 A26 40 0 0 0 116 46 Z" fill="#d6c9aa"></path>
<path d="M112 104 C124 98 140 102 146 112 L190 168 C182 176 170 172 162 164 L112 122 Z" fill="#efe6d2"></path><path d="M132 106 L190 168 C182 176 170 172 162 164 L128 128 Z" fill="#d6c9aa"></path>
<circle cx="100" cy="82" r="13" fill="#141018"></circle><circle cx="134" cy="84" r="12" fill="#141018"></circle><circle cx="100" cy="82" r="13" fill="none" stroke="#b08a3a" stroke-width="4"></circle><circle cx="134" cy="84" r="12" fill="none" stroke="#9a7832" stroke-width="4"></circle>
<circle cx="96" cy="78" r="3.5" fill="#fff"></circle><circle cx="130" cy="80" r="3" fill="#fff"></circle></g>'''),
'096':(f'<path d="{blob(120,130,100,4,16,45)}" fill="#3d3231" class="morph"></path>',
 f'''<g class="pace"><rect x="104" y="196" width="12" height="76" rx="6" fill="#d9d4ce"></rect><rect x="124" y="196" width="12" height="76" rx="6" fill="#bdb6ae"></rect>
<rect x="96" y="112" width="48" height="96" rx="22" fill="#e6e1da"></rect><path d="M120 112 L122 112 A22 22 0 0 1 144 134 L144 186 A22 22 0 0 1 122 208 L120 208 Z" fill="#c9c2b9"></path>
<path d="M104 138 L136 138 M103 152 L137 152 M104 166 L136 166 M106 180 L134 180" stroke="#b3aba1" stroke-width="3" stroke-linecap="round"></path>
<path d="M98 122 C84 150 78 190 76 236" stroke="#d9d4ce" stroke-width="10" fill="none" stroke-linecap="round"></path><path d="M142 122 C156 150 162 190 164 236" stroke="#bdb6ae" stroke-width="10" fill="none" stroke-linecap="round"></path>
<path d="M76 236 L70 256 M76 236 L77 260 M76 236 L84 256 M164 236 L158 256 M164 236 L165 260 M164 236 L172 256" stroke="#cfc9c1" stroke-width="4" stroke-linecap="round"></path>
<ellipse cx="120" cy="80" rx="26" ry="34" fill="#ece8e2"></ellipse><path d="M120 46 A26 34 0 0 1 120 114 A16 34 0 0 0 120 46 Z" fill="#d2ccc4"></path></g>'''),
}

FIG.update({
'106':(f'<path d="{blob(120,130,100,9,5)}" fill="#22261c" class="morph"></path>',
 f'''<ellipse cx="120" cy="266" rx="84" ry="14" fill="#0c0d0a"></ellipse><ellipse cx="120" cy="266" rx="60" ry="8" fill="#050605"></ellipse>
<g class="ooze"><path d="M86 266 C84 250 90 244 92 236 L100 236 C100 248 96 256 98 266 Z" fill="#101210"></path></g>
<g class="sink"><rect x="100" y="206" width="18" height="60" rx="9" fill="#3b3a30"></rect><rect x="124" y="206" width="18" height="60" rx="9" fill="#2e2d25"></rect>
<path d="M80 214 C78 170 86 138 104 124 L146 124 C160 140 166 172 162 214 Z" fill="#4a4a3c"></path><path d="M124 124 L146 124 C160 140 166 172 162 214 L124 214 Z" fill="#3b3a30"></path>
<path d="M92 150 L100 160 M140 170 L150 176 M104 190 L112 196" stroke="#1a1a14" stroke-width="4" stroke-linecap="round"></path>
<path d="M84 130 C66 150 60 184 64 214" stroke="#4a4a3c" stroke-width="16" fill="none" stroke-linecap="round"></path><path d="M156 130 C172 150 178 184 174 210" stroke="#3b3a30" stroke-width="16" fill="none" stroke-linecap="round"></path>
<path d="M64 214 L60 236 M64 214 L68 238 M64 214 L74 232" stroke="#4a4a3c" stroke-width="5" stroke-linecap="round"></path>
<g class="drip"><circle cx="64" cy="244" r="4" fill="#0c0d0a"></circle><circle cx="174" cy="224" r="4" fill="#0c0d0a"></circle></g>
<ellipse cx="118" cy="98" rx="34" ry="38" fill="#57564a"></ellipse><path d="M118 60 A34 38 0 0 1 118 136 A22 38 0 0 0 118 60 Z" fill="#45443a"></path>
<path d="M96 92 C102 88 110 88 114 92 M122 92 C126 88 134 88 140 92" stroke="#1a1a14" stroke-width="4" fill="none" stroke-linecap="round"></path>
<path d="M104 116 Q118 110 132 116" stroke="#1a1a14" stroke-width="4" fill="none" stroke-linecap="round"></path>
<path d="M100 70 C104 80 102 86 98 92 M136 72 C134 80 138 86 140 90" stroke="#2e2d25" stroke-width="3" fill="none" stroke-linecap="round"></path>
<path d="M90 132 C90 142 92 150 88 158" stroke="#101210" stroke-width="5" fill="none" stroke-linecap="round"></path></g>'''),
'682':(f'<rect x="10" y="40" width="220" height="190" rx="70" fill="#2c3a18" class="morph"></rect>',
 f'''<ellipse cx="120" cy="252" rx="104" ry="18" fill="#7a8f2a" opacity=".55" class="acid"></ellipse>
<g class="breathe"><path d="M30 250 C30 200 52 168 92 160 L170 156 C204 160 222 190 222 250 Z" fill="#4b5a30"></path><path d="M130 158 L170 156 C204 160 222 190 222 250 L130 250 Z" fill="#3a4624"></path>
<path d="M60 186 L72 176 L80 190 L92 172 L102 188 L114 168 L124 186 L136 166 L146 184" stroke="#6e7f44" stroke-width="7" fill="none" stroke-linejoin="round" stroke-linecap="round"></path>
<path d="M70 216 L96 210 M150 222 L178 214 M110 236 L126 232" stroke="#8a3a2e" stroke-width="5" stroke-linecap="round"></path>
<rect x="44" y="212" width="30" height="40" rx="12" fill="#3a4624"></rect><rect x="172" y="212" width="30" height="40" rx="12" fill="#2e381c"></rect>
<path d="M44 250 L38 262 M54 252 L52 264 M64 250 L68 262 M172 250 L168 262 M182 252 L182 264 M192 250 L196 262" stroke="#d8d2b0" stroke-width="5" stroke-linecap="round"></path>
<path d="M96 150 C60 150 30 132 26 104 C70 100 120 108 150 126 Z" fill="#56683a"></path>
<g class="jaw"><path d="M150 126 C120 132 70 134 30 120 C40 150 80 164 120 162 C140 160 150 146 150 126 Z" fill="#3a4624"></path>
<path d="M38 122 L44 136 L50 124 L58 138 L64 126 L72 140 L78 128 L88 142 L94 130 L104 142 L110 130" fill="none" stroke="#f1ecd2" stroke-width="5" stroke-linejoin="round"></path></g>
<path d="M30 106 L36 94 L42 106 L50 96 L56 108 L66 98 L72 110 L82 102 L88 112" fill="none" stroke="#f1ecd2" stroke-width="5" stroke-linejoin="round"></path>
<circle cx="112" cy="116" r="9" fill="#ffb000" class="glow"></circle><path d="M107 116 L117 116" stroke="{ink}" stroke-width="4" stroke-linecap="round"></path>
<path d="M34 104 L40 112 M46 104 L50 110" stroke="#1d2410" stroke-width="3" stroke-linecap="round"></path>
<g class="drop"><circle cx="70" cy="150" r="5" fill="#b8d43a"></circle></g></g>'''),
'939':(f'<path d="{blob(120,130,104,12,5)}" fill="#3a1612" class="morph"></path>',
 f'''<g class="prowl"><path d="M40 210 C44 170 76 150 120 150 C168 150 198 168 206 206 L196 214 C150 200 90 200 50 218 Z" fill="#b8473c" opacity=".92"></path>
<path d="M120 150 C168 150 198 168 206 206 L196 214 C170 204 146 200 120 200 Z" fill="#94352c" opacity=".92"></path>
<path d="M82 178 C100 170 132 168 160 176" stroke="#e0897c" stroke-width="3" fill="none" opacity=".7"></path><path d="M90 190 C110 184 140 184 166 190" stroke="#7a261f" stroke-width="3" fill="none" opacity=".7"></path>
<path d="M84 152 L92 132 L100 150 L110 128 L118 150 L128 126 L136 150 L146 130 L154 154" fill="#7a261f"></path>
<rect x="56" y="200" width="18" height="60" rx="9" fill="#a83e34"></rect><rect x="90" y="204" width="18" height="56" rx="9" fill="#94352c"></rect><rect x="150" y="204" width="18" height="56" rx="9" fill="#a83e34"></rect><rect x="180" y="200" width="18" height="60" rx="9" fill="#94352c"></rect>
<path d="M206 196 C220 186 230 172 232 156" stroke="#a83e34" stroke-width="10" fill="none" stroke-linecap="round"></path>
<path d="M52 188 C30 184 12 168 10 150 C34 140 60 148 72 166 Z" fill="#c45246"></path>
<path d="M10 150 C24 160 44 166 64 168" stroke="{ink}" stroke-width="4" fill="none"></path>
<path d="M14 152 L18 162 L22 154 L28 166 L32 156 L38 168 L42 158 L48 170" fill="none" stroke="#f1ecd2" stroke-width="3.5" stroke-linejoin="round"></path>
<g class="voice"><path d="M-6 132 C-12 140 -12 150 -6 158 M-18 126 C-28 138 -28 152 -18 164" stroke="#ffb4a9" stroke-width="3" fill="none" stroke-linecap="round"></path></g></g>'''),
})
