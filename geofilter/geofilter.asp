<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="X-UA-Compatible" content="IE=Edge"/>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="-1">
<link rel="shortcut icon" href="images/favicon.png">
<link rel="icon" href="images/favicon.png">
<title>Geo-Filter</title>
<link rel="stylesheet" type="text/css" href="index_style.css">
<link rel="stylesheet" type="text/css" href="form_style.css">
<!-- integrity: il browser rifiuta il file se non e' quello atteso (se cambi versione, aggiorna gli hash) -->
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css" integrity="sha512-h9FcoyWjHcOcmEVkxOfTLnmZFWIH0iZhZT1H2TbOq55xssQGEJHEaIm+PgoUaZbRvQTNTluNOEfb1ZRy6D3BOw==" crossorigin="anonymous" referrerpolicy="no-referrer">
<!-- Leaflet va caricato PRIMA di state.js: state.js porta RequireJS, che altrimenti intercetta Leaflet -->
<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js" integrity="sha512-puJW3E/qXDqYp9IfhAI54BJEaWIfloJ7JWs7OeD5i6ruC9JZL1gERT1wjtwXFlh7CjE7ZJ+/vcRZRkIYIb6p4g==" crossorigin="anonymous" referrerpolicy="no-referrer"></script>
<script language="JavaScript" type="text/javascript" src="/js/jquery.js"></script>
<script language="JavaScript" type="text/javascript" src="/js/httpApi.js"></script>
<script language="JavaScript" type="text/javascript" src="/state.js"></script>
<script language="JavaScript" type="text/javascript" src="/general.js"></script>
<script language="JavaScript" type="text/javascript" src="/popup.js"></script>
<script language="JavaScript" type="text/javascript" src="/help.js"></script>
<script language="JavaScript" type="text/javascript" src="/validator.js"></script>
<style>
#gf_map { width: 100%; height: 430px; border-radius: 12px; border: 1px solid var(--line); background: var(--tile); }
#gf_map { background: linear-gradient(#0b1215, #13202a) !important; }
.gf-tiles { filter: invert(1) hue-rotate(180deg) brightness(0.85) contrast(0.9) saturate(0.6); }   /* solo se le coste non arrivano */
#gf_map .gf-map-msg { padding: 4px 9px; border-radius: 8px; background: rgba(14,20,23,.9); border: 1px solid rgba(255,255,255,.2); color: var(--muted); font-size: 11px; }
.gf-bar { display: flex; align-items: center; gap: 10px; margin: 8px 0; flex-wrap: wrap; color: #FFF; }
.gf-bar input[type=range] { flex: 1; min-width: 220px; }
.gf-stat { display: inline-block; padding: 3px 9px; border-radius: 10px; font-weight: bold; background: #2b373b; color: #FFF; }
.gf-on { background: #1f7a3d; } .gf-off { background: #7a1f1f; } .gf-spec { background: #6b5a14; }
/* mappa piatta (Leaflet) nello stile di Arteria: icone a linea su tessere scure, giallo per casa e raggio */
.gf-home { display: flex; align-items: center; justify-content: center; box-sizing: border-box; border-radius: 9px; cursor: move;
	background: #1c2427; border: 1.5px solid var(--accent); box-shadow: 0 2px 6px rgba(0,0,0,.45); }
.gf-handle { box-sizing: border-box; border-radius: 50%; cursor: ew-resize; background: #1c2427; border: 3px solid var(--accent); box-shadow: 0 1px 4px rgba(0,0,0,.5); }
.gf-mk { display: flex; align-items: center; justify-content: center; box-sizing: border-box; border-radius: 50%; background: #1c2427;
	border: 1.5px solid var(--accent); box-shadow: 0 2px 6px rgba(0,0,0,.45); }
.gf-mk:after { content: ""; position: absolute; inset: -2px; border-radius: 50%; border: 1.5px solid var(--accent); animation: gfRip 2.6s ease-out infinite; animation-delay: var(--rd, 0s); }
@keyframes gfRip { from { transform: scale(1); opacity: .8; } to { transform: scale(2.3); opacity: 0; } }
.gf-pk { animation: gf3flow 1.1s linear infinite; }
.gf-pk.rev { animation-direction: reverse; }
@media (prefers-reduced-motion: reduce) { .gf-mk:after, .gf-pk { animation: none; } }
#gf_map .leaflet-popup-content-wrapper, #gf_map .leaflet-popup-tip { background: rgba(14,20,23,.96); color: var(--ink); border: 1px solid rgba(255,255,255,.2); box-shadow: 0 2px 8px rgba(0,0,0,.4); }
#gf_map .leaflet-popup-content-wrapper { border-radius: 10px; }
#gf_map .leaflet-popup-content { margin: 10px 12px; font-size: 12px; line-height: 1.5; color: var(--ink); }
#gf_map .leaflet-popup-content b { color: #fff; }
#gf_map a.leaflet-popup-close-button { color: var(--muted); }
#gf_map .leaflet-bar { border: 1px solid var(--ctl); border-radius: 9px; overflow: hidden; box-shadow: 0 2px 6px rgba(0,0,0,.35); }
#gf_map .leaflet-bar a, .gf3-zoom button { width: 30px; height: 30px; line-height: 30px; background: #1c2427; color: var(--ink); border-bottom: 1px solid var(--line); font: 600 16px/30px system-ui, sans-serif; }
#gf_map .leaflet-bar a:hover, .gf3-zoom button:hover { background: var(--ctl-on); color: #fff; }
#gf_map .leaflet-control-attribution { background: rgba(14,20,23,.75); color: var(--muted); }
#gf_map .leaflet-control-attribution a { color: var(--ink-2); }
.gf-legend span { display: inline-block; margin-right: 12px; color: var(--ink-2); font-size: 11px; }
.gf-dot { display: inline-block; width: 10px; height: 10px; border-radius: 50%; margin-right: 4px; vertical-align: middle; }
#gf_hosts td, #gf_hosts th { text-align: center; padding: 4px; }
.gf-btn { height: 22px; padding: 0 9px; font: 600 11px inherit; font-family: inherit; cursor: pointer; border-radius: 11px; border: 1px solid var(--ctl); background: var(--surface); color: var(--ink-2); }
.gf-btn:hover { background: var(--ctl-on); color: #fff; }
.gf-btn-allow { border-color: var(--ok); color: var(--ok); } .gf-btn-deny { border-color: var(--bad); color: var(--bad); }
.gf-devices { position: relative; overflow-y: auto; }
.gf-devices label { display: inline-block; min-width: 220px; margin: 2px 6px 2px 0; color: #FFF; }
.gf-note { color: #FFCC00; font-size: 12px; }
/* etichetta del server della partita: la stessa delle viste 3D */
#gf_map .gf-server-tip { background: rgba(14,20,23,.93); color: #fff; border: 1px solid var(--accent); border-radius: 8px; padding: 4px 9px;
	font: 700 11px system-ui, sans-serif; box-shadow: 0 2px 6px rgba(0,0,0,.35); }
#gf_map .gf-server-tip:before { border-top-color: var(--accent) !important; }
.gf-server-panel { margin: 0 0 8px 0; padding: 7px 10px; background: #2b373b; border-left: 3px solid #00e1ff; border-radius: 4px; color: #FFF; }
textarea.gf-list { width: 98%; height: 46px; font-family: monospace; }
/* viste 3D (mappa inclinata, globo): stile Arteria */
.gf-views { gap: 6px; }
.gf-views button { display: inline-flex; align-items: center; gap: 7px; height: 30px; padding: 0 12px; border-radius: 15px; cursor: pointer;
	border: 1px solid var(--ctl); background: var(--field); color: var(--ink-2); font: 600 12px system-ui, -apple-system, "Segoe UI", Arial, sans-serif; }
.gf-views button:hover { background: var(--ctl-on); color: #fff; }
.gf-views button[aria-pressed=true] { background: var(--surface); color: #fff; border-color: var(--accent); }
.gf-views button:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.gf-views svg { flex: none; }
.gf-hint { color: var(--muted); font-size: 11px; }
#gf_3d { position: relative; height: 430px; border-radius: 12px; border: 1px solid var(--line); overflow: hidden;
	-webkit-user-select: none; user-select: none; background: radial-gradient(120% 90% at 50% 30%, #1d2a31 0, #121b20 55%, #0b1114 100%); }
.ax.th-rog #gf_3d, .ax.th-tuf #gf_3d { background: radial-gradient(120% 90% at 50% 30%, #26292c 0, #17181a 60%, #0e0f10 100%); }
#gf_3d svg { display: block; width: 100%; height: 100%; }
/* solo il globo si trascina: altrove il dito deve poter scorrere la pagina */
#gf_3d.gf3-drag { touch-action: none; cursor: grab; }
#gf_3d.gf3-pan { cursor: grab; }
.gf3-hit:focus { outline: none; }
.gf3-hit:focus-visible rect, .gf3-hit:focus-visible circle { stroke: var(--accent); stroke-width: 2; }
#gf_3d .gf3-zoom { position: absolute; left: 10px; top: 10px; display: flex; flex-direction: column; border: 1px solid var(--ctl);
	border-radius: 9px; overflow: hidden; box-shadow: 0 2px 6px rgba(0,0,0,.35); }
.gf3-zoom button { display: flex; align-items: center; justify-content: center; padding: 0; border: 0; border-bottom: 1px solid var(--line); cursor: pointer; }
.gf3-zoom button:last-child { border-bottom: 0; }
.gf3-zoom button:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
#gf_3d .gf3-whint { position: absolute; left: 50%; top: 50%; transform: translate(-50%, -50%); padding: 8px 14px; border-radius: 10px;
	background: rgba(14,20,23,.9); border: 1px solid rgba(255,255,255,.2); color: #fff; font-size: 12px; pointer-events: none; opacity: 0; transition: opacity .3s; }
#gf_3d .gf3-msg { position: absolute; left: 12px; bottom: 10px; color: var(--muted); font-size: 11px; }
/* stile "costa al neon": mare quasi nero, terre appena piu' chiare, coste azzurre luminose */
.gf3-land { fill: #18242a; stroke: none; }
.gf3-coast { fill: none; stroke: #59c3ff; stroke-opacity: .95; stroke-linejoin: round; }
.gf3-glow { fill: none; stroke: #59c3ff; stroke-opacity: .16; stroke-linejoin: round; }
.gf3-bord { fill: none; stroke: #59c3ff; stroke-opacity: .3; stroke-width: .7; stroke-dasharray: 2 3; }
.gf3-grid { stroke: #59c3ff; stroke-opacity: .08; fill: none; }
.gf3-city { font-size: 9px; fill: #9bdcff; letter-spacing: .04em; paint-order: stroke; stroke: #061015; stroke-width: 3px; stroke-linejoin: round; pointer-events: none; }
.gf3-city.cap { font-size: 9.5px; font-weight: 700; letter-spacing: .1em; fill: #d7f1ff; }
.gf3-cdot { fill: #59c3ff; pointer-events: none; } .gf3-cdot.cap { fill: #d7f1ff; }
/* le stesse etichette sulla mappa piatta (marcatori Leaflet) */
.gf-city { pointer-events: none !important; }
.gf-city i { position: absolute; left: -2.5px; top: -2.5px; width: 5px; height: 5px; background: #59c3ff; transform: rotate(45deg); }
.gf-city.cap i { left: -3.4px; top: -3.4px; width: 6.8px; height: 6.8px; background: #d7f1ff; }
.gf-city span { position: absolute; top: -7px; white-space: nowrap; font: 9px/14px system-ui, -apple-system, "Segoe UI", Arial, sans-serif; letter-spacing: .04em; color: #9bdcff;
	text-shadow: 0 0 2px #061015, 0 0 3px #061015, 0 0 4px #061015; }
.gf-city.cap span { font-size: 9.5px; font-weight: 700; letter-spacing: .1em; color: #d7f1ff; }
.gf3-zone { fill: var(--accent); fill-opacity: .05; stroke: var(--accent); stroke-width: 1.6; stroke-dasharray: 6 6; }
.gf3-hit { cursor: pointer; }
.gf3-chip rect { fill: rgba(14,20,23,.93); stroke: rgba(255,255,255,.2); }
.gf3-chip:hover rect { fill: #101619; }
.gf3-chip.sel rect { stroke: var(--accent); stroke-width: 1.5; }
.gf3-t1 { fill: #fff; font-size: 11px; font-weight: 700; }
.gf3-t2 { fill: var(--muted); font-size: 10.5px; }
.gf3-lbl { fill: var(--muted); font-size: 10.5px; font-weight: 600; }
.gf3-pk { fill: none; stroke-linecap: round; animation: gf3flow 1.1s linear infinite; }
.gf3-pk.rev { animation-direction: reverse; }
@keyframes gf3flow { to { stroke-dashoffset: -28; } }
.gf3-rip { fill: none; stroke: var(--accent); transform-box: fill-box; transform-origin: center; animation: gf3rip 2.6s ease-out infinite; }
@keyframes gf3rip { from { transform: scale(1); opacity: .8; } to { transform: scale(2.3); opacity: 0; } }
@media (prefers-reduced-motion: reduce) { .gf3-pk, .gf3-rip { animation: none; } }
.gf3-pick { margin: 8px 0 0; padding: 10px 12px; border-radius: 10px; border: 1px solid var(--line); background: var(--tile); color: var(--ink); font-size: 12px; }
.gf3-pick .k { font-size: 10.5px; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; color: var(--muted); }
.gf3-pick .c { font-size: 15px; font-weight: 700; margin: 2px 0 6px; }
.gf3-pick .r { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-bottom: 8px; color: var(--ink-2); }
.gf3-pick .r b { color: var(--ink); font-weight: 600; }
</style>
<style id="ax-skin">
/* Arteria skin: the look of Arteria (https://github.com/IfSugar/arteria), so these pages and Arteria's
   read as one set. Its colours, sizes and control styles come from Arteria's arteria.asp, used under the
   MIT License below. The same block is in geofilter.asp, netmon.asp and gamemode.asp: change all three together.
   On ROG and TUF routers the firmware is black with red or amber, and axTheme() adds th-rog / th-tuf, as Arteria does.

   Arteria - MIT License

   Copyright (c) 2026 Iva Antonova

   Permission is hereby granted, free of charge, to any person obtaining a copy
   of this software and associated documentation files (the "Software"), to deal
   in the Software without restriction, including without limitation the rights
   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
   copies of the Software, and to permit persons to whom the Software is
   furnished to do so, subject to the following conditions:

   The above copyright notice and this permission notice shall be included in all
   copies or substantial portions of the Software.

   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
   SOFTWARE.
*/
.ax { --surface: #2b3539; --line: #3d4a4f; --axis: #4a585d; --ink: #f0efec; --ink-2: #c3c2b7; --muted: #93a9b1; --accent: #ffcc00;
	--dn: #59c3ff; --up: #ff8a3d; --dnt: #9bdcff; --upt: #ffb27a; --ok: #3ddc97; --bad: #ff9c8a; --warn: #ffcc00;
	--ctl: #6b7b80; --ctl-on: #3a4549; --field: #1f272a; --track: #1a2225; --tile: #1c2427; --bar-line: #7d8c90;
	font-family: system-ui, -apple-system, "Segoe UI", Arial, sans-serif; color: var(--ink); font-size: 12px; }
.ax.th-rog, .ax.th-tuf { --surface: #17181a; --line: #2d2f32; --axis: #3d4043; --muted: #a2a6a9; --ctl: #4c5054; --ctl-on: #2b2d30;
	--field: #101112; --track: #0e0f10; --tile: #101112; --bar-line: #5c6064; }
.ax.th-rog { --accent: #ff3349; }
.ax.th-tuf { --accent: #ffbb28; }
/* title: Arteria's selected tab, on the line under it */
.ax .formfonttitle { display: inline-block; margin: 0; padding: 0 6px 6px; font-size: 15px; font-weight: 600; color: #fff; border-bottom: 2px solid var(--accent); }
.ax .splitLine { margin: -1px 0 12px 0 !important; width: auto !important; height: 1px !important; background: var(--bar-line) !important; border: 0 !important; }
.ax .formfontdesc { color: var(--ink-2); font-size: 12px; line-height: 1.55; margin: 0 0 12px 0; }
/* status: Arteria's pill with a dot */
.ax .gm-bar, .ax .nm-bar, .ax .gf-bar { gap: 8px; margin: 10px 0; color: var(--ink); }
.ax .gm-stat, .ax .nm-stat, .ax .gf-stat { display: inline-flex; align-items: center; gap: 8px; height: 30px; padding: 0 13px; border-radius: 15px;
	border: 1px solid var(--ctl); background: var(--surface); color: var(--ink); font-size: 12px; font-weight: 600; white-space: nowrap; vertical-align: middle; }
.ax .gm-stat:before, .ax .nm-stat:before, .ax .gf-stat:before { content: ""; width: 8px; height: 8px; border-radius: 4px; background: var(--muted); flex: none; }
.ax .gm-ok:before, .ax .nm-ok:before, .ax .gf-on:before { background: var(--ok); animation: axblink 1.6s ease-in-out infinite; }
.ax .gm-bad, .ax .nm-bad, .ax .gf-off { border-color: var(--bad); }
.ax .gm-bad:before, .ax .nm-bad:before, .ax .gf-off:before { background: var(--bad); }
.ax .gm-warn:before, .ax .gf-spec:before { background: var(--warn); }
.ax .gm-idle:before, .ax .nm-game:before { background: var(--dn); }
.ax .nm-game:before { animation: axblink 1.6s ease-in-out infinite; }
@keyframes axblink { 0%, 100% { opacity: 1; } 50% { opacity: .25; } }
@media (prefers-reduced-motion: reduce) { .ax .gm-stat:before, .ax .nm-stat:before, .ax .gf-stat:before { animation: none !important; } }
/* tiles: Arteria's cards, the colour on the number */
.ax .gm-tiles, .ax .nm-tiles { gap: 12px; margin: 12px 0; }
.ax .gm-tile, .ax .nm-tile { background: var(--surface); border: 1px solid var(--line) !important; border-radius: 12px; padding: 12px 14px; min-height: 0; color: var(--ink); }
.ax .gm-tile .l, .ax .nm-tile .l { font-size: 10.5px; line-height: 13px; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; color: var(--muted); }
.ax .gm-tile .v, .ax .nm-tile .v { font-size: 24px; line-height: 28px; font-weight: 700; margin: 6px 0 2px 0; }
.ax .gm-tile .v small, .ax .nm-tile .v small { font-size: 12px; font-weight: 400; color: var(--muted); }
.ax .gm-tile .s, .ax .nm-tile .s { font-size: 10.5px; line-height: 14px; color: var(--muted); }
.ax .gm-g .v, .ax .nm-g .v { color: var(--ok); }
.ax .nm-y .v { color: var(--warn); }
.ax .nm-r .v { color: var(--bad); }
.ax .ax-track { height: 4px; border-radius: 2px; background: var(--track); overflow: hidden; margin: 6px 0 5px 0; }
.ax .ax-track > div { height: 4px; border-radius: 2px; }
.ax .ax-dn { color: var(--dnt); } .ax .ax-up { color: var(--upt); }
.ax table.FormTable_table td.ax-dn { color: var(--dnt) !important; } .ax table.FormTable_table td.ax-up { color: var(--upt) !important; }
.ax .ax-chip { display: inline-flex; align-items: center; gap: 6px; font-weight: 600; white-space: nowrap; }
.ax .ax-chip i { display: inline-block; width: 8px; height: 8px; border-radius: 4px; flex: none; }
/* section titles: Arteria's eyebrow */
.ax .gm-h, .ax .nm-h { margin: 18px 2px 7px 2px; font-size: 10.5px; line-height: 13px; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; color: var(--muted); }
.ax .gm-h .gm-legend, .ax .gm-h .gm-note, .ax .nm-h .nm-note, .ax .nm-h .r { text-transform: none; letter-spacing: 0; }
.ax .gm-legend, .ax .nm-legend { color: var(--muted); font-size: 11px; line-height: 1.5; }
.ax .gm-note, .ax .nm-note, .ax .gf-note { color: var(--warn); font-size: 11.5px; }
.ax .gm-empty, .ax .nm-empty { color: var(--muted); }
/* tables: one card, rows on hairlines */
.ax table.FormTable, .ax table.FormTable_table { border-collapse: separate !important; border-spacing: 0; border: 1px solid var(--line) !important;
	border-radius: 12px; background: var(--surface) !important; overflow: hidden; }
.ax table.FormTable > * > tr > th, .ax table.FormTable > * > tr > td,
.ax table.FormTable_table > * > tr > th, .ax table.FormTable_table > * > tr > td { border: 0 !important; border-top: 1px solid var(--line) !important;
	background: transparent !important; color: var(--ink) !important; font-size: 12px; padding: 8px 10px !important; }
.ax table.FormTable > :first-child > tr:first-child > *, .ax table.FormTable_table > :first-child > tr:first-child > * { border-top: 0 !important; }
.ax table.FormTable_table > * > tr > th, .ax table.FormTable > thead > tr > td, .ax table.FormTable_table > thead > tr > td {
	background: var(--tile) !important; color: var(--muted) !important; font-size: 10.5px; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; }
.ax table.FormTable > tbody > tr > th { color: var(--ink-2) !important; font-weight: 600; text-align: left; vertical-align: top; padding-top: 12px !important; }
.ax table.FormTable_table > tbody > tr:hover > td { background: rgba(255,255,255,.035) !important; }
.ax .gm-scroll { border-radius: 12px; }
.ax .gm-scroll thead th { background: var(--tile) !important; }
.ax .gm-modes label, .ax .gm-prof, .ax .gf-devices label { color: var(--ink); }
/* the firmware paints every span in a FormTable cell yellow on grey (form_style.css): not here */
.ax table.FormTable td span, .ax table.FormTable_table td span:not(.gm-meter):not(.nm-meter):not(.gm-meter > span) { background-color: transparent !important; }
.ax table.FormTable td span:not([class]), .ax table.FormTable_table td span:not([class]), .ax table.FormTable_table td .ax-chip { color: inherit; }
.ax .gm-modes label small, .ax .gm-prof small { color: var(--muted); }
/* fields and buttons: Arteria's controls */
.ax input[type=text], .ax textarea, .ax select.input_option { background: var(--field) !important; background-image: none !important; border: 1px solid var(--ctl) !important;
	border-radius: 6px !important; color: var(--ink) !important; font-family: inherit; font-size: 12px; height: 28px; padding: 0 8px; box-shadow: none !important; }
.ax textarea { height: 52px; padding: 6px 8px; font-family: ui-monospace, Consolas, monospace; font-size: 11px; }
.ax select.input_option { padding: 0 4px; }
.ax option { background: var(--field); color: var(--ink); }
.ax input[type=text]:focus, .ax textarea:focus, .ax select.input_option:focus { outline: none; border-color: var(--dn) !important; box-shadow: 0 0 0 2px rgba(89,195,255,.25) !important; }
.ax input[type=checkbox], .ax input[type=radio], .ax input[type=range] { accent-color: var(--accent); }
.ax .button_gen { height: 34px; min-width: 0; margin: 0; padding: 0 16px; border-radius: 17px !important; border: 1px solid var(--ctl) !important;
	background: var(--surface) !important; color: var(--ink) !important; font: 600 12px system-ui, -apple-system, "Segoe UI", Arial, sans-serif;
	box-shadow: none !important; text-shadow: none !important; cursor: pointer; vertical-align: middle; }
.ax .button_gen:hover { background: var(--ctl-on) !important; color: #fff !important; }
.ax .button_gen:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.ax .apply_gen { display: flex; justify-content: center; gap: 10px; margin: 14px 0 8px 0; background: transparent !important; border: 0 !important; height: auto; }
.ax .apply_gen .button_gen:first-child { border-color: var(--accent) !important; color: #fff !important; }
/* boxes with advice or a warning */
.ax .gm-advice, .ax .nm-advice, .ax .gf-server-panel { background: var(--surface); border: 1px solid var(--line) !important; border-radius: 12px;
	padding: 10px 14px; margin: 10px 0; color: var(--ink); line-height: 1.55; }
.ax .gm-alert { border-color: var(--bad) !important; }
/* Arteria's footer: what the add-on is doing, its report and GitHub */
.ax .ax-foot { display: flex; justify-content: space-between; gap: 10px; margin: 14px 0 0 0; padding-top: 8px; border-top: 1px solid var(--line);
	color: var(--muted); font-size: 11px; line-height: 15px; }
.ax .ax-foot-r { display: flex; gap: 14px; flex: none; }
.ax .ax-foot a, .ax .ax-link { border: 0; background: none; padding: 0; margin: 0; color: var(--muted); font: inherit; text-decoration: underline; cursor: pointer; }
.ax .ax-foot a:hover, .ax .ax-link:hover { color: var(--ink-2); }
.ax .ax-report { margin: 8px 0 0 0; padding: 10px 12px 12px; background: var(--surface); border: 1px solid var(--line); border-radius: 12px; }
.ax .ax-rep-head { display: flex; align-items: center; gap: 14px; margin-bottom: 8px; color: var(--muted); font-size: 11px; }
.ax .ax-rep-head > span { flex: 1 1 auto; font-size: 10.5px; line-height: 13px; font-weight: 600; letter-spacing: .08em; text-transform: uppercase; }
.ax .ax-report textarea { display: block; box-sizing: border-box; width: 100%; height: 240px; resize: vertical; white-space: pre; overflow: auto;
	scrollbar-width: thin; scrollbar-color: var(--ctl) transparent; color: var(--ink-2) !important; font-size: 11px; line-height: 15px; }
/* the credit line at the bottom of the page (Arteria's MIT License) */
.ax .ax-credit { margin: 6px 0 2px 0; color: var(--muted); font-size: 11px; text-align: right; }
.ax .ax-credit a { color: var(--muted); text-decoration: underline; }
.ax .ax-credit a:hover { color: var(--ink-2); }
</style>
<script>
var custom_settings = <% get_custom_settings(); %>;
/* Lingua: italiano se l'interfaccia del router e' in italiano, altrimenti inglese.
   T(it, en) sceglie il testo; i testi fissi della pagina hanno l'attributo data-en
   (data-en-ph per i placeholder), applicato da translatePage(). */
var GF_EN = "<% nvram_get("preferred_lang"); %>".toUpperCase() !== "IT";
function T(it, en) { return GF_EN ? en : it; }
function translatePage() {
	if (!GF_EN) return;
	document.documentElement.lang = "en";
	var e = document.querySelectorAll("[data-en]"), i;
	for (i = 0; i < e.length; i++) {
		if (e[i].tagName === "INPUT") e[i].value = e[i].getAttribute("data-en");
		else e[i].innerHTML = e[i].getAttribute("data-en");
	}
	e = document.querySelectorAll("[data-en-ph]");
	for (i = 0; i < e.length; i++) e[i].placeholder = e[i].getAttribute("data-en-ph");
}
var GF_STATUS_URL = "user/geofilter/status.js";
var GF_COLORS = { service: "#00e1ff", inside: "#2ecc71", assist: "#1abc9c", allowlist: "#3498db", outside: "#e67e22",
                  blocked: "#e74c3c", pinglimit: "#ff4fa3", denylist: "#9b59b6", pending: "#f1c40f", unknown: "#95a5a6" };
var GF_LABELS = { service: T("Servizio gioco", "Game service"), inside: T("Nel raggio", "In range"), assist: "Ping Assist",
                  allowlist: T("Consentito", "Allowed"), outside: T("Fuori raggio", "Out of range"), blocked: T("Bloccato", "Blocked"),
                  pinglimit: T("Ping troppo alto", "Ping too high"), denylist: T("Negato", "Denied"),
                  pending: T("In analisi", "Checking"), unknown: T("Sconosciuto", "Unknown") };

/* Profili gioco: stessi giochi del Game Mode, senza le porte dei servizi di piattaforma.
   Le porte valide sono in geofilter.sh (game_ports / game_rports): se cambiano, aggiornare
   anche i testi qui sotto. L'ordine qui e' quello del menu a tendina.
   I servizi online (SERVICE_NETS in geofilter.sh) valgono per tutti i profili. */
var GF_SVC_INFO = T("I servizi online Activision/Demonware (185.34.106.0/23) non vengono mai bloccati.",
	"Activision/Demonware online services (185.34.106.0/23) are never blocked.");
var GF_SRV = T("Login, chat e download non vengono toccati.", "Login, chat and downloads are not affected.");
/* wide: intervallo ampio, che puo' comprendere anche app non di gioco */
var GF_WIDE = T(" Attenzione: l'intervallo e' ampio, anche altre app UDP del dispositivo che usano queste porte " +
	"(es. Zoom 8801-8810) possono essere bloccate se il loro server e' fuori raggio.",
	" Note: this is a wide range, so other UDP apps on the device using these ports " +
	"(e.g. Zoom 8801-8810) can be blocked if their server is out of range.");
function gfSrv(ports, wide) { return T("Porte UDP dei server di gioco: ", "Game server UDP ports: ") + ports + ". " + GF_SRV + (wide ? GF_WIDE : ""); }
var GF_GAMES = {
	cod: { name: "Call of Duty / Warzone", svc: true,
	       info: T("Porte UDP 3074-3079 (partite, lobby e server di gioco). ", "UDP ports 3074-3079 (matches, lobbies and game servers). ") + GF_SRV },
	fortnite:  { name: "Fortnite", info: gfSrv("9000-9100") },
	valorant:  { name: "Valorant", info: gfSrv("7000-8000, 8180-8181", true) },
	apex:      { name: "Apex Legends", info: gfSrv("37000-40000") },
	eafc:      { name: "EA Sports FC / Battlefield", info: gfSrv("3659, 9000-9999", true) },
	rocket:    { name: "Rocket League", info: gfSrv("7000-9000", true) },
	overwatch: { name: "Overwatch", info: gfSrv("26400-27000") },
	steam:     { name: "CS2 / Dota 2 / Steam",
	             info: gfSrv(T("27031-27200 (anche i relay Steam Datagram Relay; 27015-27030 escluse: servono al client Steam)",
	                           "27031-27200 (Steam Datagram Relay included; 27015-27030 excluded: used by the Steam client)")) },
	psn:       { name: "PlayStation Network",
	             info: T("Porta UDP 3658 (server). Le porte 3478-3479 (test NAT di Sony) non vengono filtrate. ",
	                     "UDP port 3658 (servers). Ports 3478-3479 (Sony NAT test) are not filtered. ") + GF_SRV },
	xbox:      { name: "Xbox Live",
	             info: T("Porta UDP 3074 (giocatori e server). La porta 3544 (Teredo di Xbox Live) non viene filtrata. ",
	                     "UDP port 3074 (players and servers). Port 3544 (Xbox Live Teredo) is not filtered. ") + GF_SRV },
	all: { name: T("Tutti i giochi (tutto il traffico UDP)", "All games (all UDP traffic)"), svc: true,
	       info: T("Filtra tutto il traffico UDP del dispositivo: anche chat vocali e app video possono essere bloccate.",
	               "Filters all UDP traffic of the device: voice chat and video apps can be blocked too.") },
	custom: { name: T("Personalizzato (porte)", "Custom (ports)"), svc: true,
	       info: T("Inserisci le porte UDP del gioco: singole o intervalli separati da virgola (max 15, un intervallo conta 2).",
	               "Enter the game's UDP ports: single ports or ranges separated by commas (max 15, a range counts as 2).") }
};

var cfg, map, homeMarker, radiusCircle, radiusHandle, hostLayer, lastStatus = null, mapFitted = false;

function gs(k, d) { var v = custom_settings["geofilter_" + k]; return (v === undefined || v === "") ? d : String(v); }
function splitList(s) { return String(s || "").split(/[\s,;]+/).filter(function (x) { return /^(\d{1,3}\.){3}\d{1,3}$/.test(x); }); }
function esc(s) { return String(s).replace(/[&<>"']/g, function (c) { return "&#" + c.charCodeAt(0) + ";"; }); }
function intField(id) { return parseInt(document.getElementById(id).value, 10) || 0; }
/* "Citta (CC)" e "85 ms" / "n/d" di una riga host */
function placeText(h) { return esc(h[5].replace(/_/g, " ")) + " (" + esc(h[4]) + ")"; }
function pingText(h) { return h[8] === "-" ? T("n/d", "n/a") : esc(h[8]) + " ms"; }
function uniq(a) { return a.filter(function (x, i) { return a.indexOf(x) === i; }); }

function loadConfig() {
	cfg = {
		enabled: gs("enabled", "0") === "1",
		mode: gs("mode", "filter"),
		lat: parseFloat(gs("lat", "45.4642")),
		lon: parseFloat(gs("lon", "9.1900")),
		radius: parseInt(gs("radius", "1500"), 10),
		devices: splitList(gs("devices", "")),
		ping: parseInt(gs("ping", "0"), 10),
		pinglimit: parseInt(gs("pinglimit", "0"), 10),
		tcp: gs("tcp", "0") === "1",
		game: Object.prototype.hasOwnProperty.call(GF_GAMES, gs("game", "cod")) ? gs("game", "cod") : "cod",
		ports: gs("ports", ""),
		allow: splitList(gs("allow", "")),
		deny: splitList(gs("deny", ""))
	};
	if (isNaN(cfg.lat)) cfg.lat = 45.4642;
	if (isNaN(cfg.lon)) cfg.lon = 9.19;
	if (isNaN(cfg.radius)) cfg.radius = 1500;
	if (isNaN(cfg.ping)) cfg.ping = 0;
	if (isNaN(cfg.pinglimit)) cfg.pinglimit = 0;
}

/* punto a distanza d (km) e direzione brg (gradi) da lat/lon */
function destPoint(lat, lon, d, brg) {
	var q = gf3Dest(lat, lon, d, brg * Math.PI / 180);
	return L.latLng(q[0], gfLonNear(q[1], 0));
}

function initMap() {
	if (typeof L === "undefined") {
		document.getElementById("gf_map").innerHTML =
			"<div style='padding:40px;color:#fff;text-align:center'>" + T("Impossibile caricare la mappa (Leaflet). " +
			"Il browser deve avere accesso a Internet.", "Unable to load the map (Leaflet). The browser needs Internet access.") + "</div>";
		return;
	}
	/* niente tessere: la mappa disegna le stesse coste delle viste 3D (stile "costa al neon"),
	   in un piano sotto raggio e host; arrivano con gf3LoadLand() */
	map = L.map("gf_map", { worldCopyJump: true, minZoom: 2, maxZoom: 9 }).setView([cfg.lat, cfg.lon], 4);
	map.createPane("gfgeo").style.zIndex = 250;
	map.attributionControl.addAttribution("Natural Earth");

	var acc = gfAccent();
	radiusCircle = L.circle([cfg.lat, cfg.lon], { radius: cfg.radius * 1000, color: acc, weight: 1.6, dashArray: "6 6",
		fillColor: acc, fillOpacity: 0.06 }).addTo(map);
	hostLayer = L.layerGroup().addTo(map);

	homeMarker = L.marker([cfg.lat, cfg.lon], { draggable: true, zIndexOffset: 1000,
		icon: L.divIcon({ className: "gf-home", html: gf3IconSvg("home", 18, "var(--accent)"), iconSize: [32, 32], iconAnchor: [16, 16] }),
		title: T("Casa - trascinami", "Home - drag me") }).addTo(map);
	radiusHandle = L.marker(destPoint(cfg.lat, cfg.lon, cfg.radius, 90), { draggable: true, zIndexOffset: 900,
		icon: L.divIcon({ className: "gf-handle", iconSize: [16, 16], iconAnchor: [8, 8] }),
		title: T("Trascina per cambiare il raggio", "Drag to change the radius") }).addTo(map);

	homeMarker.on("drag", function (e) { setHome(e.latlng.lat, e.latlng.lng, false); });
	/* durante il trascinamento le etichette delle citta' restano ferme; si ricalcolano al rilascio */
	[homeMarker, radiusHandle].forEach(function (mk) {
		mk.on("dragstart", function () { gfDragging = true; });
		mk.on("dragend", function () { gfDragging = false; gfMapCitiesSoon(); });
	});
	homeMarker.on("dragend", function () { map.panTo(homeMarker.getLatLng()); });
	radiusHandle.on("drag", function (e) {
		setRadius(Math.round(homeMarker.getLatLng().distanceTo(e.latlng) / 1000), false);
	});
	radiusHandle.on("dragend", function () { setRadius(cfg.radius, true); });
	map.on("click", function (e) { setHome(e.latlng.lat, e.latlng.lng, true); });
	fitRadius();
}

function fitRadius() {
	if (map && radiusCircle) map.fitBounds(radiusCircle.getBounds(), { padding: [20, 20] });
	gf3ResetView();   /* viste 3D: casa al centro, zoom iniziale */
}

function setHome(lat, lon, moveMarker) {
	lon = ((lon + 540) % 360) - 180;
	cfg.lat = Math.round(lat * 10000) / 10000;
	cfg.lon = Math.round(lon * 10000) / 10000;
	if (map) {
		if (moveMarker) homeMarker.setLatLng([cfg.lat, cfg.lon]);
		radiusCircle.setLatLng([cfg.lat, cfg.lon]);
		radiusHandle.setLatLng(destPoint(cfg.lat, cfg.lon, cfg.radius, 90));
	}
	document.getElementById("gf_lat").value = cfg.lat;
	document.getElementById("gf_lon").value = cfg.lon;
	markDirty();
	gf3Rot = null; gf3Zoom.tilt.lat = gf3Zoom.tilt.lon = null;
	if (lastStatus) renderHosts(lastStatus); else gf3Draw();
}

function setRadius(km, moveHandle) {
	km = Math.max(50, Math.min(20000, parseInt(km, 10) || 50));
	cfg.radius = km;
	if (map) {
		radiusCircle.setRadius(km * 1000);
		if (moveHandle) radiusHandle.setLatLng(destPoint(cfg.lat, cfg.lon, km, 90));
	}
	document.getElementById("gf_radius_range").value = Math.min(km, 10000);
	document.getElementById("gf_radius").value = km;
	markDirty();
	if (lastStatus) renderHosts(lastStatus); else gf3Draw();
}

function markDirty() { document.getElementById("gf_dirty").style.display = ""; }

function searchPlace() {
	var q = document.getElementById("gf_search").value.trim();
	if (!q) return;
	fetch("https://nominatim.openstreetmap.org/search?format=json&limit=1&q=" + encodeURIComponent(q))
		.then(function (r) { return r.json(); })
		.then(function (j) {
			if (!j.length) { alert(T("Localita' non trovata", "Place not found")); return; }
			setHome(parseFloat(j[0].lat), parseFloat(j[0].lon), true);
			fitRadius();
		})
		.catch(function () { alert(T("Ricerca non disponibile", "Search not available")); });
}

/* ------------------------------ stato dal router ------------------------------ */
function loadStatus() {
	var s = document.createElement("script");
	s.src = GF_STATUS_URL + "?_=" + Date.now();
	s.onload = function () { s.parentNode.removeChild(s); if (window.gf_status) render(window.gf_status); };
	s.onerror = function () {
		s.parentNode.removeChild(s);
		document.getElementById("gf_daemon").innerHTML = "<span class='gf-stat gf-off'>" + T("Daemon non attivo", "Daemon not running") + "</span>";
	};
	document.head.appendChild(s);
}

function haversine(a1, o1, a2, o2) {
	var r = Math.PI / 180, dl = (a2 - a1) * r, dn = (o2 - o1) * r;
	var h = Math.pow(Math.sin(dl / 2), 2) + Math.cos(a1 * r) * Math.cos(a2 * r) * Math.pow(Math.sin(dn / 2), 2);
	return 2 * GF_R * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}

function render(st) {
	lastStatus = st;
	var age = Math.round(Date.now() / 1000 - st.time);
	var daemon = (age < 30) ? "<span class='gf-stat gf-on'>" + T("Daemon attivo", "Daemon running") + "</span>"
		: "<span class='gf-stat gf-off'>" + T("Daemon fermo da " + age + "s", "Daemon stopped for " + age + "s") + "</span>";
	document.getElementById("gf_daemon").innerHTML = daemon + " &nbsp;<span class='gf-stat'>" + T("Host bloccati: ", "Blocked hosts: ") +
		st.blocked + "</span> &nbsp;<span class='gf-stat'>v" + esc(st.ver) + "</span>" +
		/* avvio di Call of Duty: il daemon sospende i blocchi, altrimenti il gioco non entra */
		(st.grace > 0 && st.enabled ? " &nbsp;<span class='gf-stat gf-spec'>" + T("Avvio del gioco: blocchi in pausa ancora " + st.grace + " s",
			"Game starting: blocking paused for " + st.grace + " s") + "</span>" : "");
	axFoot(st, age < 30, typeof st.ms === "number" ? T("controlla le connessioni ogni " + st.every + " s, anche a pagina chiusa",
			"checks connections every " + st.every + " s, even with this page closed")
		: st.enabled ? T("nessun dispositivo scelto: non controlla le connessioni", "no device selected: not checking connections")
			: T("disattivato: non controlla le connessioni", "disabled: not checking connections"));
	renderDevices(st.devices || []);
	devsHeight();
	renderHosts(st);
}

/* report: how each server was judged. No distance, city or country: with the radius they would give the home away */
var GF_REPORT_ROWS = 60;
function gfReport() {
	var s = lastStatus, n = {}, k = gs("game", "cod"), out;
	if (!s) return ["No data from the daemon."];
	var hosts = (s.hosts || []).slice().sort(function (a, b) { return a[9] - b[9]; });
	hosts.forEach(function (h) { n[h[1]] = (n[h[1]] || 0) + 1; });
	out = ["filter " + (s.enabled ? "on" : "off") + ", mode " + s.mode + ", game " + k + (k === "custom" ? " (UDP " + (gs("ports", "") || "none") + ")" : "") +
			", radius " + gs("radius", "1500") + " km, also TCP " + (gs("tcp", "0") === "1" ? "yes" : "no"),
		"Ping Assist " + gs("ping", "0") + " ms, Ping Limit " + gs("pinglimit", "0") + " ms, filtered devices " + splitList(gs("devices", "")).length +
			", allow list " + splitList(gs("allow", "")).length + ", deny list " + splitList(gs("deny", "")).length,
		"blocked now " + s.blocked + ", Internet connection located " + (s.wan ? "yes" : "no") + ", last sample " + axMs(s.ms) + ", router load " + (s.load || "-"),
		"", "hosts in the last 10 minutes: " + hosts.length + (hosts.length ? " (" + Object.keys(n).sort().map(function (x) { return n[x] + " " + x; }).join(", ") + ")" : "")];
	if (!hosts.length) return out;
	out = out.concat(axTable([["decision", "type", "port", "located", "ping ms", "seen"]].concat(hosts.slice(0, GF_REPORT_ROWS).map(function (h) {
		return [h[1], h[10], h[11], h[6] === null ? "no" : "yes", h[8], axAgo(h[9]) + " ago"];
	}))));
	if (hosts.length > GF_REPORT_ROWS) out.push("... and " + (hosts.length - GF_REPORT_ROWS) + " older");
	return out.concat(["", "ping: ~ = last hop of the route that answers, - = not measured."]);
}

var GF_KINDS = { service: T("Servizi online", "Online services"), match: T("Server partita", "Match server"), server: "Server",
                 peer: T("Giocatore", "Player"), host: "Host" };
var GF_TABLE_ROWS = 10;

/* server della partita: scelto dal router (traffico continuo + piu' byte), visto negli ultimi 15 s */
function currentServers(hosts) {
	var m = hosts.filter(function (h) { return h[10] === "match" && h[9] < 15 && h[6] !== null; });
	m.sort(function (a, b) { return a[9] - b[9]; });
	return m.slice(0, 1);
}

function renderServerPanel(servers, hosts) {
	var el = document.getElementById("gf_server");
	if (!servers.length) {
		/* Ping Limit: server appena scartato perche' risponde troppo lentamente */
		var drop = hosts.filter(function (h) { return h[1] === "pinglimit" && h[9] < 15 && h[10] !== "peer"; })[0];
		el.innerHTML = drop
			? "&#9940; <b>" + T("Server scartato per ping alto:", "Server dropped for high ping:") + "</b> " + placeText(drop) + " &middot; ping " +
			  pingText(drop) + " &gt; " + cfg.pinglimit + " ms &middot; <span style='color:var(--muted)'>" +
			  T("il gioco cerchera' un'altra partita", "the game will look for another match") + "</span>"
			: "<span style='color:var(--muted)'>&#127918; " + T("Nessuna partita in corso", "No match in progress") + "</span>";
		return;
	}
	el.innerHTML = servers.map(function (h) {
		var d = Math.round(haversine(cfg.lat, cfg.lon, h[6], h[7]));
		return "&#127918; <b>" + T("Server della partita:", "Match server:") + "</b> " + placeText(h) + " &middot; " +
			d + " km &middot; ping " + pingText(h) +
			(h[1] === "pinglimit" ? " <b style='color:" + GF_COLORS.pinglimit + "'>" + T("(oltre il Ping Limit)", "(over the Ping Limit)") + "</b>" : "") +
			(h[12] ? " &middot; " + T("traffico ", "traffic ") + (Math.round(h[12] * 8 / 100) / 10) + " kbit/s" : "") +
			" &middot; <span style='color:var(--muted)'>" + esc(h[0]) + ":" + esc(h[11]) + "</span>";
	}).join("<br>");
}

function renderHosts(st) {
	var rows = [], hosts = (st.hosts || []).slice();
	hosts.sort(function (a, b) { return a[9] - b[9]; });
	if (hostLayer) hostLayer.clearLayers();
	var servers = currentServers(hosts);
	renderServerPanel(servers, hosts);
	if (hostLayer) servers.forEach(function (h) {
		/* tubo casa -> server con i pacchetti (blu verso casa, arancio verso il server) e indicatore evidenziato */
		var ll = [[cfg.lat, cfg.lon], [h[6], h[7]]];
		hostLayer.addLayer(L.polyline(ll, { color: "#0e1417", weight: 7, opacity: 0.75, interactive: false }));
		/* i livelli vengono ricreati a ogni aggiornamento: il ritardo negativo fa continuare le animazioni */
		var pk1 = L.polyline(ll, { color: "#59c3ff", weight: 3, dashArray: "1 13", lineCap: "round", className: "gf-pk", interactive: false }).addTo(hostLayer);
		var pk2 = L.polyline(ll, { color: "#ff8a3d", weight: 3, dashArray: "1 13", dashOffset: "7", lineCap: "round", className: "gf-pk rev", interactive: false }).addTo(hostLayer);
		[pk1, pk2].forEach(function (p) { var el = p.getElement && p.getElement(); if (el) el.style.animationDelay = gf3AnimS(1100); });
		var mk = L.marker([h[6], h[7]], { zIndexOffset: 800, interactive: false,
			icon: L.divIcon({ className: "gf-mk", html: gf3IconSvg("server", 16, "var(--accent)"), iconSize: [30, 30], iconAnchor: [15, 15] })
		});
		hostLayer.addLayer(mk.bindTooltip(esc(h[5].replace(/_/g, " ")) + " &middot; " + T("partita", "match") + (h[8] === "-" ? "" : " &middot; " + esc(h[8]) + " ms"),
			{ permanent: true, direction: "top", offset: [0, -16], className: "gf-server-tip" }));
		if (mk.getElement && mk.getElement()) mk.getElement().style.setProperty("--rd", gf3AnimS(2600));
	});
	hosts.forEach(function (h) {
		var ip = h[0], state = h[1], dist = h[2], dev = h[3], cc = h[4], city = h[5], lat = h[6], lon = h[7], rtt = h[8], age = h[9];
		var kind = GF_KINDS[h[10]] || "Host", rport = h[11] || "";
		/* anteprima: se il raggio e' stato cambiato ma non applicato, mostra lo stato previsto */
		var preview = "";
		if (lat !== null && ["inside", "outside", "blocked"].indexOf(state) >= 0) {
			var nd = Math.round(haversine(cfg.lat, cfg.lon, lat, lon));
			var nin = nd <= cfg.radius;
			if (nin && state !== "inside") preview = " &rarr; " + T("entrera'", "will enter");
			if (!nin && state === "inside") preview = " &rarr; " + T("uscira'", "will leave");
			dist = nd;
		}
		var color = GF_COLORS[state] || "#999";
		if (hostLayer && lat !== null) {
			var m = L.circleMarker([lat, lon], { radius: 6, color: "rgba(255,255,255,.75)", weight: 1.2, fillColor: color, fillOpacity: 0.95 });
			m.bindPopup("<b>" + esc(ip) + "</b><br>" + esc(city.replace(/_/g, " ")) + " (" + esc(cc) + ")<br>" +
				T("Distanza: ", "Distance: ") + (dist >= 0 ? dist + " km" : "?") + "<br>Ping: " + pingText(h) +
				"<br>" + T("Stato: ", "Status: ") + "<b style='color:" + color + "'>" + (GF_LABELS[state] || state) + "</b>" + preview + "<br>" +
				T("Tipo: ", "Type: ") + kind + " (" + T("porta ", "port ") + esc(rport) + ")<br>" + T("Dispositivo: ", "Device: ") + esc(dev) +
				"<br><br>" + actionButtons(ip));
			hostLayer.addLayer(m);
		}
		/* tabella: solo le connessioni piu' recenti (il CSV le contiene tutte) */
		if (rows.length < GF_TABLE_ROWS) rows.push("<tr><td><span class='gf-dot' style='background:" + color + "'></span>" + (GF_LABELS[state] || state) +
			preview + "</td><td>" + kind + "</td><td>" + esc(ip) + "</td><td>" + esc(city.replace(/_/g, " ")) + " " + esc(cc) + "</td><td>" +
			(dist >= 0 ? dist + " km" : "?") + "</td><td>" + (rtt === "-" ? "-" : esc(rtt) + " ms") + "</td><td>" +
			esc(dev) + "</td><td>" + (age < 10 ? T("ora", "now") : T(age + "s fa", age + "s ago")) + "</td><td>" + actionButtons(ip) + "</td></tr>");
	});
	if (hosts.length > GF_TABLE_ROWS)
		rows.push("<tr><td colspan='9' style='color:var(--muted)'>" + T("Mostrate le ultime " + GF_TABLE_ROWS + " di " + hosts.length +
			" connessioni degli ultimi 10 minuti. Usa \"Scarica CSV\" per l'elenco completo.",
			"Showing the last " + GF_TABLE_ROWS + " of " + hosts.length +
			" connections from the last 10 minutes. Use \"Download CSV\" for the full list.") + "</td></tr>");
	document.getElementById("gf_hosts_body").innerHTML = rows.length ? rows.join("") :
		"<tr><td colspan='9' style='color:var(--muted)'>" + T("Nessuna connessione rilevata. Avvia una partita sulla console.",
		"No connections detected. Start a match on the console.") + "</td></tr>";
	gf3Draw();
	gfMapCitiesSoon();
}

/* ------------------------------ esportazione CSV ------------------------------ */
function downloadCSV() {
	var hosts = (lastStatus && lastStatus.hosts) || [];
	if (!hosts.length) { alert(T("Nessuna connessione da esportare", "No connections to export")); return; }
	var now = Date.now();
	/* separatore ";" per Excel in italiano, "," per Excel in inglese */
	var sep = T(";", ",");
	/* un testo che inizia con = + - @ (anche a larghezza intera) sarebbe letto come formula: la citta' arriva da
	   ip-api via HTTP, quindi si mette un apostrofo davanti al segno. Vale anche dopo "," o ";", perche' il foglio
	   puo' usare un separatore diverso da sep. I numeri (es. longitudine negativa) e "--" (paese non noto)
	   restano invariati */
	function cell(v) {
		if (typeof v === "string" && v !== "--") v = v.replace(/((?:^|[;,\t\r\n])\s*)([=+\-@\uFF1D\uFF0B\uFF0D\uFF20])/g, "$1'$2");
		v = (v === null || v === undefined) ? "" : String(v); return /[";,\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v;
	}
	function ts(ms) { var d = new Date(ms), p = function (n) { return (n < 10 ? "0" : "") + n; };
		return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate()) + " " + p(d.getHours()) + ":" + p(d.getMinutes()) + ":" + p(d.getSeconds()); }
	var lines = [(GF_EN
		? ["Last seen", "Status", "Type", "IP", "Remote port", "City", "Country", "Latitude", "Longitude", "Distance km", "Ping ms", "Device"]
		: ["Ultimo contatto", "Stato", "Tipo", "IP", "Porta remota", "Citta", "Paese", "Latitudine", "Longitudine",
		   "Distanza km", "Ping ms", "Dispositivo"]).join(sep)];
	hosts.forEach(function (h) {
		var dist = (h[6] !== null) ? Math.round(haversine(cfg.lat, cfg.lon, h[6], h[7])) : "";
		lines.push([ts(now - h[9] * 1000), GF_LABELS[h[1]] || h[1], GF_KINDS[h[10]] || "Host", h[0], h[11],
			h[5].replace(/_/g, " "), h[4], h[6], h[7], dist, h[8] === "-" ? "" : h[8], h[3]].map(cell).join(sep));
	});
	/* BOM: Excel riconosce l'UTF-8 (lettere accentate) */
	var blob = new Blob(["﻿" + lines.join("\r\n")], { type: "text/csv;charset=utf-8" });
	var a = document.createElement("a");
	a.href = URL.createObjectURL(blob);
	a.download = T("geofilter_connessioni_", "geofilter_connections_") + ts(now).replace(/[: ]/g, "-") + ".csv";
	document.body.appendChild(a); a.click(); document.body.removeChild(a);
	setTimeout(function () { URL.revokeObjectURL(a.href); }, 1000);
}

/* ------------------------------ autolocalizzazione ------------------------------ */
function autoLocate() {
	var btn = document.getElementById("gf_locate_btn");
	function done() { btn.disabled = false; btn.value = T("Autolocalizza", "Locate me"); }
	function useWan() {
		var w = lastStatus && lastStatus.wan;
		if (w && typeof w.lat === "number") {
			setHome(w.lat, w.lon, true); fitRadius(); done();
			document.getElementById("gf_locate_info").innerHTML = T("Posizione stimata dalla connessione Internet: ",
				"Position estimated from the Internet connection: ") +
				esc(String(w.city).replace(/_/g, " ")) + " (" + esc(w.cc) + "). " + T("Trascina la casa per correggerla.", "Drag the home to correct it.");
			return;
		}
		/* ultimo tentativo direttamente dal browser */
		fetch("http://ip-api.com/json/?fields=status,lat,lon,city,countryCode").then(function (r) { return r.json(); })
			.then(function (j) {
				if (j.status !== "success") throw 0;
				setHome(j.lat, j.lon, true); fitRadius();
				document.getElementById("gf_locate_info").innerHTML = T("Posizione stimata: ", "Estimated position: ") + esc(j.city) + " (" + esc(j.countryCode) + ")";
			})
			.catch(function () { alert(T("Posizione non disponibile. Usa la ricerca o clicca sulla mappa.", "Position not available. Use the search or click on the map.")); })
			.then(done);
	}
	btn.disabled = true; btn.value = T("Ricerca...", "Locating...");
	/* il GPS/Wi-Fi del browser funziona solo su HTTPS */
	if (window.isSecureContext && navigator.geolocation) {
		navigator.geolocation.getCurrentPosition(function (p) {
			setHome(p.coords.latitude, p.coords.longitude, true); fitRadius(); done();
			document.getElementById("gf_locate_info").innerHTML = T("Posizione rilevata dal dispositivo (precisione ~",
				"Position from this device (accuracy ~") + Math.round(p.coords.accuracy) + " m)";
		}, useWan, { enableHighAccuracy: true, timeout: 10000 });
	} else useWan();
}

function actionButtons(ip) {
	var e = esc(ip), h = "";
	if (cfg.allow.indexOf(ip) < 0) h += "<button type='button' class='gf-btn gf-btn-allow' onclick=\"gfList('allow','" + e + "')\">" + T("Consenti", "Allow") + "</button> ";
	if (cfg.deny.indexOf(ip) < 0) h += "<button type='button' class='gf-btn gf-btn-deny' onclick=\"gfList('deny','" + e + "')\">" + T("Nega", "Deny") + "</button> ";
	if (cfg.allow.indexOf(ip) >= 0 || cfg.deny.indexOf(ip) >= 0)
		h += "<button type='button' class='gf-btn gf-btn-clear' onclick=\"gfList('clear','" + e + "')\">" + T("Rimuovi", "Remove") + "</button>";
	return h;
}

function gfList(which, ip) {
	cfg.allow = cfg.allow.filter(function (x) { return x !== ip; });
	cfg.deny = cfg.deny.filter(function (x) { return x !== ip; });
	if (which === "allow") cfg.allow.push(ip);
	if (which === "deny") cfg.deny.push(ip);
	document.getElementById("gf_allow").value = cfg.allow.join(", ");
	document.getElementById("gf_deny").value = cfg.deny.join(", ");
	applySettings();
}

var knownDevices = {};
function renderDevices(list) {
	var changed = false;
	list.forEach(function (d) { if (!knownDevices[d[0]] || knownDevices[d[0]].name !== d[2]) { knownDevices[d[0]] = { mac: d[1], name: d[2] }; changed = true; } });
	cfg.devices.forEach(function (ip) { if (!knownDevices[ip]) { knownDevices[ip] = { mac: "", name: T("(manuale)", "(manual)") }; changed = true; } });
	if (!changed && document.getElementById("gf_devices").childNodes.length) return;
	var ips = Object.keys(knownDevices).sort(function (a, b) {
		var pa = a.split(".").map(Number), pb = b.split(".").map(Number);
		for (var i = 0; i < 4; i++) if (pa[i] !== pb[i]) return pa[i] - pb[i];
		return 0;
	});
	document.getElementById("gf_devices").innerHTML = ips.map(function (ip) {
		var d = knownDevices[ip];
		return "<label><input type='checkbox' class='gf-devchk' value='" + esc(ip) + "'" +
			(cfg.devices.indexOf(ip) >= 0 ? " checked" : "") + " onchange='gfDevChange()'> " +
			esc(d.name === "*" ? T("Sconosciuto", "Unknown") : d.name) + " <span style='color:var(--muted)'>" + esc(ip) + "</span></label>";
	}).join("");
	devsHeight();
}

/* elenco dispositivi alto al massimo GF_DEV_LINES righe, le altre con lo scorrimento */
var GF_DEV_LINES = 5;
function devsHeight() {
	var w = document.getElementById("gf_devices"), c = w.children, tops = [];
	for (var i = 0; i < c.length; i++) if (tops.indexOf(c[i].offsetTop) < 0) tops.push(c[i].offsetTop);
	/* offsetTop tutti 0 = pagina non ancora disegnata: una sola riga, nessun limite */
	w.style.maxHeight = tops.length > GF_DEV_LINES ? tops[GF_DEV_LINES] + "px" : "none";
}
var gfResizeT = 0;
window.addEventListener("resize", function () { clearTimeout(gfResizeT); gfResizeT = setTimeout(devsHeight, 200); });

function gfDevChange() {
	cfg.devices = [];
	var c = document.querySelectorAll(".gf-devchk");
	for (var i = 0; i < c.length; i++) if (c[i].checked) cfg.devices.push(c[i].value);
	markDirty();
}

function addManualDevice() {
	var ip = document.getElementById("gf_newdev").value.trim();
	if (!/^(\d{1,3}\.){3}\d{1,3}$/.test(ip)) { alert(T("Indirizzo IP non valido", "Invalid IP address")); return; }
	if (cfg.devices.indexOf(ip) < 0) cfg.devices.push(ip);
	knownDevices[ip] = knownDevices[ip] || { mac: "", name: T("(manuale)", "(manual)") };
	document.getElementById("gf_devices").innerHTML = "";
	renderDevices([]);
	document.getElementById("gf_newdev").value = "";
	markDirty();
}

/* ------------------------------ salvataggio ------------------------------ */
function applySettings(actionScript) {
	var lat = parseFloat(document.getElementById("gf_lat").value);
	var lon = parseFloat(document.getElementById("gf_lon").value);
	var rad = parseInt(document.getElementById("gf_radius").value, 10);
	var ping = intField("gf_ping");
	if (isNaN(lat) || lat < -90 || lat > 90 || isNaN(lon) || lon < -180 || lon > 180) { alert(T("Coordinate non valide", "Invalid coordinates")); return false; }
	if (isNaN(rad) || rad < 50 || rad > 20000) { alert(T("Il raggio deve essere tra 50 e 20000 km", "The radius must be between 50 and 20000 km")); return false; }
	if (ping < 0 || ping > 500) { alert(T("Ping Assist deve essere tra 0 e 500 ms", "Ping Assist must be between 0 and 500 ms")); return false; }
	var plim = intField("gf_pinglimit");
	if (plim !== 0 && (plim < 10 || plim > 500)) { alert(T("Ping Limit deve essere 0 (spento) oppure tra 10 e 500 ms", "Ping Limit must be 0 (off) or between 10 and 500 ms")); return false; }
	var game = document.getElementById("gf_game").value;
	var ports = document.getElementById("gf_ports").value.replace(/\s+/g, "").replace(/:/g, "-");
	if (game === "custom") {
		var perr = validatePorts(ports);
		if (perr) { alert(perr); return false; }
	}
	cfg.allow = uniq(splitList(document.getElementById("gf_allow").value));
	cfg.deny = uniq(splitList(document.getElementById("gf_deny").value)).filter(function (x) { return cfg.allow.indexOf(x) < 0; });
	if (!cfg.devices.length && document.getElementById("gf_enable").checked) {
		if (!confirm(T("Nessun dispositivo selezionato: il filtro non bloccherà nulla. Continuare?", "No device selected: the filter will not block anything. Continue?"))) return false;
	}
	var changes = {
		geofilter_enabled: document.getElementById("gf_enable").checked ? "1" : "0",
		geofilter_mode: document.getElementById("gf_mode").value,
		geofilter_lat: String(lat),
		geofilter_lon: String(lon),
		geofilter_radius: String(rad),
		geofilter_ping: String(ping),
		geofilter_pinglimit: String(plim),
		geofilter_tcp: document.getElementById("gf_tcp").checked ? "1" : "0",
		geofilter_game: game,
		geofilter_ports: ports,
		geofilter_devices: cfg.devices.join(","),
		geofilter_allow: cfg.allow.join(","),
		geofilter_deny: cfg.deny.join(",")
	};
	if (JSON.stringify(Object.assign({}, custom_settings, changes)).length > 7900) { alert(T("Liste troppo lunghe", "Lists too long")); return false; }
	submitSettings(changes, actionScript);
	return true;
}

/* custom_settings e' un file solo per tutti gli addon e il router lo riscrive intero: prima di
   salvare si rileggono i valori attuali (questa stessa pagina) e si cambiano solo le chiavi in
   "changes", cosi' una scheda aperta da tempo non annulla le modifiche fatte altrove.
   Se la rilettura non riesce si usano i valori letti all'apertura. Stessa funzione nei tre addon. */
var pending = null;   /* modifiche del salvataggio in corso: un secondo salvataggio si aggiunge a queste */
function freshSettings(changes, cb) {
	if (pending) { Object.assign(pending, changes); return; }
	pending = Object.assign({}, changes);
	var x = new XMLHttpRequest();
	x.onloadend = function () {
		var out = custom_settings;
		try {
			var m = x.status === 200 && /var custom_settings = (\{[\s\S]*?\});[ \t]*\r?\n/.exec(x.responseText);
			if (m) out = JSON.parse(m[1]);
		} catch (e) { if (window.console) console.error("settings:", e); }
		Object.assign(out, pending);
		pending = null;
		cb(out);
	};
	x.open("GET", window.location.pathname + "?_=" + Date.now(), true);
	x.timeout = 5000;
	x.send();
}
function submitSettings(changes, actionScript) {
	freshSettings(changes, function (cs) {
		document.getElementById("amng_custom").value = JSON.stringify(cs);
		document.form.action_script.value = actionScript || "restart_geofilter";
		document.form.current_page.value = window.location.pathname.substring(1);
		document.form.next_page.value = window.location.pathname.substring(1);
		if (typeof showLoading === "function") showLoading();
		document.form.submit();
	});
}

function validatePorts(p) {
	if (!/^\d+(-\d+)?(,\d+(-\d+)?)*$/.test(p)) return T("Porte non valide. Esempio: 3074-3079,9000", "Invalid ports. Example: 3074-3079,9000");
	var parts = p.split(","), slots = 0;
	for (var i = 0; i < parts.length; i++) {
		var ab = parts[i].split("-").map(Number);
		if (ab.some(function (x) { return x < 1 || x > 65535; })) return T("Le porte devono essere tra 1 e 65535", "Ports must be between 1 and 65535");
		if (ab.length === 2 && ab[0] >= ab[1]) return T("Intervallo non valido: ", "Invalid range: ") + parts[i];
		slots += ab.length;
	}
	if (slots > 15) return T("Troppe porte: massimo 15 (un intervallo conta 2)", "Too many ports: max 15 (a range counts as 2)");
	return "";
}

function updateGameUI() {
	var g = document.getElementById("gf_game").value;
	/* l'esenzione Demonware riguarda Call of Duty: la si cita solo dove puo' servire */
	document.getElementById("gf_game_info").innerHTML = GF_GAMES[g].info + (GF_GAMES[g].svc ? " " + GF_SVC_INFO : "");
	document.getElementById("gf_ports_row").style.display = (g === "custom") ? "" : "none";
	document.getElementById("gf_tcp_row").style.display = (g === "all") ? "" : "none";
	updateModeBadge();
}

/* Spegnere una funzione la applica subito: il riavvio (restart_geofilter) svuota
   l'intera lista dei bloccati, quindi tutti i server vengono sbloccati.
   Se c'erano altre modifiche non applicate si salvano insieme (applySettings);
   se non sono valide si salva comunque lo spegnimento, da solo: un errore in un
   altro campo non deve impedire di spegnere. */
function isDirty() { return document.getElementById("gf_dirty").style.display !== "none"; }

function switchOffNow(key, hadEdits) {
	if (hadEdits && applySettings()) return;
	var changes = {};
	changes["geofilter_" + key] = "0";
	submitSettings(changes);
}

function toggleEnable(chk) {
	var hadEdits = isDirty();
	updateModeBadge();
	markDirty();
	if (!chk.checked) switchOffNow("enabled", hadEdits);
}

function pingLimitChange(el) {
	var hadEdits = isDirty();
	updateModeBadge();
	markDirty();
	if (intField(el.id) === 0 && cfg.pinglimit > 0) switchOffNow("pinglimit", hadEdits);
}

function flushBlocks() {
	if (!confirm(T("Sbloccare subito tutti gli host bloccati temporaneamente?", "Unblock all temporarily blocked hosts now?"))) return;
	applySettings("restart_geofilterflush");
}

/* legenda costruita dagli stessi colori ed etichette di mappa e tabella */
var GF_LEGEND_NOTES = { service: T(" (mai bloccato)", " (never blocked)"), outside: T(" (spettatore)", " (spectator)") };
function renderLegend() {
	document.getElementById("gf_legend").innerHTML = Object.keys(GF_COLORS).filter(function (k) { return k !== "unknown"; })
		.map(function (k) {
			return "<span><span class='gf-dot' style='background:" + GF_COLORS[k] + "'></span>" + GF_LABELS[k] + (GF_LEGEND_NOTES[k] || "") + "</span>";
		}).join("");
}

/* Arteria skin: the router's own theme (rog_support / tuf_support from state.js), as Arteria picks it */
function axTheme() {
	var t = "";
	try { t = window.rog_support ? "rog" : (window.tuf_support ? "tuf" : ""); } catch (e) { /* no firmware globals: the standard theme */ }
	if (t) document.getElementById("ax").className += " th-" + t;
	/* credit line: Italian if the router is in Italian, English otherwise (as the rest of the page) */
	var it = (document.getElementById("preferred_lang") || {}).value === "IT", a = "<a href='https://github.com/IfSugar/arteria' target='_blank' rel='noopener'>Arteria</a>";
	document.getElementById("ax_credit").innerHTML = it ? "Grafica basata su " + a + " di Iva Antonova &middot; licenza MIT" : "Look based on " + a + " by Iva Antonova &middot; MIT License";
	return t;
}

/* Footer and report at the bottom of the page, as in Arteria. The same block is in geofilter.asp,
   netmon.asp and gamemode.asp: change all three together. The report is always in English and holds no
   names, addresses or home position, so it can be pasted into a GitHub issue. */
var AX_REPO = "https://github.com/Uncle-Disturbo/router-geofilter";
var AX_ROUTER = { model: "<% nvram_get("odmpid"); %>" || "<% nvram_get("productid"); %>", fw: "<% nvram_get("firmver"); %>".replace(/\./g, "") +
	".<% nvram_get("buildno"); %>_<% nvram_get("extendno"); %>" };
var axF = null;
/* o: name, it (true = Italian), btn and title (the report's button and heading), report(): its lines */
function axFootInit(o) {
	axF = o;
	o.head = o.name;
	document.getElementById("ax_foot").innerHTML = "<div class='ax-foot'><span id='ax_foot_tx'>" + o.name + "</span><span class='ax-foot-r'>" +
		"<button type='button' class='ax-link' id='ax_rep_btn' aria-controls='ax_report' aria-expanded='false'>" + o.btn + "</button>" +
		"<a href='" + AX_REPO + "' target='_blank' rel='noopener noreferrer'>GitHub</a></span></div>" +
		"<div class='ax-report' id='ax_report' role='region' aria-labelledby='ax_rep_title' style='display:none'><div class='ax-rep-head'>" +
		"<span id='ax_rep_title'>" + o.title + "</span>" +
		"<button type='button' class='ax-link' id='ax_rep_copy'>" + (o.it ? "Copia" : "Copy") + "</button>" +
		"<button type='button' class='ax-link' id='ax_rep_close'>" + (o.it ? "Chiudi" : "Close") + "</button></div>" +
		"<textarea id='ax_rep_tx' readonly spellcheck='false' aria-labelledby='ax_rep_title'></textarea></div>";
	var rep = document.getElementById("ax_report"), tx = document.getElementById("ax_rep_tx"), btn = document.getElementById("ax_rep_btn"),
		copy = document.getElementById("ax_rep_copy"), copyTx = copy.innerHTML;
	function show(on) {
		rep.style.display = on ? "" : "none";
		btn.setAttribute("aria-expanded", on ? "true" : "false");
		if (!on) { btn.focus(); return; }
		copy.innerHTML = copyTx;
		tx.value = [o.head + " \u00b7 " + (AX_ROUTER.model || "router") + " \u00b7 firmware " + AX_ROUTER.fw +
			(o.time ? " \u00b7 data written " + axAgo(Date.now() / 1000 - o.time) + " ago" : "")].concat(o.report().map(axScrub)).join("\n");
		tx.focus(); tx.setSelectionRange(0, 0); tx.scrollTop = tx.scrollLeft = 0;
		if (rep.scrollIntoView) rep.scrollIntoView({ block: "nearest" });
	}
	btn.onclick = function () { show(rep.style.display === "none"); };
	document.getElementById("ax_rep_close").onclick = function () { show(false); };
	rep.onkeydown = function (e) { if (e.key === "Escape") { e.stopPropagation(); show(false); } };
	/* the router's page is plain http: navigator.clipboard does not exist there */
	copy.onclick = function () {
		var ok = false;
		tx.focus(); tx.select();
		try { ok = document.execCommand("copy"); } catch (e) { /* the text stays selected: Ctrl+C */ }
		copy.innerHTML = ok ? (o.it ? "Copiato" : "Copied") : (o.it ? "Premi Ctrl+C" : "Press Ctrl+C");
	};
}
/* s: status.js; alive: the daemon is writing it; what: what the daemon does, in words */
function axFoot(s, alive, what) {
	var it = axF.it, t = axF.head = axF.name + " " + s.ver;
	axF.time = s.time;
	if (!alive) { t += " \u00b7 " + (it ? "daemon fermo" : "daemon not running"); axF.head += " \u00b7 daemon not running"; }
	else if (s.every) {   /* not there yet: the page is new and the daemon still the old one (during an update) */
		t += " \u00b7 " + what;
		if (typeof s.ms === "number") t += " \u00b7 " + (it ? "ultimo campione " : "last sample ") + axMs(s.ms);
		if (s.load) t += " \u00b7 " + (it ? "carico del router " : "router load ") + s.load;
	}
	document.getElementById("ax_foot_tx").textContent = t;
}
function axMs(v) { return typeof v !== "number" ? "-" : v > 0 ? v + " ms" : "< 10 ms"; }   /* /proc/uptime counts in 10 ms steps */
/* IPv4 and IPv6 addresses and MACs, if one ever gets into a line (a failed iptables command, for example) */
function axScrub(l) {
	return l.replace(/\d{1,3}(\.\d{1,3}){3}(\/\d+(\.\d+){0,3})?/g, "[ip]").replace(/([0-9a-f]{2}[:-]){5}[0-9a-f]{2}/gi, "[mac]")
		.replace(/[0-9a-f]{0,4}(:[0-9a-f]{0,4}){2,7}(\/\d+)?/gi, "[ip]");
}
/* rows of cells -> lines with aligned columns; the first row is the heading */
function axTable(rows) {
	var w = [];
	function tx(c) { return c === null || c === undefined || c === "" ? "-" : String(c); }
	rows.forEach(function (r) { r.forEach(function (c, i) { w[i] = Math.max(w[i] || 0, tx(c).length); }); });
	return rows.map(function (r) {
		return r.map(function (c, i) { c = tx(c); return i === r.length - 1 ? c : c + new Array(w[i] - c.length + 3).join(" "); }).join("");
	});
}
function axAgo(s) { s = Math.max(0, Math.round(s)); return s < 120 ? s + " s" : s < 3600 ? Math.round(s / 60) + " min" : s < 172800 ? (s / 3600).toFixed(1) + " h" : Math.round(s / 86400) + " d"; }
function axNum(v, d) { return typeof v === "number" ? v.toFixed(d) : "-"; }

function initial() {
	/* un errore nel menu Asus non deve bloccare il Geo-Filter */
	try { if (typeof show_menu === "function") show_menu(); } catch (e) { if (window.console) console.error("show_menu:", e); }
	axTheme();
	axFootInit({ name: "Geo-Filter", it: !GF_EN, btn: T("Rapporto server", "Server report"), report: gfReport,
		title: T("Rapporto server &middot; come &egrave; stato giudicato ogni server &middot; senza nomi, IP o posizione di casa",
			"Server report &middot; how each server was judged &middot; no names, IPs or home position") });
	translatePage();
	loadConfig();
	document.getElementById("gf_enable").checked = cfg.enabled;
	document.getElementById("gf_mode").value = cfg.mode;
	document.getElementById("gf_lat").value = cfg.lat;
	document.getElementById("gf_lon").value = cfg.lon;
	document.getElementById("gf_radius").value = cfg.radius;
	document.getElementById("gf_radius_range").value = Math.min(cfg.radius, 10000);
	document.getElementById("gf_ping").value = cfg.ping;
	document.getElementById("gf_pinglimit").value = cfg.pinglimit;
	document.getElementById("gf_tcp").checked = cfg.tcp;
	document.getElementById("gf_allow").value = cfg.allow.join(", ");
	document.getElementById("gf_deny").value = cfg.deny.join(", ");
	/* menu dei giochi costruito da GF_GAMES */
	document.getElementById("gf_game").innerHTML = Object.keys(GF_GAMES).map(function (k) {
		return "<option value='" + k + "'>" + esc(GF_GAMES[k].name) + "</option>";
	}).join("");
	document.getElementById("gf_game").value = cfg.game;
	document.getElementById("gf_ports").value = cfg.ports;
	updateGameUI();
	renderLegend();
	try { initMap(); } catch (e) {
		map = null;
		document.getElementById("gf_map").innerHTML = "<div style='padding:40px;color:#fff;text-align:center'>" + T("Errore mappa: ", "Map error: ") + esc(e.message) + "</div>";
	}
	renderDevices([]);
	gf3Init();
	document.getElementById("gf_dirty").style.display = "none";
	loadStatus();
	setInterval(loadStatus, 3000);
}

/* ------------------------------ viste 3D: mappa inclinata e globo ------------------------------
   Stile di Arteria: icone a linea 24x24 (tratto 1.7), etichette scure, tubi con i pacchetti
   (blu verso la casa, arancio verso il server). Le coste sono Natural Earth 1:110m (pubblico dominio)
   dal pacchetto world-atlas su jsDelivr, scaricate solo alla prima apertura di una vista 3D.
   Le viste mostrano soltanto: casa e raggio si cambiano con la vista Mappa, la ricerca o la barra. */
/* zoom e centro delle viste 3D (il centro della mappa inclinata: null = la casa) */
/* coste gia' proiettate (vedi gf3Tilt e gf3Globe) */
var gf3TiltCache = null, gf3GlobeCache = null;
/* globo all'inizio: centrato sulla casa, visto un po' da sud */
function gf3HomeRot() { return { lat: Math.max(-60, Math.min(60, cfg.lat + 12)), lon: cfg.lon }; }
var gf3Zoom = { tilt: { z: 1, lat: null, lon: null }, globe: { z: 1 } }, gf3TiltGeo = null, gf3Active = false, gf3HintT = 0;
var gfView = "map", gf3Land = null, gf3Bord = [], gf3LandState = "", gf3Pick = "", gf3Rot = null, gf3Raf = 0, gf3Drag = null;
/* terre e stati (Natural Earth 1:110m): le coste e i confini delle tre mappe, stile "costa al neon" */
var GF3_LAND_URL = "https://cdn.jsdelivr.net/npm/world-atlas@2.0.2/countries-110m.json";
function gf3rr(x, y, w, h, r) { return "M" + (x + r) + " " + y + "h" + (w - 2 * r) + "a" + r + " " + r + " 0 0 1 " + r + " " + r + "v" + (h - 2 * r) +
	"a" + r + " " + r + " 0 0 1 -" + r + " " + r + "h-" + (w - 2 * r) + "a" + r + " " + r + " 0 0 1 -" + r + " -" + r + "v-" + (h - 2 * r) + "a" + r + " " + r + " 0 0 1 " + r + " -" + r + "z"; }
var GF3_ICON = {
	home: "M4 11l8-7 8 7M6.5 9.5V20h11V9.5M10 20v-5h4v5",
	server: gf3rr(4, 3, 16, 7, 2) + gf3rr(4, 14, 16, 7, 2) + "M8 6.5h.01M8 17.5h.01M12 6.5h5M12 17.5h5",
	pad: "M7 9h10a4.5 4.5 0 0 1 4.4 5.4l-.4 2a2.6 2.6 0 0 1-4.6 1L15 15H9l-1.4 2.4a2.6 2.6 0 0 1-4.6-1l-.4-2A4.5 4.5 0 0 1 7 9zM8 11.5v3M6.5 13h3M15.5 12.5h.01M17.5 14h.01",
	shield: "M12 3l7 3v5.5c0 4.6-3.2 8-7 9.5-3.8-1.5-7-4.9-7-9.5V6zM9 12l2.2 2.2L15.5 10",
	map: "M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14",
	tilt: "M3 17l6-10h12l-6 10zM8 13h8",
	globe: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c2.5 2.6 3.7 5.6 3.7 9s-1.2 6.4-3.7 9c-2.5-2.6-3.7-5.6-3.7-9S9.5 5.6 12 3z"
};
function gf3f(n) { return n.toFixed(1); }
/* colore d'accento del tema (giallo, rosso ROG, ambra TUF) come valore, per Leaflet */
function gfAccent() {
	var v = "";
	try { v = getComputedStyle(document.getElementById("ax")).getPropertyValue("--accent").trim(); } catch (e) { /* tema standard */ }
	return v || "#ffcc00";
}
/* icona Arteria come <svg> a se', per i marcatori Leaflet */
function gf3IconSvg(name, size, col) {
	return "<svg width='" + size + "' height='" + size + "' viewBox='0 0 24 24' aria-hidden='true' style='display:block'><path d='" + GF3_ICON[name] +
		"' style='fill:none;stroke:" + col + ";stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round'/></svg>";
}
function gf3Ic(name, x, y, size, col) {
	return "<g transform='translate(" + gf3f(x - size / 2) + " " + gf3f(y - size / 2) + ") scale(" + (size / 24) + ")'><path d='" + GF3_ICON[name] +
		"' style='fill:none;stroke:" + col + ";stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round' vector-effect='non-scaling-stroke'/></g>";
}
function gf3Path(pts, close) { return "M" + pts.map(function (p) { return gf3f(p[0]) + " " + gf3f(p[1]); }).join("L") + (close ? "Z" : ""); }
function gf3Pip(x, y, poly) {
	var c = false;
	for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
		var xi = poly[i][0], yi = poly[i][1], xj = poly[j][0], yj = poly[j][1];
		if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
	}
	return c;
}
function gf3Bear(a1, o1, a2, o2) {
	var D = Math.PI / 180, p1 = a1 * D, p2 = a2 * D, dn = (o2 - o1) * D;
	return Math.atan2(Math.sin(dn) * Math.cos(p2), Math.cos(p1) * Math.sin(p2) - Math.sin(p1) * Math.cos(p2) * Math.cos(dn));
}
/* raggio terrestre e longitudini: un solo posto per tutte le mappe */
var GF_R = 6371;
/* la stessa longitudine spostata di multipli di 360 gradi, il piu' vicino possibile a ref */
function gfLonNear(lon, ref) { return lon - Math.round((lon - ref) / 360) * 360; }
/* punti [lat, lon] con le longitudini continue (il primo vicino a ref): una costa che attraversa
   l'antimeridiano non salta da un lato all'altro. closePole: un anello che gira attorno a un polo
   (finisce a 360 gradi dall'inizio) si chiude passando per il polo, non con una linea dritta */
function gfUnwrap(pts, ref, closePole) {
	var out = [], prev = null, top = -90, bot = 90;
	pts.forEach(function (p) {
		var lo = gfLonNear(p[1], prev === null ? ref : prev);
		out.push([p[0], lo]); prev = lo; top = Math.max(top, p[0]); bot = Math.min(bot, p[0]);
	});
	if (closePole && out.length > 1 && Math.abs(out[out.length - 1][1] - out[0][1]) > 180) {
		var pole = top > -bot ? 90 : -90;
		out.push([pole, out[out.length - 1][1]], [pole, out[0][1]]);
	}
	return out;
}
function gf3Dest(lat, lon, d, b) {
	var D = Math.PI / 180, p1 = lat * D, dr = d / GF_R, p2 = Math.asin(Math.sin(p1) * Math.cos(dr) + Math.cos(p1) * Math.sin(dr) * Math.cos(b));
	return [p2 / D, lon + Math.atan2(Math.sin(b) * Math.sin(dr) * Math.cos(p1), Math.cos(dr) - Math.sin(p1) * Math.sin(p2)) / D];
}
/* TopoJSON (world-atlas) -> anelli [lon,lat] con il loro riquadro */
function gf3Rings(topo) {
	var tr = topo.transform, arcs = topo.arcs.map(function (a) {
		var x = 0, y = 0;
		return a.map(function (p) {
			if (!tr) return p;
			x += p[0]; y += p[1];
			return [x * tr.scale[0] + tr.translate[0], y * tr.scale[1] + tr.translate[1]];
		});
	});
	var rings = [];
	function arc(i) { return i < 0 ? arcs[~i].slice().reverse() : arcs[i]; }
	var gid = 0;
	/* g: poligono di appartenenza, h: buco (lago, mare interno) dentro il primo anello del poligono */
	function ring(r, k) {
		var out = [];
		r.forEach(function (i, k) { var a = arc(i); out = out.concat(k ? a.slice(1) : a); });
		var b = [180, 90, -180, -90];
		out.forEach(function (p) { b[0] = Math.min(b[0], p[0]); b[1] = Math.min(b[1], p[1]); b[2] = Math.max(b[2], p[0]); b[3] = Math.max(b[3], p[1]); });
		rings.push({ p: out, b: b, g: gid, h: k > 0 });
	}
	function geom(g) {
		if (g.type === "GeometryCollection") g.geometries.forEach(geom);
		else if (g.type === "Polygon") { gid++; g.arcs.forEach(ring); }
		else if (g.type === "MultiPolygon") g.arcs.forEach(function (p) { gid++; p.forEach(ring); });
	}
	geom(topo.objects.land);
	/* confini: archi in comune fra due stati */
	var use = {};
	function cnt(x) { if (Array.isArray(x)) x.forEach(cnt); else { var k = x < 0 ? ~x : x; use[k] = (use[k] || 0) + 1; } }
	if (topo.objects.countries) topo.objects.countries.geometries.forEach(function (g) { cnt(g.arcs); });
	gf3Bord = Object.keys(use).filter(function (k) { return use[k] > 1; }).map(function (k) { return arcs[k]; });
	return rings;
}
function gf3LoadLand() {
	if (gf3LandState) return;
	gf3LandState = "loading";
	gfMapMsg(T("Carico le coste...", "Loading coastlines..."));
	fetch(GF3_LAND_URL).then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
		.then(function (topo) { gf3Land = gf3Rings(topo); gf3LandState = "ok"; gfMapMsg(""); gfMapGeo(); gfMapCitiesSoon(); gf3Draw(); })
		.catch(function () {
			gf3LandState = "error"; gf3Draw();
			/* senza coste la mappa piatta resterebbe vuota: si torna alle tessere di OpenStreetMap */
			if (map) L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", { attribution: "&copy; OpenStreetMap contributors", maxZoom: 9, className: "gf-tiles" }).addTo(map);
			gfMapMsg(T("Coste non disponibili (cdn.jsdelivr.net non raggiungibile): mappa OpenStreetMap", "Coastlines unavailable (cdn.jsdelivr.net unreachable): OpenStreetMap map"));
		});
}
/* Citta' principali di ogni stato (Natural Earth 1:50m, pubblico dominio): la capitale e le piu' grandi,
   fino a 5 per i paesi grandi. [nome, lat, lon, capitale]; gia' in ordine di importanza. */
var GF_CITIES = [["Tokyo",35.69,139.75,1],["Mexico City",19.44,-99.13,1],["Dhaka",23.73,90.41,1],["Buenos Aires",-34.6,-58.4,1],["Cairo",30.05,31.25,1],["Beijing",39.93,116.39,1],["Manila",14.61,120.98,1],["Moscow",55.75,37.61,1],["Paris",48.87,2.33,1],["Seoul",37.57,127.0,1],["Jakarta",-6.17,106.83,1],["London",51.5,-0.12,1],["Lima",-12.05,-77.05,1],["Tehran",35.67,51.42,1],["Kinshasa",-4.33,15.31,1],["Bogota",4.6,-74.09,1],["Taipei",25.04,121.57,1],["Bangkok",13.75,100.51,1],["Santiago",-33.45,-70.67,1],["Madrid",40.4,-3.69,1],["Singapore",1.29,103.85,1],["Luanda",-8.84,13.23,1],["Baghdad",33.34,44.39,1],["Khartoum",15.59,32.53,1],["Riyadh",24.64,46.77,1],["Hanoi",21.04,105.85,1],["Washington,  D.C.",38.9,-77.01,1],["Abidjan",5.32,-4.04,1],["Ankara",39.93,32.86,1],["Brasília",-15.78,-47.92,1],["Berlin",52.52,13.4,1],["Algiers",36.77,3.05,1],["Rome",41.9,12.48,1],["Pyongyang",39.02,125.75,1],["Kabul",34.52,69.18,1],["Athens",37.99,23.73,1],["Cape Town",-33.92,18.43,1],["Addis Ababa",9.04,38.7,1],["Nairobi",-1.28,36.81,1],["Caracas",10.5,-66.92,1],["Dar es Salaam",-6.8,39.27,1],["Lisbon",38.72,-9.15,1],["Kyiv",50.44,30.51,1],["Dakar",14.72,-17.48,1],["Damascus",33.5,36.3,1],["Tunis",36.8,10.18,1],["Vienna",48.2,16.36,1],["Tripoli",32.89,13.18,1],["Tashkent",41.31,69.29,1],["Havana",23.13,-82.37,1],["Santo Domingo",18.47,-69.9,1],["Baku",40.4,49.86,1],["Accra",5.55,-0.22,1],["Kuwait City",29.37,47.98,1],["Sanaa",15.36,44.2,1],["Port-au-Prince",18.54,-72.34,1],["Bucharest",44.44,26.1,1],["Asunción",-25.29,-57.64,1],["Beirut",33.87,35.51,1],["Minsk",53.9,27.56,1],["Brussels",50.84,4.33,1],["Rabat",34.03,-6.84,1],["Warsaw",52.25,21.0,1],["Antananarivo",-18.91,47.51,1],["Quito",-0.21,-78.5,1],["Budapest",47.5,19.08,1],["Yaoundé",3.87,11.51,1],["La Paz",-16.5,-68.15,1],["Abuja",9.09,7.53,1],["Harare",-17.82,31.04,1],["Montevideo",-34.86,-56.17,1],["Bamako",12.65,-8.0,1],["Conakry",9.53,-13.68,1],["Phnom Penh",11.55,104.91,1],["Lomé",6.13,1.22,1],["Doha",25.29,51.53,1],["Maputo",-25.95,32.59,1],["Kuala Lumpur",3.17,101.7,1],["San Salvador",13.71,-89.2,1],["Kampala",0.32,32.58,1],["Brazzaville",-4.26,15.28,1],["Lusaka",-15.41,28.28,1],["Panama City",8.97,-79.53,1],["San José",9.94,-84.09,1],["Stockholm",59.35,18.1,1],["Sofia",42.69,23.31,1],["Prague",50.09,14.46,1],["Ottawa",45.42,-75.7,1],["Ouagadougou",12.37,-1.53,1],["Helsinki",60.18,24.93,1],["Belgrade",44.82,20.47,1],["Tbilisi",41.73,44.79,1],["Mogadishu",2.07,45.36,1],["Yerevan",40.18,44.51,1],["Dushanbe",38.56,68.77,1],["København",55.68,12.56,1],["Amman",31.95,35.93,1],["Dublin",53.34,-6.25,1],["Monrovia",6.31,-10.8,1],["Amsterdam",52.35,4.91,1],["Jerusalem",31.78,35.21,1],["Guatemala City",14.62,-90.53,1],["N'Djamena",12.12,15.05,1],["Tegucigalpa",14.1,-87.22,1],["Kingston",17.98,-76.77,1],["Naypyidaw",19.77,96.12,1],["Niamey",13.52,2.11,1],["Djibouti",11.6,43.15,1],["Managua",12.15,-86.27,1],["Kathmandu",27.72,85.31,1],["Tirana",41.33,19.82,1],["Ulaanbaatar",47.92,106.91,1],["Kigali",-1.95,30.06,1],["Bishkek",42.88,74.58,1],["Oslo",59.92,10.75,1],["Bangui",4.37,18.56,1],["Freetown",8.47,-13.24,1],["Islamabad",33.7,73.16,1],["Cotonou",6.4,2.52,1],["Vientiane",17.97,102.6,1],["Nouakchott",18.09,-15.98,1],["Riga",56.95,24.1,1],["Ashgabat",37.95,58.38,1],["Muscat",23.61,58.59,1],["Zagreb",45.8,16.0,1],["Sarajevo",43.85,18.38,1],["Chișinău",47.01,28.86,1],["Lilongwe",-13.98,33.78,1],["Asmara",15.33,38.93,1],["Port Louis",-20.17,57.5,1],["Abu Dhabi",24.47,54.37,1],["Libreville",0.39,9.46,1],["Manama",26.24,50.58,1],["Vilnius",54.68,25.32,1],["Skopje",42.0,21.43,1],["Hargeisa",9.56,44.07,1],["Pristina",42.67,21.17,1],["Bratislava",48.15,17.12,1],["Bissau",11.87,-15.6,1],["Wellington",-41.3,174.78,1],["Tallinn",59.43,24.73,1],["Valletta",35.9,14.51,1],["Maseru",-29.32,27.48,1],["Nur-Sultan",51.18,71.43,1],["Canberra",-35.28,149.13,1],["Bujumbura",-3.38,29.36,1],["New Delhi",28.6,77.2,1],["Ljubljana",46.06,14.51,1],["Bandar Seri Begawan",4.88,114.93,1],["Port-of-Spain",10.65,-61.52,1],["Port Moresby",-9.46,147.19,1],["Bern",46.92,7.47,1],["Windhoek",-22.57,17.08,1],["Georgetown",6.8,-58.17,1],["Paramaribo",5.84,-55.17,1],["Nassau",25.08,-77.35,1],["Dili",-8.56,125.58,1],["Colombo",6.93,79.86,1],["Nicosia",35.17,33.37,1],["Gaborone",-24.65,25.91,1],["Bridgetown",13.1,-59.62,1],["Suva",-18.13,178.44,1],["Reykjavík",64.15,-21.95,1],["Malabo",3.75,8.78,1],["Podgorica",42.47,19.27,1],["Moroni",-11.7,43.24,1],["Luxembourg",49.61,6.13,1],["Malé",4.17,73.5,1],["Praia",14.92,-23.52,1],["Thimphu",27.47,89.64,1],["Mbabane",-26.32,31.13,1],["São Tomé",0.33,6.73,1],["Honiara",-9.44,159.95,1],["Apia",-13.84,-171.74,1],["Andorra",42.5,1.52,1],["Kingstown",13.15,-61.21,1],["Hamilton",32.29,-64.78,1],["Vaduz",47.13,9.52,1],["Monaco",43.74,7.41,1],["Banjul",13.45,-16.59,1],["Castries",14.0,-61.0,1],["Saint John's",17.12,-61.85,1],["Port Vila",-17.73,168.32,1],["Nuku'alofa",-21.14,-175.22,1],["San Marino",43.94,12.44,1],["Majuro",7.1,171.38,1],["Tarawa",1.34,173.02,1],["Saint George's",12.05,-61.74,1],["Victoria",-4.62,55.45,1],["Roseau",15.3,-61.39,1],["Basseterre",17.3,-62.72,1],["Belmopan",17.25,-88.77,1],["Melekeok",7.49,134.63,1],["Vatican City",41.9,12.45,1],["Palikir",6.92,158.15,1],["Funafuti",-8.52,179.22,1],["New York",40.75,-73.98,0],["Mumbai",19.02,72.86,0],["São Paulo",-23.56,-46.63,0],["Delhi",28.67,77.23,0],["Shanghai",31.22,121.43,0],["Kolkata",22.5,88.32,0],["Los Angeles",33.99,-118.18,0],["Karachi",24.87,66.99,0],["Rio de Janeiro",-22.92,-43.23,0],["Ōsaka",34.75,135.46,0],["Istanbul",41.11,29.01,0],["Lagos",6.45,3.39,0],["Chicago",41.83,-87.75,0],["Guangzhou",23.15,113.32,0],["Shenzhen",22.55,114.12,0],["Wuhan",30.58,114.27,0],["Hong Kong",22.31,114.18,0],["Chennai",13.09,80.28,0],["Lahore",31.56,74.35,0],["Miami",25.79,-80.23,0],["Belo Horizonte",-19.91,-43.92,0],["Ho Chi Minh City",10.78,106.69,0],["Toronto",43.7,-79.42,0],["Barcelona",41.39,2.18,0],["Sydney",-33.92,151.18,0],["St.  Petersburg",59.94,30.31,0],["Chattogram",22.33,91.8,0],["Guadalajara",20.67,-103.33,0],["Alexandria",31.2,29.95,0],["Melbourne",-37.82,144.97,0],["Yangon",16.79,96.16,0],["Porto Alegre",-30.05,-51.2,0],["Monterrey",25.67,-100.33,0],["Montréal",45.5,-73.59,0],["Busan",35.1,129.01,0],["Johannesburg",-26.17,28.03,0],["Medellín",6.28,-75.58,0],["Nagoya",35.16,136.91,0],["Casablanca",33.6,-7.62,0],["Kano",12.0,8.52,0],["Tel Aviv",32.08,34.77,0],["Jeddah",21.52,39.22,0],["Milan",45.47,9.2,0],["Frankfurt",50.1,8.68,0],["Surabaya",-7.25,112.75,0],["Kaohsiung",22.63,120.27,0],["Aleppo",36.23,37.17,0],["Durban",-29.86,30.98,0],["Guayaquil",-2.22,-79.92,0],["George Town",5.41,100.33,0],["San Juan",18.44,-66.13,0],["Mashhad",36.27,59.57,0],["Omdurman",15.62,32.48,0],["Bandung",-6.95,107.57,0],["Vancouver",49.28,-123.12,0],["Birmingham",52.48,-1.92,0],["Naples",40.84,14.24,0],["Cali",3.4,-76.5,0],["Puebla",19.05,-98.2,0],["Santa Cruz",-17.75,-63.23,0],["Maracaibo",10.73,-71.66,0],["Douala",4.06,9.71,0],["Brisbane",-27.45,153.03,0],["Isfahan",32.7,51.7,0],["Tijuana",32.5,-117.08,0],["Santiago",19.5,-70.67,0],["Perth",-31.95,115.84,0],["Kharkiv",50.0,36.25,0],["Córdoba",-31.4,-64.18,0],["Lyon",45.77,4.83,0],["The Hague",52.08,4.27,0],["Marseille",43.29,5.37,0],["Davao",7.11,125.63,0],["Novosibirsk",55.03,82.96,0],["Auckland",-36.85,174.76,0],["Dubai",25.23,55.28,0],["Lubumbashi",-11.68,27.48,0],["Mosul",36.35,43.14,0],["Yekaterinburg",56.85,60.6,0],["Mbuji-Mayi",-6.15,23.6,0],["Nizhny Novgorod",56.33,44.0,0],["Geneva",46.21,6.14,0],["Seville",37.41,-5.98,0],["Almaty",43.33,76.91,0],["Rosario",-32.95,-60.67,0],["Banghazi",32.12,20.06,0],["Calgary",51.08,-114.08,0],["Huambo",-12.75,15.76,0],["Lille",50.65,3.08,0],["Aden",12.78,45.01,0],["General Santos",6.11,125.17,0],["Concepción",-36.83,-73.05,0],["Mombasa",-4.04,39.69,0],["Toulouse",43.62,1.45,0],["Valparaíso",-33.05,-71.62,0],["Thessaloniki",40.7,22.88,0],["Arequipa",-16.42,-71.53,0],["Oran",35.71,-0.62,0],["Trujillo",-8.12,-79.02,0],["Kraków",50.06,19.96,0],["Kandahar",31.61,65.69,0],["Samarkand",39.67,66.94,0],["Bulawayo",-20.17,28.58,0],["Pointe-Noire",-4.77,11.88,0],["Bur Said",31.26,32.29,0],["Blantyre",-15.79,34.99,0],["Quetzaltenango",14.83,-91.52,0],["Macau",22.2,113.55,0],["Bouaké",7.69,-5.03,0],["Santiago de Cuba",20.03,-75.82,0],["Beira",-19.82,34.87,0],["Gaza City",31.53,34.45,0],["Port Sudan",19.62,37.22,0],["Mwanza",-2.52,32.93,0],["Shymkent",42.32,69.6,0],["Mbale",1.09,34.17,0],["Kitwe",-12.81,28.22,0],["Chiang Mai",18.8,98.98,0],["Nampula",-15.14,39.29,0],["Manukau",-37.0,174.88,0],["Bobo Dioulasso",11.18,-4.29,0],["Sousse",35.83,10.63,0],["Iași",47.17,27.57,0],["Wonsan",39.16,127.43,0],["Ciudad del Este",-25.52,-54.62,0],["Jinja",0.44,33.2,0],["Porto-Novo",6.48,2.62,0],["Brest",52.1,23.7,0],["Kaolack",14.15,-16.1,0],["Malmö",55.58,13.03,0],["Tampere",61.5,23.75,0],["Dire Dawa",9.59,41.86,0],["Berbera",10.44,45.02,0],["Novi Sad",45.25,19.85,0],["Türkmenabat",39.11,63.58,0],["Niamey",13.49,7.1,0],["Banja Luka",44.78,17.18,0],["Bergen",60.39,5.32,0],["Funchal",32.65,-16.88,0],["Gibraltar",36.13,-5.38,0],["Fianarantsoa",-21.43,47.08,0],["Nzérékoré",7.76,-8.83,0],["Batumi",41.6,41.63,0],["Malakal",9.54,31.66,0],["Abéché",13.84,20.83,0],["Willemstad",12.2,-69.02,0],["Battambang",13.1,103.2,0],["Wau",7.7,27.99,0],["Lae",-6.73,146.99,0],["Papeete",-17.53,-149.57,0],["Agana",13.47,144.75,0],["Sri Jayawardenepura Kotte",6.9,79.95,0],["Port-Gentil",-0.72,8.78,0],["Ségou",13.44,-6.26,0],["David",8.43,-82.43,0],["Assab",13.01,42.73,0],["Nouméa",-22.26,166.44,0],["Limón",10.0,-83.03,0],["Nouadhibou",20.9,-17.06,0],["Francistown",-21.17,27.5,0],["Atakpamé",7.53,1.12,0],["Erdenet",49.05,104.12,0],["Oranjestad",12.53,-70.03,0],["Bambari",5.76,20.67,0],["Walvis Bay",-22.96,14.51,0],["Douglas",54.15,-4.48,0],["Durazno",-33.41,-56.51,0],["Cottica",3.85,-54.23,0],["Freeport",26.53,-78.7,0],["Ramallah",31.9,35.21,0],["Mariehamn",60.1,19.95,0],["Grand Turk",21.47,-71.14,0],["Lobamba",-26.47,31.2,0],["Nuuk",64.2,-51.73,0],["Sisimiut",66.95,-53.67,0],["Pago Pago",-14.28,-170.71,0],["McMurdo Station",-77.73,166.87,0],["Esperanza Base",-63.38,-57.03,0],["Casey Station",-66.29,110.54,0],["Amundsen–Scott South Pole Station",-90,176.99,0],["Mirny Station",-66.58,93.01,0],["George Town",19.28,-81.33,0],["Longyearbyen",78.22,15.55,0],["Bir Lehlou",26.12,-9.65,0],["Stanley",-51.7,-57.85,0]];
/* etichette delle citta' in stile neon: rombo e nome azzurri, capitali in maiuscolo spaziato.
   Le piu' importanti per prime; si salta chi coprirebbe un'altra etichetta, la casa o un server.
   P(lat, lon) -> [x, y] o null se fuori vista; taken: riquadri gia' occupati */
function gf3CityPlace(P, W, H, taken, minCap, emit, maxN) {
	var boxes = taken.slice();
	GF_CITIES.forEach(function (c, n) {
		if ((minCap && !c[3]) || (maxN && n >= maxN)) return;   /* maxN: solo le prime per importanza */
		var p = P(c[1], c[2]);
		if (!p || p[0] < 4 || p[0] > W - 4 || p[1] < 10 || p[1] > H - 4) return;
		var cap = c[3] === 1, nm = cap ? c[0].toUpperCase() : c[0], w = nm.length * (cap ? 6.6 : 5.1) + 10, h = 12;
		var right = p[0] + 6 + w <= W - 2, bx = right ? p[0] + 5 : p[0] - 5 - w, by = p[1] - h / 2;
		var box = [bx - 2, by - 1, bx + w + 2, by + h + 1];
		for (var i = 0; i < boxes.length; i++) { var b = boxes[i]; if (box[0] < b[2] && box[2] > b[0] && box[1] < b[3] && box[3] > b[1]) return; }
		boxes.push(box, [p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4]);
		emit(c, p, right, cap, nm);
	});
}
function gf3Cities(P, W, H, taken, minCap, maxN) {
	var s = "";
	gf3CityPlace(P, W, H, taken, minCap, function (c, p, right, cap, nm) {
		var r = cap ? 3.4 : 2.5;
		s += "<path d='M" + gf3f(p[0]) + " " + gf3f(p[1] - r) + "l" + r + " " + r + "-" + r + " " + r + "-" + r + "-" + r + "z' class='gf3-cdot" + (cap ? " cap" : "") + "'/>" +
			"<text class='gf3-city" + (cap ? " cap" : "") + "' x='" + gf3f(right ? p[0] + 6 : p[0] - 6) + "' y='" + gf3f(p[1] + 3.2) + "' text-anchor='" + (right ? "start" : "end") + "'>" + esc(nm) + "</text>";
	}, maxN);
	return s;
}
/* linea di costa "al neon": un alone largo e tenue sotto una linea sottile e brillante */
function gf3Neon(d, w) {
	return "<path d='" + d + "' class='gf3-glow' style='stroke-width:" + (w * 4) + "'/><path d='" + d + "' class='gf3-coast' style='stroke-width:" + w + "'/>";
}
/* host da disegnare; con etichetta solo la partita e i piu' recenti (al massimo 8) */
function gf3Hosts() {
	var hs = ((lastStatus && lastStatus.hosts) || []).filter(function (h) { return h[6] !== null && h[7] !== null; }).map(function (h) {
		return { ip: h[0], st: h[1], dev: h[3], cc: h[4], city: String(h[5]).replace(/_/g, " "), lat: h[6], lon: h[7], rtt: h[8], age: h[9],
			kind: h[10] || "host", rport: h[11], km: Math.round(haversine(cfg.lat, cfg.lon, h[6], h[7])), b: gf3Bear(cfg.lat, cfg.lon, h[6], h[7]), h: h };
	});
	var cur = currentServers((lastStatus && lastStatus.hosts) || [])[0];
	hs.forEach(function (o) { o.match = !!cur && o.ip === cur[0]; });
	var rank = function (o) { return o.match ? -1 : o.age + (o.st === "inside" || o.st === "assist" || o.st === "allowlist" ? 0 : 20); };
	hs.slice().filter(function (o) { return o.match || o.age < 30 || o.ip === gf3Pick; }).sort(function (a, b) { return rank(a) - rank(b); })
		.slice(0, 8).forEach(function (o) { o.lab = true; });
	hs.forEach(function (o) { if (o.ip === gf3Pick) o.lab = true; });
	return hs;
}
function gf3Col(o) { return o.match ? "var(--accent)" : (GF_COLORS[o.st] || "#95a5a6"); }
function gf3IcOf(o) { return o.kind === "peer" ? "pad" : o.kind === "service" ? "shield" : "server"; }
function gf3T1(o) { return o.city + (o.match ? " · " + T("partita", "match") : ""); }
function gf3T2(o) {
	var km = o.km.toLocaleString(GF_EN ? "en-US" : "it-IT") + " km · ";
	if (o.st === "inside" || o.st === "assist" || o.st === "allowlist") return km + (o.rtt === "-" ? T("ping n/d", "ping n/a") : o.rtt + " ms");
	return km + (GF_LABELS[o.st] || o.st).toLowerCase();
}
function gf3Chip(c, W) {
	var w = Math.max(c.t1.length * 6.7, c.t2.length * 5.8) + 46, x = c.side < 0 ? c.x - w : c.x, y = c.y;
	return "<g class='gf3-hit gf3-chip" + (c.ip && c.ip === gf3Pick ? " sel" : "") + "' data-ip='" + esc(c.ip || "") + "' tabindex='0' role='button'><rect x='" + gf3f(x) + "' y='" + gf3f(y - 17) +
		"' width='" + gf3f(w) + "' height='34' rx='8'/><circle cx='" + gf3f(x + 17) + "' cy='" + gf3f(y) + "' r='11' style='fill:#1c2427;stroke:" + c.col + ";stroke-opacity:.7'/>" +
		gf3Ic(c.icon, x + 17, y, 14, c.col) + "<text class='gf3-t1' x='" + gf3f(x + 34) + "' y='" + gf3f(y - 3) + "'>" + esc(c.t1) + "</text><text class='gf3-t2' x='" +
		gf3f(x + 34) + "' y='" + gf3f(y + 10) + "'>" + esc(c.t2) + "</text></g>";
}
/* etichette: restano dentro la vista e non si sovrappongono (scendono di una riga) */
function gf3Place(list, W, H) {
	var done = [];
	list.sort(function (a, b) { return a.y - b.y; }).forEach(function (c) {
		var w = Math.max(c.t1.length * 6.7, c.t2.length * 5.8) + 46, ax = c.lx;
		if (c.side > 0 && c.x + w > W - 6) { c.side = -1; c.x = ax - (c.x - ax); }
		else if (c.side < 0 && c.x - w < 6) { c.side = 1; c.x = ax + (ax - c.x); }
		c.y = Math.max(20, Math.min(H - 20, c.y));
		c.x0 = c.side < 0 ? c.x - w : c.x; c.x1 = c.x0 + w;
		var moved = true, n = 0;
		while (moved && n++ < 20) { moved = false; done.forEach(function (o) { if (c.x0 < o.x1 + 4 && c.x1 > o.x0 - 4 && Math.abs(c.y - o.y) < 38) { c.y = o.y + 38; moved = true; } }); }
		done.push(c);
	});
	return list.map(function (c) {
		return (Math.abs(c.ly - c.y) > 2 ? "<path d='M" + gf3f(c.lx) + " " + gf3f(c.ly) + "L" + gf3f(c.side < 0 ? c.x1 : c.x0) + " " + gf3f(c.y) +
			"' style='stroke:rgba(255,255,255,.25);fill:none'/>" : "") + gf3Chip(c, W);
	}).join("");
}
/* la vista viene ridisegnata ogni 3 s: un ritardo negativo legato all'orologio fa
   continuare le animazioni da dove erano, invece di farle ripartire da capo */
function gf3AnimS(ms) { return "-" + ((Date.now() % ms) / 1000).toFixed(2) + "s"; }
function gf3Anim(ms) { return "animation-delay:" + gf3AnimS(ms); }
function gf3Packets(d, w) {
	var dl = gf3Anim(1100);
	return "<path d='" + d + "' class='gf3-pk' style='stroke:var(--dn);stroke-width:" + w + ";" + dl + "' stroke-dasharray='1 13'/>" +
		"<path d='" + d + "' class='gf3-pk rev' style='stroke:var(--up);stroke-width:" + w + ";" + dl + "' stroke-dasharray='1 13' stroke-dashoffset='7'/>";
}
function gf3HomeChip(x, y, side, lx, ly) {
	return { ip: "", x: x, y: y, side: side, lx: lx, ly: ly, t1: T("Casa", "Home"), t2: T("raggio ", "radius ") + cfg.radius + " km", col: "var(--accent)", icon: "home" };
}

/* mappa vera vista di sbieco: terreno in prospettiva, server su un'asta, i lontani sul bordo nella loro direzione */
function gf3Tilt(W, H, hosts) {
	var D = Math.PI / 180, a = 55 * D, sa = Math.sin(a), ca = Math.cos(a), f = W * 1.05, cx = W / 2, cy = H * 0.56;
	/* centro e zoom della vista (trascinamento col mouse, rotella, pulsanti + / -) */
	var tv = gf3Zoom.tilt, lat0 = tv.lat === null ? cfg.lat : tv.lat, lon0 = tv.lon === null ? cfg.lon : tv.lon, cl = Math.max(0.2, Math.cos(lat0 * D));
	var rd = Math.max(cfg.radius, 100) / 111.2, K = Math.max(1.2, Math.min(80, W * 0.24 / rd)) * tv.z;
	gf3TiltGeo = { K: K, cl: cl, ca: ca };
	var hx = W * 0.75, hyN = H * 1.3, gyMax = f * 0.72 / sa, hyS = Math.min(H * 0.55, gyMax * 0.95);
	function G(lat, lon) { var dl = ((lon - lon0 + 540) % 360) - 180; return [dl * cl * K, -(lat - lat0) * K]; }
	function P(gx, gy, h) {
		gy = Math.min(gy, gyMax); gx = Math.max(-6 * W, Math.min(6 * W, gx)); gy = Math.max(gy, -40 * H);
		var s = f / (f - gy * sa); return [cx + gx * s, cy + gy * ca * s - (h || 0) * s, s];
	}
	var plate = [P(-hx, hyS), P(hx, hyS), P(hx, -hyN), P(-hx, -hyN)];
	var s = "<defs><linearGradient id='gf3sea' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#0b1215'/><stop offset='1' stop-color='#13202a'/></linearGradient>" +
		"<clipPath id='gf3clip'><path d='" + gf3Path(plate, 1) + "'/></clipPath></defs>";
	s += "<path d='" + gf3Path([plate[0], plate[1], [plate[1][0], plate[1][1] + 14], [plate[0][0], plate[0][1] + 14]], 1) + "' style='fill:#141b1e'/>";
	s += "<path d='" + gf3Path(plate, 1) + "' style='fill:url(#gf3sea);stroke:#4a585d'/>";
	/* griglia */
	var latN = lat0 + hyN / K, latS = lat0 - hyS / K, dlon = hx / (cl * K), st = rd < 6 ? 2 : rd < 15 ? 5 : rd < 40 ? 10 : 20, g = "", v;
	for (v = Math.ceil((lon0 - dlon) / st) * st; v <= lon0 + dlon; v += st) g += gf3Path([P(G(lat0, v)[0], -hyN), P(G(lat0, v)[0], hyS)]);
	for (v = Math.ceil(Math.max(-89, latS) / st) * st; v <= Math.min(89, latN); v += st) g += gf3Path([P(-hx, G(v, lon0)[1]), P(hx, G(v, lon0)[1])]);
	s += "<path d='" + g + "' class='gf3-grid'/>";
	/* punti [lat, lon] -> percorso sul plastico, con le copie a +-360 gradi che servono quando il
	   plastico e' piu' largo del mondo (raggi grandi) */
	function draw(pts, close) {
		var uw = gfUnwrap(pts, lon0, close), lo = Infinity, hi = -Infinity, d = "";
		uw.forEach(function (q) { lo = Math.min(lo, q[1] - lon0); hi = Math.max(hi, q[1] - lon0); });
		[-360, 0, 360].forEach(function (k) {
			if (hi + k < -dlon - 5 || lo + k > dlon + 5) return;
			d += gf3Path(uw.map(function (q) { return P((q[1] - lon0 + k) * cl * K, -(q[0] - lat0) * K); }), close);
		});
		return d;
	}
	/* coste e confini: dipendono solo dalla vista, non dagli host; si ricalcolano solo quando
	   cambiano centro, zoom o dimensioni (non a ogni aggiornamento ogni 3 s) */
	if (gf3Land) {
		var ck = [lat0, lon0, K, W, H].join("|");
		if (!gf3TiltCache || gf3TiltCache.k !== ck) {
			var land = "", bord = "";
			gf3Land.forEach(function (r) {
				if (r.b[3] < latS - 5 || r.b[1] > latN + 5) return;
				land += draw(r.p.map(function (p) { return [p[1], p[0]]; }), 1);
			});
			gf3Bord.forEach(function (a) { bord += draw(a.map(function (p) { return [p[1], p[0]]; }), 0); });
			gf3TiltCache = { k: ck, svg: "<g clip-path='url(#gf3clip)'><path d='" + land + "' class='gf3-land'/><path d='" + bord + "' class='gf3-bord'/>" + gf3Neon(land, 1.1) + "</g>" };
		}
		s += gf3TiltCache.svg;
	}
	var ring = [];
	for (var k = 0; k <= 96; k++) ring.push(gf3Dest(lat0, lon0, cfg.radius, k / 96 * 2 * Math.PI));

	/* oltre meta' circonferenza terrestre il cerchio gira attorno al punto opposto alla casa:
	   la linea resta, il riempimento (che colorerebbe la zona sbagliata) no */
	s += "<g clip-path='url(#gf3clip)'><path d='" + draw(ring, 1) + "' class='gf3-zone'" + (cfg.radius > 10000 ? " style='fill:none'" : "") + "/></g>";
	/* host: dentro il plastico al loro posto, fuori sul bordo nella loro direzione */
	var chips = [], pins = [], rays = "", seen = {}, mg = null, hg = G(cfg.lat, cfg.lon), taken = [];
	var inPlate = function (p) { return Math.abs(p[0]) < hx * 0.95 && p[1] > -hyN * 0.95 && p[1] < hyS * 0.95; };
	hosts.forEach(function (o) {
		var gp = G(o.lat, o.lon), col = gf3Col(o);
		if (!inPlate(gp)) {
			/* fuori dal plastico: sul bordo, nella direzione del server vista dalla casa */
			var dx = Math.sin(o.b), dy = -Math.cos(o.b), L = 8 * W;
			gp = [Math.max(-hx * 0.9, Math.min(hx * 0.9, hg[0] + dx * L)), Math.max(-hyN * 0.9, Math.min(hyS * 0.9, hg[1] + dy * L))];
			if (Math.abs(dx) > 1e-6 && Math.abs(dy) > 1e-6) {
				var t = Math.min(Math.abs(((dx > 0 ? hx : -hx) * 0.9 - hg[0]) / dx), Math.abs(((dy > 0 ? hyS : -hyN) * 0.9 - hg[1]) / dy));
				if (inPlate(hg)) gp = [hg[0] + dx * t, hg[1] + dy * t];
			}
			if (o.lab && inPlate(hg)) { var r = []; for (var i = 0; i <= 10; i++) r.push(P(hg[0] + (gp[0] - hg[0]) * i / 10, hg[1] + (gp[1] - hg[1]) * i / 10)); rays += "<path d='" + gf3Path(r) + "' style='stroke:" + col + ";stroke-opacity:.45;stroke-width:1.3;fill:none' stroke-dasharray='3 6'/>"; }
		}
		var key = Math.round(gp[0] / 6) + "," + Math.round(gp[1] / 6);
		if (seen[key]) gp = [gp[0] + 9 * seen[key], gp[1] + 6 * seen[key]];
		seen[key] = (seen[key] || 0) + 1;
		if (o.match) mg = gp;
		var hgt = o.match ? 70 : o.lab ? 46 : 22, b0 = P(gp[0], gp[1]), tp = P(gp[0], gp[1], hgt);
		var pin = "<g class='gf3-hit' data-ip='" + esc(o.ip) + "'><ellipse cx='" + gf3f(b0[0]) + "' cy='" + gf3f(b0[1]) + "' rx='" + gf3f(7 * b0[2]) + "' ry='" + gf3f(3 * b0[2]) +
			"' style='fill:#000;opacity:.35'/><path d='M" + gf3f(b0[0]) + " " + gf3f(b0[1]) + "V" + gf3f(tp[1]) + "' style='stroke:" + col + ";stroke-opacity:.8;stroke-width:1.4'/>";
		if (o.lab) pin += (o.match ? "<circle cx='" + gf3f(tp[0]) + "' cy='" + gf3f(tp[1]) + "' r='13' class='gf3-rip' style='" + gf3Anim(2600) + "'/>" : "") +
			"<circle cx='" + gf3f(tp[0]) + "' cy='" + gf3f(tp[1]) + "' r='" + (o.match ? 14 : 11) + "' style='fill:#1c2427;stroke:" + col + ";stroke-width:1.5'/>" + gf3Ic(gf3IcOf(o), tp[0], tp[1], o.match ? 16 : 13, col);
		else pin += "<circle cx='" + gf3f(tp[0]) + "' cy='" + gf3f(tp[1]) + "' r='4.5' style='fill:" + col + ";stroke:#0e1417'/>";
		pins.push({ k: gp[1], s: pin + "</g>" });
		taken.push([tp[0] - (o.lab ? 14 : 6), tp[1] - (o.lab ? 14 : 6), b0[0] + (o.lab ? 14 : 6), b0[1] + 4]);
		if (o.lab) chips.push({ ip: o.ip, x: tp[0] + (tp[0] > cx ? 18 : -18), y: tp[1], lx: tp[0], ly: tp[1], side: tp[0] > cx ? 1 : -1, t1: gf3T1(o), t2: gf3T2(o), col: col, icon: gf3IcOf(o) });
	});
	/* citta': sotto server e casa, solo sul plastico */
	var ht0 = P(hg[0], hg[1], 34), hb0 = P(hg[0], hg[1]);
	if (inPlate(hg)) taken.push([ht0[0] - 18, ht0[1] - 18, hb0[0] + 18, hb0[1] + 6]);
	s += "<g clip-path='url(#gf3clip)'>" + gf3Cities(function (la, lo) { var q = G(la, lo); return inPlate(q) ? P(q[0], q[1]) : null; }, W, H, taken) + "</g>";
	s += rays;
	if (mg && inPlate(hg)) {
		var arc = [];
		for (var j = 0; j <= 40; j++) { var u = j / 40; arc.push(P(hg[0] + (mg[0] - hg[0]) * u, hg[1] + (mg[1] - hg[1]) * u, Math.sin(Math.PI * u) * 80 + u * 70 + (1 - u) * 34)); }
		var ad = gf3Path(arc);
		s += "<path d='" + ad + "' style='stroke:#0e1417;stroke-width:7;fill:none;stroke-linecap:round;opacity:.8'/>" + gf3Packets(ad, 3.2);
	}
	var hb = P(hg[0], hg[1]), ht = P(hg[0], hg[1], 34);
	if (inPlate(hg)) pins.push({ k: hg[1], s: "<ellipse cx='" + gf3f(hb[0]) + "' cy='" + gf3f(hb[1]) + "' rx='14' ry='6' style='fill:#000;opacity:.35'/><path d='M" + gf3f(hb[0]) + " " + gf3f(hb[1]) +
		"V" + gf3f(ht[1]) + "' style='stroke:var(--accent);stroke-width:1.4'/><rect x='" + gf3f(ht[0] - 16) + "' y='" + gf3f(ht[1] - 16) + "' width='32' height='32' rx='9' style='fill:#1c2427;stroke:var(--accent)'/>" +
		gf3Ic("home", ht[0], ht[1], 19, "var(--accent)") });
	s += pins.sort(function (x, y) { return x.k - y.k; }).map(function (p) { return p.s; }).join("");
	if (inPlate(hg)) chips.push(gf3HomeChip(ht[0] + 22, ht[1] + 32, 1, ht[0], ht[1] + 16));
	s += gf3Place(chips, W, H);
	return s;
}

/* il pianeta in prospettiva: archi dalla casa ai server; trascinalo per ruotarlo */
function gf3Globe(W, H, hosts) {
	var D = Math.PI / 180, RG = Math.min(W * 0.5, H) * 0.46 * gf3Zoom.globe.z, cx = W / 2, cy = H / 2 + 4;
	var rot = gf3Rot || gf3HomeRot();
	var p0 = rot.lat * D, l0 = rot.lon * D, sp = Math.sin(p0), cp = Math.cos(p0);
	function O(lat, lon, alt) {
		alt = alt || 1;
		var p = lat * D, l = lon * D, cc = sp * Math.sin(p) + cp * Math.cos(p) * Math.cos(l - l0);
		var x = cx + RG * alt * Math.cos(p) * Math.sin(l - l0), y = cy - RG * alt * (cp * Math.sin(p) - sp * Math.cos(p) * Math.cos(l - l0));
		return [x, y, cc >= 0 || Math.hypot(x - cx, y - cy) > RG, cc];
	}
	function seg(pts) {
		var out = "", cur = [];
		pts.forEach(function (p) { if (p[2]) cur.push(p); else { if (cur.length > 1) out += gf3Path(cur); cur = []; } });
		if (cur.length > 1) out += gf3Path(cur);
		return out;
	}
	var s = "<defs><radialGradient id='gf3gl' cx='.42' cy='.36' r='.7'><stop offset='0' stop-color='#17252d'/><stop offset='.75' stop-color='#0e171b'/><stop offset='1' stop-color='#090f12'/></radialGradient>" +
		"<radialGradient id='gf3halo' r='.5'><stop offset='.86' stop-color='#59c3ff' stop-opacity='.18'/><stop offset='1' stop-color='#59c3ff' stop-opacity='0'/></radialGradient></defs>";
	s += "<circle cx='" + cx + "' cy='" + cy + "' r='" + (RG + 22) + "' style='fill:url(#gf3halo)'/><circle cx='" + cx + "' cy='" + cy + "' r='" + RG + "' style='fill:url(#gf3gl);stroke:#4a585d'/>";
	var g = "", la, lo, p;
	for (lo = -180; lo < 180; lo += 15) { p = []; for (la = -80; la <= 80; la += 4) p.push(O(la, lo)); g += seg(p); }
	for (la = -75; la <= 75; la += 15) { p = []; for (lo = -180; lo <= 180; lo += 4) p.push(O(la, lo)); g += seg(p); }
	s += "<path d='" + g + "' class='gf3-grid' style='stroke-opacity:.09'/>";
	/* coste e confini solo sulla meta' visibile (tagliati dove vanno dietro la curva) */
	if (gf3Land) {
		var gk = [rot.lat, rot.lon, RG, cx, cy].join("|");
		if (!gf3GlobeCache || gf3GlobeCache.k !== gk) {
			var coast = "", bd = "";
			gf3Land.forEach(function (r) { coast += seg(r.p.map(function (q) { return O(q[1], q[0]); })); });
			gf3Bord.forEach(function (a) { bd += seg(a.map(function (q) { return O(q[1], q[0]); })); });
			gf3GlobeCache = { k: gk, svg: "<path d='" + bd + "' class='gf3-bord'/>" + gf3Neon(coast, 1.1) };
		}
		s += gf3GlobeCache.svg;
	}
	var ring = [];
	for (var k = 0; k <= 96; k++) { var q = gf3Dest(cfg.lat, cfg.lon, cfg.radius, k / 96 * 2 * Math.PI); ring.push(O(q[0], q[1])); }
	/* sul globo il cerchio e' tagliato dove va dietro la curva: solo la linea, senza riempimento */
	s += "<path d='" + seg(ring) + "' class='gf3-zone' style='fill:none'/>";
	function V(lat, lon) { return [Math.cos(lat * D) * Math.cos(lon * D), Math.cos(lat * D) * Math.sin(lon * D), Math.sin(lat * D)]; }
	var A = V(cfg.lat, cfg.lon), chips = [], arcs = "", ends = "", gtaken = [];
	hosts.forEach(function (o) {
		var col = gf3Col(o);
		if (o.lab) {
			var B = V(o.lat, o.lon), om = Math.acos(Math.max(-1, Math.min(1, A[0] * B[0] + A[1] * B[1] + A[2] * B[2]))), pts = [];
			/* agli antipodi la direzione dell'arco non e' definita (sin(om) = 0): niente arco */
			if (om > 1e-4 && Math.sin(om) > 1e-6) {
				for (var j = 0; j <= 48; j++) {
					var t = j / 48, aa = Math.sin((1 - t) * om) / Math.sin(om), bb = Math.sin(t * om) / Math.sin(om);
					var v = [aa * A[0] + bb * B[0], aa * A[1] + bb * B[1], aa * A[2] + bb * B[2]];
					pts.push(O(Math.asin(v[2]) / D, Math.atan2(v[1], v[0]) / D, 1 + Math.sin(Math.PI * t) * (0.04 + Math.min(0.22, o.km / 45000))));
				}
				var d = seg(pts);
				if (o.match) arcs += "<path d='" + d + "' style='stroke:#0e1417;stroke-width:6;fill:none;stroke-linecap:round'/>" + gf3Packets(d, 3);
				else arcs += "<path d='" + d + "' style='stroke:" + col + ";stroke-opacity:.7;stroke-width:1.5;fill:none'" + (o.st === "inside" || o.st === "service" ? "" : " stroke-dasharray='4 5'") + "/>";
			}
		}
		var e = O(o.lat, o.lon), x = e[0], y = e[1], behind = e[3] < 0;
		if (behind) { var L = Math.hypot(x - cx, y - cy) || 1; x = cx + (x - cx) / L * (RG + 7); y = cy + (y - cy) / L * (RG + 7); }
		gtaken.push([x - 8, y - 8, x + 8, y + 8]);
		ends += "<g class='gf3-hit' data-ip='" + esc(o.ip) + "'>" + (o.match && !behind ? "<circle cx='" + gf3f(x) + "' cy='" + gf3f(y) + "' r='9' class='gf3-rip' style='" + gf3Anim(2600) + "'/>" : "") +
			"<circle cx='" + gf3f(x) + "' cy='" + gf3f(y) + "' r='" + (o.match ? 6 : 4) + "' style='fill:" + col + ";stroke:#0e1417'/></g>";
		if (o.lab) chips.push({ ip: o.ip, x: x + (x >= cx ? 16 : -16), y: y, lx: x, ly: y, side: x >= cx ? 1 : -1, t1: gf3T1(o),
			t2: gf3T2(o) + (behind ? " · " + T("dietro", "behind") : ""), col: col, icon: gf3IcOf(o) });
	});
	var hp = O(cfg.lat, cfg.lon);
	if (hp[3] >= 0) gtaken.push([hp[0] - 16, hp[1] - 16, hp[0] + 16, hp[1] + 16]);
	/* citta': solo sulla parte ben visibile del globo (non schiacciate sul bordo); quante dipende dallo
	   zoom: all'inizio le 25 piu' importanti (grandi capitali), poi sempre di piu' ingrandendo */
	s += gf3Cities(function (la, lo) { var q = O(la, lo); return q[3] > 0.15 ? q : null; }, W, H, gtaken, false,
		Math.round(25 * Math.pow(gf3Zoom.globe.z, 1.6)));
	s += arcs + ends;
	if (hp[3] >= 0) {
		s += "<rect x='" + gf3f(hp[0] - 13) + "' y='" + gf3f(hp[1] - 13) + "' width='26' height='26' rx='7' style='fill:#1c2427;stroke:var(--accent)'/>" + gf3Ic("home", hp[0], hp[1], 16, "var(--accent)");
		chips.push(gf3HomeChip(hp[0] - 20, hp[1] + 38, -1, hp[0], hp[1] + 13));
	}
	s += gf3Place(chips, W, H);
	return s;
}

function gf3Draw() {
	var box = document.getElementById("gf_3d");
	if (gfView === "map" || !box || !cfg) return;
	var W = box.clientWidth || 740, H = box.clientHeight || 430, hosts = gf3Hosts();
	var body = (gfView === "tilt" ? gf3Tilt : gf3Globe)(W, H, hosts);
	var msg = gf3LandState === "loading" ? T("Carico le coste...", "Loading coastlines...") :
		gf3LandState === "error" ? T("Coste non disponibili: il browser non raggiunge cdn.jsdelivr.net", "Coastlines unavailable: the browser cannot reach cdn.jsdelivr.net") : "";
	/* l'etichetta che aveva il focus (tastiera) lo ritrova dopo il ridisegno */
	var fa = document.activeElement, fin = fa && box.contains(fa) && fa.getAttribute;
	var fip = fin ? fa.getAttribute("data-ip") : null, fz = fin ? fa.getAttribute("data-z") : null;
	box.innerHTML = "<svg viewBox='0 0 " + W + " " + H + "' aria-label='" + esc(gfView === "tilt" ? T("Mappa inclinata", "Tilted map") : T("Globo", "Globe")) + "'>" + body + "</svg>" +
		"<div class='gf3-zoom'><button type='button' data-z='in' title='" + T("Ingrandisci", "Zoom in") + "'>+</button><button type='button' data-z='out' title='" +
		T("Riduci", "Zoom out") + "'>&minus;</button><button type='button' data-z='reset' title='" + T("Torna alla casa", "Back to home") + "'>" + gf3IconSvg("home", 15, "currentColor") + "</button></div>" +
		(msg ? "<div class='gf3-msg'>" + esc(msg) + "</div>" : "");
	if (fip !== null) {
		var nf = box.querySelectorAll(".gf3-chip");
		for (var i = 0; i < nf.length; i++) if (nf[i].getAttribute("data-ip") === fip) { nf[i].focus(); break; }
	}
	if (fz) { var zb = box.querySelector(".gf3-zoom button[data-z='" + fz + "']"); if (zb) zb.focus(); }
	gf3ShowPick(hosts);
}
/* scheda del server toccato, con i pulsanti Consenti / Nega della tabella */
function gf3ShowPick(hosts) {
	var el = document.getElementById("gf_pick"), o = null;
	if (gfView !== "map" && gf3Pick) (hosts || gf3Hosts()).forEach(function (x) { if (x.ip === gf3Pick) o = x; });
	if (!o) { el.style.display = "none"; return; }
	el.style.display = "";
	el.innerHTML = "<div class='k'>" + esc(o.match ? GF_KINDS.match : (GF_KINDS[o.kind] || "Host")) + "</div><div class='c'>" + esc(o.city) + " (" + esc(o.cc) + ")</div><div class='r'>" +
		"<span>" + T("Stato", "Status") + ": <b style='color:" + gf3Col(o) + "'>" + esc(GF_LABELS[o.st] || o.st) + "</b></span><span>" + T("Distanza", "Distance") + ": <b>" + o.km + " km</b></span>" +
		"<span>Ping: <b>" + pingText(o.h) + "</b></span><span>IP: <b>" + esc(o.ip) + ":" + esc(o.rport) + "</b></span><span>" + T("Dispositivo", "Device") + ": <b>" + esc(o.dev) + "</b></span></div>" +
		actionButtons(o.ip);
}
function gfSetView(v) {
	if (["map", "tilt", "globe"].indexOf(v) < 0) v = "map";
	gfView = v;
	try { localStorage.setItem("gf_view", v); } catch (e) { /* preferenza solo per questo browser */ }
	document.getElementById("gf_map").style.display = v === "map" ? "" : "none";
	document.getElementById("gf_3d").style.display = v === "map" ? "none" : "";
	document.getElementById("gf_3d").className = v === "globe" ? "gf3-drag" : v === "tilt" ? "gf3-pan" : "";
	var bs = document.querySelectorAll("#gf_views button");
	for (var i = 0; i < bs.length; i++) bs[i].setAttribute("aria-pressed", bs[i].getAttribute("data-v") === v ? "true" : "false");
	document.getElementById("gf_view_hint").innerHTML = v === "map" ? "" : v === "tilt" ?
		T("Rotella (dopo un clic sulla mappa) o + / − per lo zoom, trascina col mouse per spostarti, tocca un server per i dettagli. Casa e raggio si cambiano nella vista Mappa.",
		  "Wheel (after a click on the map) or + / − to zoom, drag with the mouse to move, tap a server for details. Change home and radius in the Map view.") :
		T("Rotella (dopo un clic sulla mappa) o + / − per lo zoom, trascina per ruotare il globo, tocca un server per i dettagli.", "Wheel (after a click on the map) or + / − to zoom, drag to rotate the globe, tap a server for details.");
	if (v === "map") { document.getElementById("gf_pick").style.display = "none"; if (map) map.invalidateSize(); gfMapCitiesSoon(); }
	else { gf3LoadLand(); gf3Draw(); }
}
/* avviso breve quando la rotella scorre la pagina invece di fare zoom */
function gf3WheelHint() {
	var box = document.getElementById("gf_3d"), h = box.querySelector(".gf3-whint");
	if (!h) { h = document.createElement("div"); h.className = "gf3-whint"; box.appendChild(h); }
	h.textContent = T("Clicca sulla mappa (o tieni Ctrl) per lo zoom con la rotella", "Click the map (or hold Ctrl) to zoom with the wheel");
	h.style.opacity = "1";
	clearTimeout(gf3HintT);
	gf3HintT = setTimeout(function () { var x = box.querySelector(".gf3-whint"); if (x) x.style.opacity = "0"; }, 1400);
}
function gf3ZoomBy(f) {
	if (gfView === "tilt") gf3Zoom.tilt.z = Math.max(0.4, Math.min(16, gf3Zoom.tilt.z * f));
	else if (gfView === "globe") gf3Zoom.globe.z = Math.max(0.6, Math.min(8, gf3Zoom.globe.z * f));
	gf3Draw();
}
/* casa al centro e zoom iniziale (pulsante casa nella vista, e "Centra") */
function gf3ResetView() {
	gf3Zoom = { tilt: { z: 1, lat: null, lon: null }, globe: { z: 1 } };
	gf3Rot = null;
	gf3Draw();
}
/* citta' sulla mappa piatta: ricalcolate a ogni zoom/spostamento e a ogni aggiornamento degli host;
   con lo zoom piu' lontano solo le capitali */
var gfCityLayer = null;
/* avviso in basso a sinistra sulla mappa piatta ("" lo nasconde) */
var gfMsgCtl = null;
function gfMapMsg(t) {
	if (!map) return;
	if (!gfMsgCtl) {
		gfMsgCtl = L.control({ position: "bottomleft" });
		gfMsgCtl.onAdd = function () { var d = L.DomUtil.create("div", "gf-map-msg"); return d; };
		gfMsgCtl.addTo(map);
	}
	var el = gfMsgCtl.getContainer();
	el.textContent = t; el.style.display = t ? "" : "none";
}
/* al massimo una volta per fotogramma, mai durante il trascinamento di casa o raggio,
   e solo se la mappa piatta e' quella visibile */
var gfCitiesRaf = 0, gfDragging = false;
function gfMapCitiesSoon() {
	if (gfCitiesRaf || gfDragging || gfView !== "map") return;
	gfCitiesRaf = requestAnimationFrame(function () { gfCitiesRaf = 0; gfMapCities(); });
}
function gfMapCities() {
	if (!map || gfView !== "map") return;
	if (!gfCityLayer) {
		map.createPane("gfcity").style.zIndex = 350;
		gfCityLayer = L.layerGroup().addTo(map);
		map.on("moveend", gfMapCitiesSoon);   /* arriva anche dopo ogni zoom */
	}
	gfCityLayer.clearLayers();
	var sz = map.getSize(), clon = map.getCenter().lng, taken = [];
	var hp = map.latLngToContainerPoint([cfg.lat, cfg.lon]);
	taken.push([hp.x - 18, hp.y - 18, hp.x + 18, hp.y + 18]);
	if (radiusHandle) { var rh = map.latLngToContainerPoint(radiusHandle.getLatLng()); taken.push([rh.x - 10, rh.y - 10, rh.x + 10, rh.y + 10]); }
	((lastStatus && lastStatus.hosts) || []).forEach(function (h) {
		if (h[6] === null || h[7] === null) return;
		var q = map.latLngToContainerPoint([h[6], h[7]]);
		taken.push(h[10] === "match" ? [q.x - 20, q.y - 40, q.x + 20, q.y + 18] : [q.x - 8, q.y - 8, q.x + 8, q.y + 8]);
	});
	gf3CityPlace(function (la, lo) {
		var l = gfLonNear(lo, clon), q = map.latLngToContainerPoint([la, l]);
		return [q.x, q.y, l];
	}, sz.x, sz.y, taken, map.getZoom() <= 2, function (c, p, right, cap, nm) {
		gfCityLayer.addLayer(L.marker([c[1], p[2]], { pane: "gfcity", interactive: false, keyboard: false,
			icon: L.divIcon({ className: "gf-city" + (cap ? " cap" : ""), iconSize: [0, 0],
				html: "<i></i><span style='" + (right ? "left:6px" : "right:6px") + "'>" + esc(nm) + "</span>" }) }));
	});
}
/* coste, confini e reticolo della mappa piatta, ripetuti a +-360 gradi per il trascinamento oltre l'antimeridiano */
var gfGeoLayer = null;
function gfMapGeo() {
	if (!map || !gf3Land || gfGeoLayer) return;
	/* un unico renderer canvas per coste e reticolo: molto piu' leggero di centinaia di path SVG */
	var land = [], bord = [], grid = [], o = { renderer: L.canvas({ pane: "gfgeo", padding: 0.5 }), interactive: false };
	/* longitudine continua (gfUnwrap): le coste tagliate a +-180 gradi (Figi, Russia) non tracciano una riga attraverso il mondo */
	function cont(pts, k, close) {
		return gfUnwrap(pts.map(function (p) { return [p[1], p[0]]; }), pts[0][0], close).map(function (q) { return [q[0], q[1] + k]; });
	}
	[-360, 0, 360].forEach(function (k) {
		/* un poligono per ogni poligono di Natural Earth, con i suoi buchi: laghi e mari interni restano acqua */
		var polys = {};
		gf3Land.forEach(function (r) { (polys[r.g] = polys[r.g] || []).push(cont(r.p, k, true)); });
		Object.keys(polys).forEach(function (g) { land.push(polys[g]); });
		gf3Bord.forEach(function (a) { bord.push(cont(a, k, false)); });
		for (var lo = -180; lo < 180; lo += 10) grid.push([[-85, lo + k], [85, lo + k]]);
	});
	for (var la = -80; la <= 80; la += 10) grid.push([[la, -540], [la, 540]]);
	gfGeoLayer = L.layerGroup([
		L.polyline(grid, L.extend({ color: "#59c3ff", weight: 1, opacity: 0.08 }, o)),
		L.polygon(land, L.extend({ fill: false, color: "#59c3ff", weight: 4.4, opacity: 0.16 }, o)),
		L.polygon(land, L.extend({ fillColor: "#18242a", fillOpacity: 1, color: "#59c3ff", weight: 1.1, opacity: 0.95 }, o)),
		L.polyline(bord, L.extend({ color: "#59c3ff", weight: 0.7, opacity: 0.3, dashArray: "2 3" }, o))
	]).addTo(map);
}
function gf3Init() {
	var bs = document.querySelectorAll("#gf_views button"), box = document.getElementById("gf_3d");
	for (var i = 0; i < bs.length; i++) {
		var v = bs[i].getAttribute("data-v");
		bs[i].insertAdjacentHTML("afterbegin", gf3IconSvg(v, 16, "currentColor"));
	}
	/* tocco: scheda del server; trascinamento: ruota il globo */
	function redrawSoon() { if (!gf3Raf) gf3Raf = requestAnimationFrame(function () { gf3Raf = 0; gf3Draw(); }); }
	box.addEventListener("pointerdown", function (e) {
		gf3Active = true;   /* da qui la rotella fa zoom */
		if (e.target.closest && e.target.closest(".gf3-zoom")) return;
		var tv = gf3Zoom.tilt;
		gf3Drag = { x: e.clientX, y: e.clientY, moved: false, rot: gf3Rot || gf3HomeRot(),
			center: { lat: tv.lat === null ? cfg.lat : tv.lat, lon: tv.lon === null ? cfg.lon : tv.lon } };
	});
	box.addEventListener("pointermove", function (e) {
		if (!gf3Drag) return;
		/* tasto rilasciato fuori dalla finestra: nessun pointerup e' arrivato */
		if (e.pointerType === "mouse" && e.buttons === 0) { gf3Drag = null; return; }
		var dx = e.clientX - gf3Drag.x, dy = e.clientY - gf3Drag.y;
		if (!gf3Drag.moved && Math.abs(dx) + Math.abs(dy) < 4) return;
		if (gfView === "tilt") {
			/* solo col mouse: col dito la pagina deve poter scorrere */
			if (e.pointerType !== "mouse" || !gf3TiltGeo) return;
			gf3Drag.moved = true;
			var g = gf3TiltGeo, tv = gf3Zoom.tilt, c = gf3Drag.center;
			tv.lat = Math.max(-85, Math.min(85, c.lat + dy / (g.K * g.ca)));
			tv.lon = c.lon - dx / (g.K * g.cl);
			redrawSoon();
			return;
		}
		if (gfView !== "globe") return;
		gf3Drag.moved = true;
		gf3Rot = { lat: Math.max(-80, Math.min(80, gf3Drag.rot.lat + dy * 0.35)), lon: gf3Drag.rot.lon - dx * 0.35 };
		redrawSoon();
	});
	window.addEventListener("pointerup", function () { setTimeout(function () { gf3Drag = null; }, 0); });
	/* zoom: rotella del mouse e pulsanti; trascinamento col mouse: sposta la mappa inclinata */
	/* rotella: zoom solo se la vista e' "attiva" (cliccata) o con Ctrl/Cmd, altrimenti la pagina scorre.
	   Il fattore segue l'ampiezza del movimento: il touchpad manda tanti eventi piccoli */
	box.addEventListener("pointerleave", function () { gf3Active = false; });
	box.addEventListener("wheel", function (e) {
		if (!gf3Active && !e.ctrlKey && !e.metaKey) { gf3WheelHint(); return; }
		e.preventDefault();
		var d = e.deltaY * (e.deltaMode === 1 ? 33 : e.deltaMode === 2 ? 400 : 1);
		gf3ZoomBy(Math.pow(1.2, Math.max(-1, Math.min(1, -d / 100))));
	}, { passive: false });
	function pick(e) {
		var t = e.target.closest ? e.target.closest(".gf3-hit") : null;
		gf3Pick = t ? t.getAttribute("data-ip") || "" : "";
		gf3Draw();
	}
	box.addEventListener("click", function (e) {
		var zb = e.target.closest ? e.target.closest(".gf3-zoom button") : null;
		if (zb) { var z = zb.getAttribute("data-z"); if (z === "reset") gf3ResetView(); else gf3ZoomBy(z === "in" ? 1.5 : 1 / 1.5); return; }
		if (!(gf3Drag && gf3Drag.moved)) pick(e);
	});
	/* tastiera: Invio o Spazio su un'etichetta aprono la sua scheda */
	box.addEventListener("keydown", function (e) {
		if ((e.key === "Enter" || e.key === " ") && e.target.closest && e.target.closest(".gf3-hit")) { e.preventDefault(); pick(e); }
	});
	window.addEventListener("resize", function () { if (gfView !== "map") gf3Draw(); });
	var saved = "map";
	try { saved = localStorage.getItem("gf_view") || "map"; } catch (e) { /* nessuna preferenza salvata */ }
	gf3LoadLand();   /* coste per tutte e tre le viste, Mappa compresa */
	gfSetView(saved);
}

function updateModeBadge() {
	var en = document.getElementById("gf_enable").checked, mode = document.getElementById("gf_mode").value;
	var b = document.getElementById("gf_modebadge");
	if (!en) { b.className = "gf-stat gf-off"; b.innerHTML = T("DISATTIVATO", "DISABLED"); }
	else if (mode === "spectate") { b.className = "gf-stat gf-spec"; b.innerHTML = T("SPETTATORE (nessun blocco)", "SPECTATOR (no blocking)"); }
	else { b.className = "gf-stat gf-on"; b.innerHTML = T("FILTRO ATTIVO", "FILTER ACTIVE"); }
	if (en) b.innerHTML += " &middot; " + GF_GAMES[document.getElementById("gf_game").value].name;
	var pl = intField("gf_pinglimit");
	if (en && pl > 0) b.innerHTML += " &middot; Ping &le; " + pl + " ms";
}
</script>
</head>
<body onload="initial();" class="bg">
<div id="TopBanner"></div>
<div id="Loading" class="popup_bg"></div>
<iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0"></iframe>
<form method="post" name="form" action="start_apply.htm" target="hidden_frame">
<input type="hidden" name="current_page" value="">
<input type="hidden" name="next_page" value="">
<input type="hidden" name="group_id" value="">
<input type="hidden" name="modified" value="0">
<input type="hidden" name="action_mode" value="apply">
<input type="hidden" name="action_wait" value="3">
<input type="hidden" name="first_time" value="">
<input type="hidden" name="action_script" value="restart_geofilter">
<input type="hidden" name="preferred_lang" id="preferred_lang" value="<% nvram_get("preferred_lang"); %>">
<input type="hidden" name="firmver" value="<% nvram_get("firmver"); %>">
<input type="hidden" name="amng_custom" id="amng_custom" value="">
<table class="content" align="center" cellpadding="0" cellspacing="0">
<tr>
<td width="17">&nbsp;</td>
<td valign="top" width="202">
<div id="mainMenu"></div>
<div id="subMenu"></div>
</td>
<td valign="top">
<div id="tabMenu" class="submenuBlock"></div>
<table width="98%" border="0" align="left" cellpadding="0" cellspacing="0">
<tr><td align="left" valign="top">
<table width="760px" border="0" cellpadding="5" cellspacing="0" bordercolor="#6b8fa3" class="FormTitle" id="FormTitle">
<tr><td bgcolor="#4D595D" colspan="3" valign="top">
<div id="ax" class="ax">
<div>&nbsp;</div>
<div class="formfonttitle">Traffic Analyzer - Geo-Filter</div>
<div style="margin:10px 0 10px 5px;" class="splitLine"></div>
<div class="formfontdesc" data-en="Limits online matches to servers and players within a radius of your location. Drag the <b>home</b> to move the center, drag the <b>white dot</b> on the edge (or use the slider) for the radius, or click on the map.">Limita le partite online a server e giocatori entro un raggio dalla tua posizione.
Trascina la <b>casa</b> per spostare il centro, trascina il <b>pallino bianco</b> sul bordo (o usa la barra) per il raggio,
oppure clicca sulla mappa.</div>

<div class="gf-bar">
	<span id="gf_modebadge" class="gf-stat"></span>
	<span id="gf_daemon"></span>
	<span id="gf_dirty" class="gf-note" style="display:none" data-en="&#9888; Changes not applied">&#9888; Modifiche non applicate</span>
</div>

<div class="gf-bar">
	<input type="text" id="gf_search" class="input_25_table" placeholder="Cerca citta' (es. Milano)" data-en-ph="Search city (e.g. London)"
		onkeydown="if(event.keyCode==13){searchPlace();return false;}">
	<input type="button" class="button_gen" value="Cerca" data-en="Search" onclick="searchPlace();">
	<input type="button" class="button_gen" id="gf_locate_btn" value="Autolocalizza" data-en="Locate me" onclick="autoLocate();">
	<input type="button" class="button_gen" value="Centra" data-en="Center" onclick="fitRadius();">
</div>
<div id="gf_locate_info" style="color:var(--muted);font-size:11px;margin:-4px 0 6px 0"></div>
<div id="gf_server" class="gf-server-panel"></div>

<div class="gf-bar gf-views" id="gf_views">
	<button type="button" data-v="map" onclick="gfSetView('map');"><span data-en="Map">Mappa</span></button>
	<button type="button" data-v="tilt" onclick="gfSetView('tilt');"><span data-en="Tilted">Inclinata</span></button>
	<button type="button" data-v="globe" onclick="gfSetView('globe');"><span data-en="Globe">Globo</span></button>
	<span class="gf-hint" id="gf_view_hint"></span>
</div>
<div id="gf_map"></div>
<div id="gf_3d" style="display:none"></div>
<div id="gf_pick" class="gf3-pick" style="display:none"></div>

<div class="gf-bar">
	<span data-en="Radius">Raggio</span>
	<input type="range" id="gf_radius_range" min="100" max="10000" step="50"
		oninput="setRadius(this.value, true);">
	<input type="text" id="gf_radius" class="input_6_table" maxlength="5" style="width:60px"
		onchange="setRadius(this.value, true);"> km
</div>
<div class="gf-legend" id="gf_legend"></div>

<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable" style="margin-top:10px">
<thead><tr><td colspan="2" data-en="Settings">Impostazioni</td></tr></thead>
<tr>
	<th width="35%" data-en="Enable Geo-Filter">Abilita Geo-Filter</th>
	<td><input type="checkbox" id="gf_enable" onchange="toggleEnable(this);">
		<span style="color:var(--muted);font-size:11px" data-en="When disabled, all servers are unblocked immediately">Disattivando, tutti i server vengono sbloccati subito</span></td>
</tr>
<tr>
	<th data-en="Mode">Modalita'</th>
	<td><select id="gf_mode" class="input_option" onchange="updateModeBadge();markDirty();">
		<option value="filter" data-en="Filter (block out of range)">Filtro (blocca chi e' fuori raggio)</option>
		<option value="spectate" data-en="Spectator (show only, no blocking)">Spettatore (mostra soltanto, non blocca)</option>
	</select></td>
</tr>
<tr>
	<th data-en="Game<br><span style='font-weight:normal;font-size:11px'>Filters only this game's traffic</span>">Gioco<br><span style="font-weight:normal;font-size:11px">Filtra solo il traffico di questo gioco</span></th>
	<td><select id="gf_game" class="input_option" onchange="updateGameUI();markDirty();"></select>
	<div id="gf_game_info" style="color:var(--muted);font-size:11px;margin-top:4px"></div>
	<div id="gf_ports_row" style="display:none;margin-top:4px">
		<span data-en="UDP ports:">Porte UDP:</span> <input type="text" id="gf_ports" class="input_25_table" style="width:200px"
			placeholder="es. 3074-3079,9000" data-en-ph="e.g. 3074-3079,9000" onchange="markDirty();">
	</div></td>
</tr>
<tr>
	<th data-en="Home position (lat / lon)">Posizione casa (lat / lon)</th>
	<td><input type="text" id="gf_lat" class="input_12_table" style="width:90px" onchange="setHome(parseFloat(this.value)||0, cfg.lon, true);">
		<input type="text" id="gf_lon" class="input_12_table" style="width:90px" onchange="setHome(cfg.lat, parseFloat(this.value)||0, true);"></td>
</tr>
<tr>
	<th data-en="Filtered devices<br><span style='font-weight:normal;font-size:11px'>Use a DHCP reservation for the console</span>">Dispositivi filtrati<br><span style="font-weight:normal;font-size:11px">Usa una prenotazione DHCP per la console</span></th>
	<td><div id="gf_devices" class="gf-devices"></div>
		<input type="text" id="gf_newdev" class="input_15_table" placeholder="192.168.50.x" style="width:110px">
		<input type="button" class="button_gen" value="Aggiungi IP" data-en="Add IP" onclick="addManualDevice();"></td>
</tr>
<tr>
	<th data-en="Ping Assist (ms)<br><span style='font-weight:normal;font-size:11px'>Allow out-of-range hosts with a lower ping. 0 = off</span>">Ping Assist (ms)<br><span style="font-weight:normal;font-size:11px">Consenti host fuori raggio con ping inferiore. 0 = non attivo</span></th>
	<td><input type="text" id="gf_ping" class="input_6_table" maxlength="3" style="width:50px" onchange="markDirty();"> ms
		<span class="gf-note" data-en="(0 = off)">(0 = non attivo)</span></td>
</tr>
<tr>
	<th data-en="Ping Limit (ms)<br><span style='font-weight:normal;font-size:11px'>Block the match server if its ping is over the threshold. 0 = off</span>">Ping Limit (ms)<br><span style="font-weight:normal;font-size:11px">Blocca il server della partita se il ping supera la soglia. 0 = non attivo</span></th>
	<td><input type="text" id="gf_pinglimit" class="input_6_table" maxlength="3" style="width:50px" onchange="pingLimitChange(this);"> ms
		<span class="gf-note" data-en="(0 = off: setting 0 turns the Ping Limit off immediately and all servers are unblocked)">(0 = non attivo: impostando 0 il Ping Limit si spegne subito e tutti i server vengono sbloccati)</span>
		<div style="color:var(--muted);font-size:11px;margin-top:4px" data-en="The router measures the server as soon as the match starts (ping, or traceroute if the server does not answer: in that case the value is shown with ~). If it is too slow it is blocked for 15 minutes: the current match is interrupted and the game looks for another one.">Il router misura il server appena inizia la partita (ping, oppure traceroute se il
		server non risponde: in quel caso il valore e' indicato con ~). Se e' troppo lento viene bloccato per 15 minuti:
		la partita in corso si interrompe e il gioco ne cerca un'altra.</div></td>
</tr>
<tr id="gf_tcp_row">
	<th data-en="Also filter TCP<br><span style='font-weight:normal;font-size:11px'>Normally UDP only (game traffic)</span>">Filtra anche TCP<br><span style="font-weight:normal;font-size:11px">Di norma solo UDP (il traffico di gioco)</span></th>
	<td><input type="checkbox" id="gf_tcp" onchange="markDirty();"></td>
</tr>
<tr>
	<th data-en="Allow list">Lista consentiti (Allow)</th>
	<td><textarea id="gf_allow" class="gf-list" onchange="markDirty();"></textarea></td>
</tr>
<tr>
	<th data-en="Deny list">Lista negati (Deny)</th>
	<td><textarea id="gf_deny" class="gf-list" onchange="markDirty();"></textarea></td>
</tr>
</table>

<div class="apply_gen">
	<input type="button" class="button_gen" value="Applica" data-en="Apply" onclick="applySettings();">
	<input type="button" class="button_gen" value="Sblocca tutti" data-en="Unblock all" onclick="flushBlocks();">
</div>
<div style="color:var(--muted);font-size:11px;text-align:center;margin-top:4px" data-en="Apply saves the settings and unblocks all servers (the Allow/Deny buttons in the table and on the map do too). With the filter on, out-of-range servers are blocked again when the game contacts them.">Applica salva le impostazioni e sblocca tutti i server (anche i pulsanti Consenti/Nega nella tabella e sulla mappa). Con il filtro attivo, quelli fuori raggio vengono ribloccati quando il gioco li ricontatta.</div>

<table width="100%" border="1" align="center" cellpadding="4" cellspacing="0" bordercolor="#6b8fa3" class="FormTable_table" id="gf_hosts" style="margin-top:10px">
<thead><tr><td colspan="9"><span data-en="Last 10 detected connections">Ultime 10 connessioni rilevate</span>
	<input type="button" class="button_gen" value="Scarica CSV" data-en="Download CSV" onclick="downloadCSV();" style="float:right;margin-top:-4px"></td></tr></thead>
<tr><th data-en="Status">Stato</th><th data-en="Type">Tipo</th><th>IP</th><th data-en="Location">Localita'</th><th data-en="Distance">Distanza</th><th>Ping</th><th data-en="Device">Dispositivo</th><th data-en="Seen">Visto</th><th data-en="Actions">Azioni</th></tr>
<tbody id="gf_hosts_body"></tbody>
</table>
<div class="gf-note" style="margin-top:8px" data-en="Note: geolocation uses ip-api.com (free external service). Blocked hosts stay blocked for 1 hour (15 minutes if dropped for high ping), until &quot;Unblock all&quot; or until you disable the Geo-Filter.">Nota: la geolocalizzazione usa ip-api.com (servizio esterno gratuito). Gli host bloccati restano bloccati per 1 ora (15 minuti se scartati per ping alto), fino a "Sblocca tutti" o finché non disattivi il Geo-Filter.</div>
<div id="ax_foot"></div>
<div class="ax-credit" id="ax_credit"></div>
</div>
</td></tr></table>
</td></tr></table>
</td>
<td width="10" align="center" valign="top">&nbsp;</td>
</tr>
</table>
</form>
<div id="footer"></div>
</body>
</html>
