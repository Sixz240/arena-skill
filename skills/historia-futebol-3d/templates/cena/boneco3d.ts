// Boneco 3D de verdade (malhas three.js): cabeça esfera grande com rosto pintado, corpo em pílula com uniforme,
// mangas curtas bufantes, braços e pernas de tubo fino, mãos esferas pretas, tênis arredondados.
// Contorno: casca invertida preta (inverted hull) em cada peça. Escala: altura total ~1.75 m.
import * as THREE from "three";

export type Cara3 = "normal" | "dentes" | "sorriso" | "triste" | "bravo" | "surpreso" | "fechado";
export type Pose3 = "baixo" | "comemora" | "dois" | "cintura";
export type Roupa3 = {
  pele: string; cabelo: "liso" | "crespo" | "careca" | "grisalho" | "palha" | "boina"; corCabelo?: string;
  camisa: string; listras?: string; gola?: string; cordao?: boolean; escudo?: string; numero?: string;
  calcao: string; perna?: string; meiao?: string; tenis?: string; bigode?: string;
};

const INK = "#141214";
const HEAD = 0.4, BODY_R = 0.31, BODY_L = 0.2;
const Y_HIP = 0.6, Y_BODY = Y_HIP + BODY_R + BODY_L / 2 - 0.06, Y_HEAD = Y_BODY + BODY_L / 2 + BODY_R + HEAD * 0.72;

const hull = (geo: THREE.BufferGeometry, w: number) => {
  const m = new THREE.ShaderMaterial({
    uniforms: { w: { value: w } },
    vertexShader: "uniform float w; void main(){ vec3 p = position + normal * w; gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0); }",
    fragmentShader: `void main(){ gl_FragColor = vec4(${new THREE.Color(INK).toArray().map((v) => v.toFixed(3)).join(",")}, 1.0); }`,
    side: THREE.BackSide,
  });
  return new THREE.Mesh(geo, m);
};
const mat = (c: string | THREE.Texture, rough = 0.55) =>
  typeof c === "string" ? new THREE.MeshStandardMaterial({ color: c, roughness: rough, metalness: 0 })
    : new THREE.MeshStandardMaterial({ map: c, roughness: rough, metalness: 0 });
const peca = (g: THREE.Group, geo: THREE.BufferGeometry, m: THREE.Material, w = 0.012) => {
  const me = new THREE.Mesh(geo, m); me.castShadow = true; me.receiveShadow = true; g.add(me);
  if (w > 0) { const h = hull(geo, w); me.add(h); }
  return me;
};
const canvas = (w: number, h: number, draw: (g: CanvasRenderingContext2D) => void) => {
  const c = document.createElement("canvas"); c.width = w; c.height = h; draw(c.getContext("2d")!);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
};

