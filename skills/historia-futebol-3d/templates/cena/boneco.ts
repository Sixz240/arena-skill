// Bonecos no estilo "história do futebol": cabeça redonda grande com sombra 3D, olhos ovais pretos com brilho,
// sobrancelha grossa, tronco em barril com o uniforme, calção curto, pernas e braços de palito, mãos de bolinha preta.
// Espaço de desenho 600 x 1000 (sola em y = 975), igual ao toon.ts, para usar o mesmo Pool/Actor do cast.ts.
// Medidas (STYLE_BIBLE): cabeça D = 340 (~42 % da altura), tronco .7 D de altura, calção .2 D, pernas .6 D,
// palitos .055 D, mãos r .045 D, olhos .07 x .11 D a .32 D de distância, contorno .022 D.
import type { Pen } from "./toon";

export type Cabelo = "liso" | "crespo" | "careca" | "grisalho" | "topete" | "boina" | "palha" | "nenhum";
export type Gola = "v" | "polo" | "redonda" | "cordao";
export type Cara = "normal" | "sorriso" | "dentes" | "bravo" | "surpreso" | "triste" | "serio" | "grito";
export type Pose = "baixo" | "comemora" | "dois" | "cintura" | "aponta";
export type Roupa = {
  pele: string; cabelo: Cabelo; corCabelo?: string; bigode?: string; oculos?: boolean;
  camisa: string; listras?: string[]; listraLarg?: number; manga?: string; gola?: Gola; corGola?: string; escudo?: string; numero?: string;
  calcao: string; meiao: string; chuteira?: string;
  terno?: { cor: string; gravata: string }; // técnico / dirigente: paletó, camisa branca, gravata, calça comprida
};
export type Opts = { cara?: Cara; pose?: Pose; olhar?: number; piscar?: number };

const INK = "#1b1718";
const D = 320, CX = 300, SOLA = 975;
const W = D * 0.013; // contorno
type P = [number, number];

