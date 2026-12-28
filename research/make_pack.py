import json, html, pathlib
here = pathlib.Path(__file__).parent
m = json.load(open(here.parent / "data/map.json"))
S = 3.0; X0, X1, Z0, Z1 = -175, 150, -150, 85
P = lambda pts: " ".join(f"{(x-X0)*S:.0f},{(z-Z0)*S:.0f}" for x, z in pts)
g = []
for b in m["buildings"]: g.append(f'<polygon points="{P(b["p"])}" fill="#eee" stroke="#bbb"/>')
g.append(f'<polygon points="{P([(-60,-60),(3,-41),(-9,12),(-52,9),(-47,-20),(-56,-42),(-65,-46)])}" fill="#f7dcd8" stroke="#b33" stroke-dasharray="6 4"/>')
W = dict(primary=9, secondary=8, tertiary=7, residential=5, service=4, pedestrian=4)
for r in m["roads"]: g.append(f'<polyline points="{P(r["p"])}" fill="none" stroke="#cfcfcf" stroke-width="{W.get(r["kind"],4)*S:.0f}" stroke-linejoin="round"/>')
for r in m["rails"]: g.append(f'<polyline points="{P(r)}" fill="none" stroke="#777" stroke-width="2" stroke-dasharray="8 3"/>')
def t(x, z, s, size=17, rot=0, col="#111"):
    a, b = (x-X0)*S, (z-Z0)*S
    g.append(f'<text x="{a:.0f}" y="{b:.0f}" font-size="{size}" fill="{col}" font-weight="600" text-anchor="middle" transform="rotate({rot} {a:.0f} {b:.0f})" paint-order="stroke" stroke="#fff" stroke-width="4">{s}</text>')
t(-28, -18, "BUS DEPOT", 20, 0, "#a22"); t(68, -20, "ANDHERI STATION", 20, -82); t(-101, 32, "S.V. ROAD", 18, -70)
t(-60, -82, "S.V. ROAD", 18, -70); t(11, 48, "lane outside the station", 15, -87); t(-26, -87, "lane to S.V. Road", 15, 20)
t(135, -20, "EAST", 20); t(-160, -20, "WEST", 20); t(-150, -138, "↑ NORTH", 18)
g.append(f'<circle cx="{(-70-X0)*S:.0f}" cy="{(-21-Z0)*S:.0f}" r="7" fill="#a22"/>'); t(-52, -29, "Merwans?", 15, 0, "#a22")
svg = f'<svg viewBox="0 0 {(X1-X0)*S:.0f} {(Z1-Z0)*S:.0f}">{"".join(g)}</svg>'
A = [
("If you only have ten minutes", [
 "Close your eyes. It is about 1992 and you have just walked out of Andheri station on the west side. What is in front of you? What is to your left, and to your right?",
 "Walk me from the station to home, or to the market. What did you pass, in order?",
 "Which shops or eateries near the station do you remember by name? <b>Mark each one on the map.</b>",
 "Merwans: where exactly was it? What did it look like, and what did you buy?",
 "Thakkar sweets and farsan: which road, which side, and what was next to it? Was it there by 1992?",
 "What stood where the McDonald's is now?",
 "What is there today that was <i>not</i> there then? What has gone that you miss?"]),
("Station and buses", [
 "What did the station front look like: the entrance, ticket windows, colour, signs, stairs, bridge?",
 "What colour were the local trains? What did the seats, doors and handles look like?",
 "What were the buses at the depot like? Which routes did you take, and to where?",
 "Where did people queue for buses? Were there shelters, railings, benches or signs?",
 "Where did the autos and taxis stand? What did they look like?",
 "How did you cross to the east side?"]),
("The street", [
 "Where were the food stalls? What did they sell, and what did it cost?",
 "How tall were the buildings on S.V. Road? What were they like, and were there any bungalows, chawls or empty plots?",
 "Were there cinemas nearby? Where, and what were the hand-painted posters like?",
 "Were there any temples, mosques, churches, schools, hospitals or markets people used as landmarks?",
 "What was the footpath like: hawkers, cobblers, paan shops, newspaper stalls, phone booths?",
 "What was it like after dark? Street lights, shop lights, power cuts?",
 "What happened in heavy rain? Where did it flood?"]),
("Sounds, people and daily life", [
 "What did you hear there? <b>Can you do the hawkers' calls, or the bus conductor's?</b>",
 "What did it smell like?",
 "What did people wear: office workers, college students, shopkeepers, women shopping?",
 "Which songs, films or radio programmes were playing everywhere?",
 "Who was a character everyone in the area knew?",
 "What did people say about local dadas or bhais at that time? <i>Only if they are happy to talk about it.</i>",
 "Is there one story from that area you always tell?"]),
]
n = 0; body = ""
for title, qs in A:
    body += f"<section><h2>{title}</h2><ol start='{n+1}'>" + "".join(f"<li>{q}</li>" for q in qs) + "</ol></section>"; n += len(qs)
page = f"""<!doctype html><html lang="en"><meta charset="utf-8"><title>Andheri around 1992</title><style>
@page{{size:A4;margin:15mm}}@page map{{size:A4 landscape;margin:9mm}}
body{{font:12.5pt/1.42 "Noto Sans",sans-serif;color:#111;margin:0}}h1{{font-size:23pt;margin:0 0 2mm}}h2{{font-size:15pt;margin:6mm 0 2mm;color:#a22;break-after:avoid}}
li{{margin:0 0 2.6mm;break-inside:avoid}}ol{{margin:0;padding-left:9mm}}.tips{{border-left:3px solid #a22;padding:0 0 0 5mm;margin:4mm 0}}.tips p{{margin:1mm 0}}
.map{{page:map;break-before:page}}.map p{{margin:0 0 2mm}}svg{{width:100%;max-height:172mm;border:1px solid #999}}</style>
<h1>Andheri station (west), around 1992</h1>
<div class="tips"><p><b>Before you start:</b> ask if they are happy to be recorded. Put the phone on the table between them.</p>
<p><b>For each question:</b> say its number aloud, then let them talk. Any language is fine.</p>
<p><b>Good follow-ups:</b> "Which side of the road?" "What was next to it?" "Was that before or after you moved, or I started school?"</p>
<p><b>When they disagree,</b> keep both versions. "I don't remember" is a useful answer too.</p></div>
{body}
<section><h2>Photos</h2><p>Look through the albums for anything taken outdoors in the area, about 1985 to 1997. Photograph the whole print, then the back if there is writing. Backgrounds matter most: shop signs, buses, walls, street lights.</p></section>
<div class="map"><p><b>Draw on this.</b> Mark shops, stalls, stands, cinemas and the way you walked. Cross out anything wrong. Street lines are from today's map, so some may have been different.</p>{svg}</div></html>"""
(here / "questionnaire.html").write_text(page); print(n, "questions")