/** textura equiretangular da cabeça: pele + rosto centrado em u = .25 (frente +z) */
const texCabeca = (o: Roupa3, cara: Cara3) => canvas(2048, 1024, (g) => {
  g.fillStyle = o.pele; g.fillRect(0, 0, 2048, 1024);
  const cx = 512, cy = 540, U = 1024 / Math.PI; // px por radiano (vertical); horizontal igual no equador
  const ex = 0.33 * U, ey = cy - 0.02 * U;
  g.fillStyle = INK; g.strokeStyle = INK; g.lineCap = "round";
  for (const s of [-1, 1]) {
    const x = cx + s * ex;
    if (cara === "fechado") { g.lineWidth = 9; g.beginPath(); g.arc(x, ey - 10, 26, 0.2 * Math.PI, 0.8 * Math.PI); g.stroke(); }
    else {
      const ry = cara === "surpreso" ? 38 : 31;
      g.beginPath(); g.ellipse(x, ey, 27, ry * 1.55, 0, 0, Math.PI * 2); g.fill();
      g.fillStyle = "#fff"; g.beginPath(); g.arc(x + 9, ey - ry * 0.7, 10, 0, Math.PI * 2); g.fill(); g.fillStyle = INK;
    }
    // sobrancelha
    g.lineWidth = 17; g.beginPath();
    const by = ey - 92;
    if (cara === "bravo") { g.moveTo(x + s * 34, by - 14); g.lineTo(x - s * 26, by + 10); }
    else if (cara === "triste") { g.moveTo(x + s * 30, by + 10); g.lineTo(x - s * 26, by - 8); }
    else if (cara === "surpreso") { g.moveTo(x - 28, by - 6); g.quadraticCurveTo(x, by - 26, x + 28, by - 6); }
    else { g.moveTo(x - 28, by + 2); g.quadraticCurveTo(x, by - 12, x + 28, by + 2); }
    g.stroke();
  }
  const my = cy + 0.4 * U;
  if (o.bigode) { g.fillStyle = o.bigode; g.beginPath(); g.ellipse(cx - 34, my - 30, 40, 16, -0.2, 0, Math.PI * 2); g.ellipse(cx + 34, my - 30, 40, 16, 0.2, 0, Math.PI * 2); g.fill(); }
  g.lineWidth = 12; g.strokeStyle = INK; g.fillStyle = INK;
  if (cara === "dentes") {
    const w = 120, h = 58; g.fillStyle = "#fff"; g.beginPath(); g.roundRect(cx - w, my - h, 2 * w, 2 * h, 16); g.fill(); g.stroke();
    g.lineWidth = 7; for (const k of [-0.5, 0, 0.5]) { g.beginPath(); g.moveTo(cx + k * w, my - h); g.lineTo(cx + k * w, my + h); g.stroke(); }
    g.beginPath(); g.moveTo(cx - w, my); g.lineTo(cx + w, my); g.stroke();
  } else if (cara === "sorriso") { g.beginPath(); g.moveTo(cx - 44, my - 8); g.quadraticCurveTo(cx, my + 30, cx + 44, my - 8); g.stroke(); }
  else if (cara === "triste" || cara === "bravo") { g.beginPath(); g.moveTo(cx - 32, my + 10); g.quadraticCurveTo(cx, my - 14, cx + 32, my + 10); g.stroke(); }
  else if (cara === "surpreso") { g.fillStyle = "#4a1820"; g.beginPath(); g.ellipse(cx, my, 20, 26, 0, 0, Math.PI * 2); g.fill(); g.stroke(); }
  else { g.beginPath(); g.moveTo(cx - 30, my); g.lineTo(cx + 30, my); g.stroke(); }
});

/** textura do corpo (CapsuleGeometry: u em volta, v de baixo para cima): calção embaixo, camisa em cima */
const texCorpo = (o: Roupa3) => canvas(1024, 1024, (g) => {
  const corte = 1024 * (1 - 0.3); // y do canvas onde termina a camisa (v = .34)
  g.fillStyle = o.camisa; g.fillRect(0, 0, 1024, corte);
  if (o.listras) { g.fillStyle = o.listras; for (let i = 0; i < 16; i += 2) g.fillRect((i / 16) * 1024, 0, 1024 / 16, corte); }
  g.fillStyle = o.calcao; g.fillRect(0, corte, 1024, 1024 - corte);
  g.fillStyle = INK; g.fillRect(0, corte - 5, 1024, 10);
  // frente = u .75 em CapsuleGeometry (LatheGeometry começa em +z? ajustado por rotação do corpo)
  const fx = 1024 * 0.5;
  if (o.escudo) { g.fillStyle = o.escudo; g.strokeStyle = INK; g.lineWidth = 5; g.beginPath(); const x = fx + 120, y = 330; g.moveTo(x - 26, y - 26); g.lineTo(x + 26, y - 26); g.lineTo(x + 26, y + 6); g.lineTo(x, y + 34); g.lineTo(x - 26, y + 6); g.closePath(); g.fill(); g.stroke(); }
  if (o.cordao) { g.strokeStyle = o.gola ?? "#f1efe6"; g.lineWidth = 9; for (let k = 0; k < 3; k++) { const y = 250 + k * 42; g.beginPath(); g.moveTo(fx - 16, y); g.lineTo(fx + 16, y + 20); g.moveTo(fx + 16, y); g.lineTo(fx - 16, y + 20); g.stroke(); } }
  if (o.numero) { g.fillStyle = o.gola ?? "#fff"; g.font = "900 90px sans-serif"; g.textAlign = "center"; g.fillText(o.numero, fx - 110, 360); }
});