const hex = (c: string) => { const n = parseInt(c.slice(1), 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; };
const rgb = (a: number[]) => "#" + a.map((v) => Math.max(0, Math.min(255, Math.round(v))).toString(16).padStart(2, "0")).join("");
export const clarear = (c: string, k: number) => rgb(hex(c).map((v) => v + (255 - v) * k));
export const escurecer = (c: string, k: number) => rgb(hex(c).map((v) => v * (1 - k)));

const caminho = (g: CanvasRenderingContext2D, pts: P[], fechar = true) => {
  g.beginPath(); g.moveTo(pts[0][0], pts[0][1]);
  for (let i = 1; i < pts.length; i++) g.lineTo(pts[i][0], pts[i][1]);
  if (fechar) g.closePath();
};
const contorno = (g: CanvasRenderingContext2D, w = W) => { g.lineWidth = w; g.strokeStyle = INK; g.lineJoin = "round"; g.lineCap = "round"; g.stroke(); };
const palito = (g: CanvasRenderingContext2D, pts: P[], cor: string, larg = D * 0.055) => {
  caminho(g, pts, false); g.lineJoin = "round"; g.lineCap = "round";
  g.lineWidth = larg + 2 * W * 0.8; g.strokeStyle = INK; g.stroke();
  g.lineWidth = larg; g.strokeStyle = cor; g.stroke();
};
/** barril: retângulo arredondado mais largo embaixo */
const barril = (x: number, y0: number, y1: number, wTop: number, wBot: number, r: number): P[] => {
  const pts: P[] = [], n = 14;
  const lado = (s: number) => { for (let i = 0; i <= n; i++) { const u = i / n, y = y0 + r + (y1 - y0 - 2 * r) * u, w = wTop + (wBot - wTop) * Math.sin(u * Math.PI / 2); pts.push([x + s * w / 2, y]); } };
  for (let i = 0; i <= 8; i++) { const a = Math.PI + (i / 8) * Math.PI / 2; pts.push([x - wTop / 2 + r + Math.cos(a) * r, y0 + r + Math.sin(a) * r]); }
  for (let i = 0; i <= 8; i++) { const a = 1.5 * Math.PI + (i / 8) * Math.PI / 2; pts.push([x + wTop / 2 - r + Math.cos(a) * r, y0 + r + Math.sin(a) * r]); }
  lado(1);
  for (let i = 0; i <= 8; i++) { const a = (i / 8) * Math.PI / 2; pts.push([x + wBot / 2 - r + Math.cos(a) * r, y1 - r + Math.sin(a) * r]); }
  for (let i = 0; i <= 8; i++) { const a = Math.PI / 2 + (i / 8) * Math.PI / 2; pts.push([x - wBot / 2 + r + Math.cos(a) * r, y1 - r + Math.sin(a) * r]); }
  const esq: P[] = []; for (let i = n; i >= 0; i--) { const u = i / n, y = y0 + r + (y1 - y0 - 2 * r) * u, w = wTop + (wBot - wTop) * Math.sin(u * Math.PI / 2); esq.push([x - w / 2, y]); }
  return [...pts, ...esq];
};

export const desenhaBoneco = (pen: Pen, o: Roupa, op: Opts = {}) => {
  const g = (pen as unknown as { g: CanvasRenderingContext2D }).g;
  const cara = op.cara ?? "normal", pose = op.pose ?? "baixo", olhar = op.olhar ?? 0;
  const terno = !!o.terno;
  // ---- medidas verticais ----
  const pe = SOLA, perna = D * (terno ? 0.7 : 0.62), quadril = pe - D * 0.07 - perna;
  const calcaoTop = quadril - D * 0.2, tronTop = calcaoTop - D * 0.66, hc = tronTop + D * 0.08 - D * 0.5;
  const tw = D * 0.84, tb = D * 0.88;
  // ---- sombra de luz: vem de cima à esquerda ----
  // ---- pernas ----
  for (const s of [-1, 1]) {
    const x = CX + s * D * 0.12;
    if (terno) palito(g, [[x, quadril - 4], [x, pe - D * 0.05]], o.terno!.cor, D * 0.1);
    else {
      palito(g, [[x, quadril - 4], [x, pe - D * 0.05]], o.pele);
      palito(g, [[x, quadril + perna * 0.38], [x, pe - D * 0.05]], o.meiao, D * 0.07);
    }
    g.beginPath(); g.ellipse(x + s * D * 0.035, pe - D * 0.035, D * 0.085, D * 0.045, 0, 0, Math.PI * 2);
    g.fillStyle = o.chuteira ?? "#151515"; g.fill(); contorno(g, W * 0.7);
  }
  // ---- braços (atrás do tronco) ----
  const ombroY = tronTop + D * 0.12, manga = terno ? o.terno!.cor : (o.manga ?? o.camisa);
  const bracos: Record<Pose, [P[], P[]]> = {
    baixo: [[[-0.4, 0.02], [-0.5, 0.3], [-0.52, 0.62]], [[0.4, 0.02], [0.5, 0.3], [0.52, 0.62]]],
    comemora: [[[-0.4, 0.02], [-0.5, 0.3], [-0.52, 0.62]], [[0.4, 0.02], [0.56, -0.28], [0.6, -0.72]]],
    dois: [[[-0.4, 0.02], [-0.58, -0.28], [-0.62, -0.72]], [[0.4, 0.02], [0.58, -0.28], [0.62, -0.72]]],
    cintura: [[[-0.4, 0.02], [-0.64, 0.22], [-0.4, 0.42]], [[0.4, 0.02], [0.64, 0.22], [0.4, 0.42]]],
    aponta: [[[-0.4, 0.02], [-0.5, 0.32], [-0.48, 0.6]], [[0.4, 0.02], [0.62, -0.05], [0.88, -0.12]]],
  };
  const maos: P[] = [];
  for (const b of bracos[pose]) {
    const pts = b.map(([x, y]) => [CX + x * D, ombroY + y * D] as P);
    palito(g, pts.slice(0, -1).concat([[pts[pts.length - 1][0], pts[pts.length - 1][1] - D * 0.04]]), manga, D * 0.1);
    maos.push(pts[pts.length - 1]);
  }
  // ---- calção ----
  if (!terno) {
    const sh = barril(CX, calcaoTop - D * 0.04, quadril + D * 0.07, tb * 0.9, tb * 1.0, D * 0.12);
    caminho(g, sh); g.fillStyle = o.calcao; g.fill(); contorno(g);
    caminho(g, [[CX, quadril - D * 0.06], [CX, quadril + D * 0.05]], false); contorno(g, W * 0.6);
  }
  // ---- tronco ----
  const tronco = barril(CX, tronTop, calcaoTop + D * 0.02, tw, tb, D * 0.1);
  const base = terno ? o.terno!.cor : o.camisa;
  caminho(g, tronco);
  const gr = g.createLinearGradient(CX - tb / 2, 0, CX + tb / 2, 0);
  gr.addColorStop(0, clarear(base, 0.12)); gr.addColorStop(0.55, base); gr.addColorStop(1, escurecer(base, 0.22));
  g.fillStyle = gr; g.fill();
  g.save(); caminho(g, tronco); g.clip();
  if (!terno && o.listras?.length) {
    const lw = (o.listraLarg ?? 0.11) * D;
    for (let i = -6, k = 0; i <= 6; i++, k++) {
      g.fillStyle = o.listras[((k % o.listras.length) + o.listras.length) % o.listras.length];
      if (k % 2) g.fillRect(CX + i * lw - lw / 2, tronTop - 10, lw, D);
    }
  }
  if (terno) { // camisa branca, gravata, lapelas
    caminho(g, [[CX - D * 0.14, tronTop], [CX, tronTop + D * 0.42], [CX + D * 0.14, tronTop]]); g.fillStyle = "#f4f2ec"; g.fill();
    caminho(g, [[CX - D * 0.035, tronTop + D * 0.05], [CX + D * 0.035, tronTop + D * 0.05], [CX + D * 0.045, tronTop + D * 0.33], [CX, tronTop + D * 0.38], [CX - D * 0.045, tronTop + D * 0.33]]);
    g.fillStyle = o.terno!.gravata; g.fill(); contorno(g, W * 0.6);
    caminho(g, [[CX - D * 0.14, tronTop], [CX - D * 0.2, tronTop + D * 0.3], [CX, tronTop + D * 0.42]], false); contorno(g, W * 0.6);
    caminho(g, [[CX + D * 0.14, tronTop], [CX + D * 0.2, tronTop + D * 0.3], [CX, tronTop + D * 0.42]], false); contorno(g, W * 0.6);
  }
  // sombra suave embaixo
  const sg = g.createLinearGradient(0, tronTop, 0, calcaoTop);
  sg.addColorStop(0, "rgba(0,0,0,0)"); sg.addColorStop(1, "rgba(20,10,30,0.18)"); g.fillStyle = sg; g.fillRect(CX - D, tronTop, 2 * D, D);
  g.restore();
  caminho(g, tronco); contorno(g);
  // gola
  if (!terno) {
    const gc = o.corGola ?? INK, gy = tronTop + D * 0.02;
    g.lineCap = "round"; g.lineJoin = "round";
    if (o.gola === "polo" || o.gola === "cordao") {
      for (const s of [-1, 1]) { caminho(g, [[CX + s * D * 0.2, gy - D * 0.01], [CX + s * D * 0.16, gy + D * 0.11], [CX + s * D * 0.025, gy + D * 0.07], [CX + s * D * 0.02, gy - D * 0.01]]); g.fillStyle = gc; g.fill(); contorno(g, W); }
      if (o.gola === "cordao") {
        g.strokeStyle = gc === INK ? "#ddd" : gc; g.lineWidth = D * 0.014;
        for (let k = 0; k < 3; k++) { const y = gy + D * (0.08 + k * 0.05); caminho(g, [[CX - D * 0.03, y], [CX + D * 0.03, y + D * 0.03]], false); g.stroke(); caminho(g, [[CX + D * 0.03, y], [CX - D * 0.03, y + D * 0.03]], false); g.stroke(); }
      }
    } else {
      const v = o.gola === "v" ? D * 0.13 : D * 0.06;
      caminho(g, [[CX - D * 0.13, gy], [CX, gy + v], [CX + D * 0.13, gy]], false);
      g.lineWidth = D * 0.04; g.strokeStyle = gc; g.stroke(); contorno(g, W * 0.4);
    }
    if (o.escudo) {
      const ex = CX + D * 0.17, ey = tronTop + D * 0.2, r = D * 0.055;
      caminho(g, [[ex - r, ey - r], [ex + r, ey - r], [ex + r, ey + r * 0.2], [ex, ey + r * 1.3], [ex - r, ey + r * 0.2]]); g.fillStyle = o.escudo; g.fill(); contorno(g, W * 0.5);
    }
    if (o.numero) { g.font = `900 ${D * 0.14}px sans-serif`; g.textAlign = "center"; g.fillStyle = o.corGola ?? INK; g.fillText(o.numero, CX - D * 0.15, tronTop + D * 0.26); }
  }
  // mãos de bolinha
  for (const [x, y] of maos) { g.beginPath(); g.arc(x, y, D * 0.05, 0, Math.PI * 2); g.fillStyle = INK; g.fill(); }

  // ---- cabeça ----
  const R = D / 2;
  if (o.cabelo === "palha") { // aba atrás
    g.beginPath(); g.ellipse(CX, hc - R * 0.62, R * 1.25, R * 0.2, 0, Math.PI, 0); g.fillStyle = escurecer("#e7cc86", 0.15); g.fill(); contorno(g, W * 0.7);
  }
  g.beginPath(); g.arc(CX, hc, R, 0, Math.PI * 2);
  const hg = g.createRadialGradient(CX - R * 0.32, hc - R * 0.38, R * 0.1, CX, hc, R * 1.02);
  hg.addColorStop(0, clarear(o.pele, 0.16)); hg.addColorStop(0.6, o.pele); hg.addColorStop(1, escurecer(o.pele, 0.2));
  g.fillStyle = hg; g.fill();
  // cabelo
  g.save(); g.beginPath(); g.arc(CX, hc, R, 0, Math.PI * 2); g.clip();
  const cc = o.corCabelo ?? "#1d1c22";
  if (o.cabelo === "liso" || o.cabelo === "topete") {
    g.beginPath(); g.moveTo(CX - R * 1.1, hc - R * 0.05);
    g.quadraticCurveTo(CX - R * 0.85, hc - R * 0.55, CX - R * 0.2, hc - R * 0.5);
    g.quadraticCurveTo(CX + R * 0.5, hc - R * 0.62, CX + R * 1.1, hc - R * 0.1);
    g.lineTo(CX + R * 1.1, hc - R * 1.2); g.lineTo(CX - R * 1.1, hc - R * 1.2); g.closePath();
    g.fillStyle = cc; g.fill();
    g.strokeStyle = "rgba(200,200,210,.55)"; g.lineWidth = D * 0.008;
    for (let k = 0; k < 6; k++) { g.beginPath(); const y = hc - R * (0.92 - k * 0.07); g.moveTo(CX - R * (0.1 - k * 0.05), y); g.quadraticCurveTo(CX + R * 0.35, y - R * 0.08, CX + R * (0.85 - k * 0.04), y + R * 0.18); g.stroke(); }
  } else if (o.cabelo === "crespo") {
    g.beginPath(); g.moveTo(CX - R * 1.1, hc - R * 0.2);
    for (let k = 0; k <= 12; k++) { const x = CX - R + (k / 12) * 2 * R; g.lineTo(x, hc - R * 0.48 + (k % 2 ? -R * 0.05 : R * 0.03)); }
    g.lineTo(CX + R * 1.1, hc - R * 0.2); g.lineTo(CX + R * 1.1, hc - R * 1.2); g.lineTo(CX - R * 1.1, hc - R * 1.2); g.closePath();
    g.fillStyle = cc; g.fill();
    g.fillStyle = clarear(cc, 0.12);
    for (let k = 0; k < 26; k++) { const a = Math.PI * (1.05 + (k / 26) * 0.9), rr = R * (0.6 + (k % 3) * 0.12); g.beginPath(); g.arc(CX + Math.cos(a) * rr, hc + Math.sin(a) * rr, D * 0.025, 0, Math.PI * 2); g.fill(); }
  } else if (o.cabelo === "grisalho") {
    for (const s of [-1, 1]) { g.beginPath(); g.ellipse(CX + s * R * 0.95, hc - R * 0.1, R * 0.32, R * 0.45, 0, 0, Math.PI * 2); g.fillStyle = cc === "#1d1c22" ? "#b9b9be" : cc; g.fill(); }
  } else if (o.cabelo === "boina") {
    g.beginPath(); g.ellipse(CX, hc - R * 0.78, R * 1.1, R * 0.5, 0, 0, Math.PI * 2); g.fillStyle = cc === "#1d1c22" ? "#5e6064" : cc; g.fill();
  }
  g.restore();
  g.beginPath(); g.arc(CX, hc, R, 0, Math.PI * 2); contorno(g);
  if (o.cabelo === "liso" || o.cabelo === "topete" || o.cabelo === "crespo") { // volume acima da cabeça
    g.beginPath(); g.ellipse(CX + R * 0.04, hc - R * 0.62, R * 0.86, R * 0.44, 0, Math.PI * 1.02, Math.PI * 1.98);
    g.fillStyle = o.corCabelo ?? "#1d1c22"; g.fill(); contorno(g);
    g.strokeStyle = "rgba(200,200,210,.5)"; g.lineWidth = D * 0.008;
    for (let k = 0; k < 4; k++) { g.beginPath(); g.ellipse(CX + R * 0.1, hc - R * 0.6, R * (0.7 - k * 0.12), R * (0.34 - k * 0.06), 0, Math.PI * 1.15, Math.PI * 1.75); g.stroke(); }
  }
  if (o.cabelo === "boina") {
    g.beginPath(); g.ellipse(CX + R * 0.05, hc - R * 0.42, R * 0.95, R * 0.12, 0, 0, Math.PI); g.fillStyle = escurecer(cc === "#1d1c22" ? "#5e6064" : cc, 0.25); g.fill(); contorno(g, W * 0.7);
  }
  if (o.cabelo === "palha") {
    const pc = "#e7cc86";
    caminho(g, [[CX - R * 0.62, hc - R * 0.62], [CX - R * 0.58, hc - R * 1.18], [CX + R * 0.58, hc - R * 1.18], [CX + R * 0.62, hc - R * 0.62]]);
    g.fillStyle = pc; g.fill(); contorno(g, W * 0.8);
    g.fillStyle = "#2b2730"; g.fillRect(CX - R * 0.61, hc - R * 0.82, R * 1.22, R * 0.15);
    g.beginPath(); g.ellipse(CX, hc - R * 0.6, R * 1.25, R * 0.17, 0, 0, Math.PI); g.fillStyle = pc; g.fill(); contorno(g, W * 0.7);
  }
  // ---- rosto ----
  const ex = R * 0.32, ey = hc - R * 0.02 + (o.cabelo === "palha" ? R * 0.05 : 0), ox = olhar * R * 0.06;
  const fech = op.piscar ?? 0;
  for (const s of [-1, 1]) {
    const x = CX + s * ex + ox;
    if (fech > 0.5) { caminho(g, [[x - R * 0.08, ey], [x + R * 0.08, ey]], false); contorno(g, D * 0.018); continue; }
    const ry = R * (cara === "surpreso" ? 0.17 : 0.13) * (1 - fech * 0.7);
    g.beginPath(); g.ellipse(x, ey, R * 0.07, ry * 0.85, 0, 0, Math.PI * 2); g.fillStyle = INK; g.fill();
    g.beginPath(); g.arc(x + R * 0.025, ey - ry * 0.4, R * 0.024, 0, Math.PI * 2); g.fillStyle = "#fff"; g.fill();
  }
  // sobrancelhas
  g.lineCap = "round"; g.strokeStyle = INK; g.lineWidth = D * 0.036;
  for (const s of [-1, 1]) {
    const x = CX + s * ex + ox, y = ey - R * 0.28;
    g.beginPath();
    if (cara === "bravo" || cara === "grito") { g.moveTo(x + s * R * 0.16, y - R * 0.06); g.lineTo(x - s * R * 0.1, y + R * 0.07); }
    else if (cara === "surpreso") { g.moveTo(x - R * 0.13, y - R * 0.06); g.quadraticCurveTo(x, y - R * 0.16, x + R * 0.13, y - R * 0.06); }
    else if (cara === "triste") { g.moveTo(x + s * R * 0.14, y + R * 0.06); g.lineTo(x - s * R * 0.1, y - R * 0.05); }
    else { g.moveTo(x - R * 0.13, y); g.quadraticCurveTo(x, y - R * 0.08, x + R * 0.13, y); }
    g.stroke();
  }
  if (o.oculos) for (const s of [-1, 1]) { g.beginPath(); g.arc(CX + s * ex + ox, ey, R * 0.19, 0, Math.PI * 2); contorno(g, D * 0.014); }
  // boca
  const my = hc + R * 0.42, mx = CX + ox * 0.6;
  if (o.bigode) { g.beginPath(); g.moveTo(mx - R * 0.3, my - R * 0.04); g.quadraticCurveTo(mx - R * 0.15, my - R * 0.26, mx, my - R * 0.14); g.quadraticCurveTo(mx + R * 0.15, my - R * 0.26, mx + R * 0.3, my - R * 0.04); g.quadraticCurveTo(mx, my - R * 0.1, mx - R * 0.3, my - R * 0.04); g.fillStyle = o.bigode; g.fill(); }
  g.lineWidth = D * 0.02; g.strokeStyle = INK;
  if (cara === "dentes" || cara === "grito") {
    const w = R * 0.36, h = R * (cara === "grito" ? 0.26 : 0.2);
    g.beginPath(); g.roundRect(mx - w, my - h, 2 * w, 2 * h, R * 0.08); g.fillStyle = "#fff"; g.fill(); contorno(g, D * 0.016);
    g.lineWidth = D * 0.01; for (const k of [-0.5, 0, 0.5]) { g.beginPath(); g.moveTo(mx + k * w, my - h); g.lineTo(mx + k * w, my + h); g.stroke(); }
    g.beginPath(); g.moveTo(mx - w, my); g.lineTo(mx + w, my); g.stroke();
  } else if (cara === "surpreso") { g.beginPath(); g.ellipse(mx, my, R * 0.1, R * 0.13, 0, 0, Math.PI * 2); g.fillStyle = "#5a1e28"; g.fill(); contorno(g, D * 0.014); }
  else if (cara === "sorriso") { g.beginPath(); g.moveTo(mx - R * 0.22, my - R * 0.04); g.quadraticCurveTo(mx, my + R * 0.16, mx + R * 0.22, my - R * 0.04); g.stroke(); }
  else if (cara === "triste" || cara === "bravo") { g.beginPath(); g.moveTo(mx - R * 0.16, my + R * 0.05); g.quadraticCurveTo(mx, my - R * 0.06, mx + R * 0.16, my + R * 0.05); g.stroke(); }
  else { g.beginPath(); g.moveTo(mx - R * 0.15, my); g.lineTo(mx + R * 0.15, my); g.stroke(); }
};