const tubo = (pts: THREE.Vector3[], r: number) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 24, r, 10, false);

export function criaBoneco(o: Roupa3, cara: Cara3 = "normal", pose: Pose3 = "baixo"): THREE.Group {
  const G = new THREE.Group();
  const V = (x: number, y: number, z: number) => new THREE.Vector3(x, y, z);
  // pernas
  const corPerna = o.perna ?? INK;
  for (const s of [-1, 1]) {
    const x = s * 0.11;
    peca(G, tubo([V(x, Y_HIP + 0.05, 0), V(x, 0.08, 0)], 0.026), mat(corPerna), 0.008);
    if (o.meiao) peca(G, tubo([V(x, 0.36, 0), V(x, 0.08, 0)], 0.034), mat(o.meiao), 0.008);
    const t = new THREE.SphereGeometry(1, 24, 16); t.scale(0.085, 0.06, 0.14); t.translate(x + s * 0.01, 0.055, 0.045);
    peca(G, t, mat(o.tenis ?? "#1c1c20", 0.4), 0.008);
  }
  // corpo (pílula)
  const bodyGeo = new THREE.CapsuleGeometry(BODY_R, BODY_L, 16, 40); bodyGeo.scale(1, 1, 0.82);
  const body = peca(G, bodyGeo, mat(texCorpo(o), 0.42), 0.014);
  body.position.y = Y_BODY; body.rotation.y = Math.PI; // u .25 do canvas para a frente
  // gola
  const gola = new THREE.TorusGeometry(0.15, 0.03, 10, 32); gola.rotateX(Math.PI / 2 - 0.25);
  const golaM = peca(G, gola, mat(o.gola ?? o.camisa), 0.008); golaM.position.set(0, Y_BODY + BODY_L / 2 + BODY_R * 0.62, 0.1);
  // braços
  const ombroY = Y_BODY + BODY_L / 2 + 0.05;
  const poses: Record<Pose3, [number, number, number][][]> = {
    baixo: [[[-0.31, 0, 0], [-0.36, -0.22, 0.02], [-0.34, -0.46, 0.04]], [[0.31, 0, 0], [0.36, -0.22, 0.02], [0.34, -0.46, 0.04]]],
    comemora: [[[-0.31, 0, 0], [-0.36, -0.22, 0.02], [-0.34, -0.46, 0.04]], [[0.31, 0, 0], [0.45, 0.2, 0.02], [0.47, 0.48, 0.02]]],
    dois: [[[-0.31, 0, 0], [-0.45, 0.2, 0.02], [-0.47, 0.48, 0.02]], [[0.31, 0, 0], [0.45, 0.2, 0.02], [0.47, 0.48, 0.02]]],
    cintura: [[[-0.31, 0, 0], [-0.48, -0.16, 0.05], [-0.3, -0.3, 0.12]], [[0.31, 0, 0], [0.48, -0.16, 0.05], [0.3, -0.3, 0.12]]],
  };
  for (const b of poses[pose]) {
    const pts = b.map(([x, y, z]) => V(x, ombroY + y, z));
    peca(G, tubo(pts, 0.02), mat(INK), 0);
    const mao = new THREE.Mesh(new THREE.SphereGeometry(0.045, 16, 12), mat(INK, 0.3)); mao.position.copy(pts[2]); mao.castShadow = true; G.add(mao);
    // manga bufante
    const dir = pts[1].clone().sub(pts[0]).normalize();
    const mg = new THREE.CapsuleGeometry(0.075, 0.08, 8, 20);
    const m = peca(G, mg, mat(o.listras ? o.listras : o.camisa, 0.45), 0.01);
    m.position.copy(pts[0].clone().add(dir.clone().multiplyScalar(0.06)));
    m.quaternion.setFromUnitVectors(V(0, 1, 0), dir);
  }
  // cabeça
  const headGeo = new THREE.SphereGeometry(HEAD, 64, 40);
  const head = peca(G, headGeo, mat(texCabeca(o, cara), 0.6), 0.016);
  head.position.y = Y_HEAD;
  // cabelo
  const cc = o.corCabelo ?? "#1e1b22";
  if (o.cabelo === "liso" || o.cabelo === "grisalho") {
    const hg = new THREE.SphereGeometry(HEAD * 1.04, 64, 32, 0, Math.PI * 2, 0, Math.PI * 0.42);
    hg.rotateX(-0.32);
    const tex = canvas(512, 256, (g) => { g.fillStyle = cc; g.fillRect(0, 0, 512, 256); g.strokeStyle = "rgba(255,255,255,.22)"; g.lineWidth = 3; for (let i = 0; i < 40; i++) { g.beginPath(); g.moveTo(i * 13, 0); g.bezierCurveTo(i * 13 + 10, 80, i * 13 - 8, 160, i * 13 + 6, 256); g.stroke(); } });
    const h = peca(G, hg, mat(tex, 0.5), 0.012); h.position.y = Y_HEAD + 0.02;
  } else if (o.cabelo === "crespo") {
    const bola = new THREE.SphereGeometry(0.055, 12, 10), m = mat(cc, 0.8);
    for (let i = 0; i < 90; i++) {
      const th = Math.acos(1 - Math.random() * 0.75), ph = Math.random() * Math.PI * 2;
      const d = V(Math.sin(th) * Math.cos(ph), Math.cos(th), Math.sin(th) * Math.sin(ph));
      if (d.z > 0.55 && d.y < 0.75) continue; // deixa a testa livre
      const b = peca(G, bola, m, 0.008); b.position.copy(d.multiplyScalar(HEAD * 1.0)).add(V(0, Y_HEAD, 0));
    }
  } else if (o.cabelo === "palha") {
    const pal = mat("#e6c97f", 0.8);
    const aba = new THREE.CylinderGeometry(HEAD * 1.25, HEAD * 1.25, 0.025, 40); const a = peca(G, aba, pal, 0.01); a.position.y = Y_HEAD + HEAD * 0.55;
    const cop = new THREE.CylinderGeometry(HEAD * 0.72, HEAD * 0.76, HEAD * 0.42, 40); const c = peca(G, cop, pal, 0.01); c.position.y = Y_HEAD + HEAD * 0.76;
    const fita = new THREE.CylinderGeometry(HEAD * 0.765, HEAD * 0.765, HEAD * 0.12, 40); const f = new THREE.Mesh(fita, mat("#2b2730")); f.position.y = Y_HEAD + HEAD * 0.64; G.add(f);
  } else if (o.cabelo === "boina") {
    const bg = new THREE.SphereGeometry(HEAD * 1.06, 48, 24, 0, Math.PI * 2, 0, Math.PI * 0.3); bg.scale(1, 0.7, 1.08);
    const b = peca(G, bg, mat(cc === "#1e1b22" ? "#5b5d62" : cc, 0.85), 0.01); b.position.set(0, Y_HEAD + HEAD * 0.32, 0.02);
    const pala = new THREE.CylinderGeometry(HEAD * 0.6, HEAD * 0.6, 0.02, 32, 1, false, -Math.PI / 2, Math.PI); const p = peca(G, pala, mat("#4a4c50"), 0.008);
    p.position.set(0, Y_HEAD + HEAD * 0.5, HEAD * 0.55); p.rotation.x = 0.12;
  }
  if (o.cabelo === "grisalho") { /* faixa clara já vem da cor */ }
  return G;
}
