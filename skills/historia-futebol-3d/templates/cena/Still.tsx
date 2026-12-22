// Derby still: one frame in the cartoon-3D style. A Palestra player celebrating in front of a white picket fence,
// a straw-hat crowd on a bank behind it and painted trees. Reuses the skill's toon/cast/shade/ink/lens/grade code.
import React, { useEffect, useMemo, useState } from "react";
import * as THREE from "three";
import { AbsoluteFill, continueRender, delayRender, getInputProps } from "remotion";
import { ThreeCanvas } from "@remotion/three";
import { useThree } from "@react-three/fiber";
import { EffectComposer } from "@react-three/postprocessing";
import { BlendFunction, BloomEffect, ToneMappingEffect, ToneMappingMode } from "postprocessing";
import { InkPass, NOINK } from "./ink";
import { LensBlur } from "./lensblur";
import { GradeEffect, GRADES, GRADE_STRENGTH } from "./grade";
import { LIGHTS, LOOK } from "./lights";
import { TONE, CHAR, twoTone, untone } from "./shade";
import { Pool, Actor } from "./cast";
import { bodyFront, fxContact, Outfit, Expr, INK, SKINS } from "./toon";
import { grassHD } from "./paint";
import { criaBoneco } from "./boneco3d";
import { desenhaBoneco, Roupa, Opts as BOpts, Cara } from "./boneco";

const L = { ...LIGHTS.day, az: 125, el: 42 }, K = LOOK.day;
const rnd = (i: number, s = 0) => { const v = Math.sin(i * 127.1 + s * 311.7) * 43758.5453; return v - Math.floor(v); };

const CAM = new THREE.Vector3(0.25, 1.1, 3.9), LOOKAT = new THREE.Vector3(0.15, 1.2, 0), FOV = 40;

const mat = (c: string) => twoTone(new THREE.MeshLambertMaterial({ color: c }));
const tex = (m: THREE.MeshLambertMaterial, t: THREE.Texture) => { m.map = t; return m; };


function buildWorld(root: THREE.Group) {
  // sky dome (5 stops, tone-map inverted), like world.ts
  const cs = K.sky.c.map((c) => untone(c));
  const e = K.sky.e.map((d) => (d * Math.PI) / 180);
  const sky = new THREE.Mesh(new THREE.SphereGeometry(1100, 48, 24), new THREE.ShaderMaterial({
    uniforms: { c0: { value: cs[0] }, c1: { value: cs[1] }, c2: { value: cs[2] }, c3: { value: cs[3] }, c4: { value: cs[4] }, e: { value: new THREE.Vector4(e[1], e[2], e[3], e[4]) } },
    vertexShader: "varying vec3 vP; void main(){ vP = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }",
    fragmentShader: `uniform vec3 c0, c1, c2, c3, c4; uniform vec4 e; varying vec3 vP;
      void main(){ float el = asin(clamp(normalize(vP).y, -1.0, 1.0));
        vec3 c = mix(c0, c1, smoothstep(0.0, e.x, el)); c = mix(c, c2, smoothstep(e.x, e.y, el));
        c = mix(c, c3, smoothstep(e.y, e.z, el)); c = mix(c, c4, smoothstep(e.z, e.w, el)); gl_FragColor = vec4(c, 1.0); }`,
    side: THREE.BackSide, depthWrite: false, fog: false,
  }));
  sky.renderOrder = -1; sky.frustumCulled = false; sky.layers.set(NOINK); root.add(sky);

  // ground: painted grass, a worn dirt patch near the camera
  const g = new THREE.Mesh(new THREE.PlaneGeometry(400, 400), tex(mat("#ffffff"), (() => { const t = grassHD(); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(90, 90); return t; })()));
  (g.material as THREE.MeshLambertMaterial).color.set("#6f7d4a");
  g.rotation.x = -Math.PI / 2; g.receiveShadow = true; root.add(g);
  const dirt = new THREE.Mesh(new THREE.CircleGeometry(1.6, 40), mat("#7a6a48"));
  void dirt;

  // bank behind the fence where the crowd stands (rising terraces of earth)
  const bankM = mat("#7a6a44");
  for (let r = 0; r < 6; r++) {
    const b = new THREE.Mesh(new THREE.BoxGeometry(80, 0.35 + r * 0.35, 1.1), bankM);
    b.position.set(0, (0.35 + r * 0.35) / 2, -7.2 - r * 1.1); b.castShadow = true; b.receiveShadow = true; root.add(b);
  }

  // white picket fence (z = -6)
  const white = mat("#f1ece0");
  const picket = new THREE.BoxGeometry(0.09, 1.05, 0.035); picket.translate(0, 0.525, 0);
  const n = 220, pk = new THREE.InstancedMesh(picket, white, n);
  const m4 = new THREE.Matrix4();
  for (let i = 0; i < n; i++) { m4.makeTranslation(-17.5 + i * 0.16, 0, -6); pk.setMatrixAt(i, m4); }
  pk.castShadow = true; pk.receiveShadow = true; root.add(pk);
  const tip = new THREE.ConeGeometry(0.064, 0.1, 4); tip.rotateY(Math.PI / 4); tip.translate(0, 1.1, 0);
  const tips = new THREE.InstancedMesh(tip, white, n);
  for (let i = 0; i < n; i++) { m4.makeTranslation(-17.5 + i * 0.16, 0, -6); tips.setMatrixAt(i, m4); }
  root.add(tips);
  for (const y of [0.3, 0.82]) { const r = new THREE.Mesh(new THREE.BoxGeometry(35, 0.09, 0.05), white); r.position.set(0, y, -6.05); r.castShadow = true; root.add(r); }
  for (let i = 0; i < 18; i++) { const p = new THREE.Mesh(new THREE.BoxGeometry(0.12, 1.2, 0.12), white); p.position.set(-17 + i * 2, 0.6, -6.08); root.add(p); }

  // trees: trunks + clustered painted foliage, three depth layers
  const trunkM = mat("#5e4630");
  const leafTex = (() => { const t = grassHD().clone(); t.needsUpdate = true; t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(7, 7); return t; })();
  const leaf = ["#5a8236", "#6c9442", "#4a7030", "#7aa04c", "#527a32"].map((c) => new THREE.MeshLambertMaterial({ color: c, map: leafTex }));
  const blob = new THREE.IcosahedronGeometry(1, 2);
  { // toon trick: bend foliage normals upward/outward so crowns read lit and bright, not dark undersides
    const nn = blob.attributes.normal as THREE.BufferAttribute, v = new THREE.Vector3();
    for (let i = 0; i < nn.count; i++) { v.set(nn.getX(i), nn.getY(i), nn.getZ(i)).multiplyScalar(1.2).add(new THREE.Vector3(0.1, 0.45, 0.15)).normalize(); nn.setXYZ(i, v.x, v.y, v.z); }
  }
  for (let i = 0; i < 46; i++) {
    const row = i % 3, x = -34 + (i / 46) * 68 + rnd(i, 1) * 3, z = -22 - row * 6 - rnd(i, 2) * 3, h = 4 + rnd(i, 3) * 2.5;
    const t = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.34, h, 7), trunkM); t.position.set(x, h / 2, z); t.castShadow = true; root.add(t);
    for (let k = 0; k < 7; k++) {
      const s = 1.6 + rnd(i * 7 + k, 4) * 1.4;
      const f = new THREE.Mesh(blob, leaf[(i + k) % 5]);
      f.position.set(x + (rnd(i * 7 + k, 5) - 0.5) * 5, h + (rnd(i * 7 + k, 6) - 0.3) * 3.2, z + (rnd(i * 7 + k, 7) - 0.5) * 3);
      f.scale.set(s, s * 0.9, s); f.castShadow = false; f.receiveShadow = false; root.add(f);
    }
  }
  // far hedge line so no sky shows through low between trunks
  const hedge = new THREE.Mesh(new THREE.BoxGeometry(200, 5, 2), leaf[4]); hedge.position.set(0, 1.5, -40); root.add(hedge);
}

type Person = { r?: Roupa; op?: BOpts; o?: Outfit; fo?: Record<string, unknown>; x: number; y: number; z: number };
const PELES = ["#f2c49b", "#e5ad7f", "#c98a5a", "#8d5a37", "#6b4128"];
const PALESTRA: Roupa = { pele: PELES[1], cabelo: "liso", camisa: "#1f6b3e", gola: "cordao", corGola: "#f1efe6", calcao: "#f1efe6", meiao: "#1f6b3e", chuteira: "#3a2414" };
const MATE: Roupa = { ...PALESTRA, pele: PELES[3], cabelo: "crespo" };
const ternos = ["#3a3a44", "#4a3a2a", "#2e3440", "#56483a", "#3d4a3a", "#5a4a5a"];
const MODO_SKILL = true; // true = boneco original da skill (toon.ts) com a variante pqv
function cast(): Person[] {
  const out: Person[] = []; let i = 0;
  const ex: Expr[] = ["grin", "laugh", "cheer", "relief_open", "smile_closed", "shock"];
  for (let r = 0; r < 6; r++) {
    const y = 0.35 + r * 0.35, z = -7.0 - r * 1.1;
    for (let c = 0; c < 26; c++) {
      const x = -9.5 + c * 0.75 + (r % 2) * 0.37 + (rnd(i, 8) - 0.5) * 0.2;
      const hat = rnd(i, 9) < 0.6 ? "boater" : rnd(i, 10) < 0.6 ? "cap" : "hair";
      const o: Outfit = { pqv: true, jacket: ternos[i % 6], pants: "#33333a", boots: "#2a2020", hat, cap: "#5e6064", hair: "#9a9aa0", skin: PELES[Math.floor(rnd(i, 11) * 5)],
        collar: "#f1efe6", moustache: rnd(i, 12) < 0.3 ? "#2a1d16" : undefined };
      out.push({ o, fo: { mode: "stand", expr: ex[Math.floor(rnd(i, 13) * 6)], wave: rnd(i, 14) < 0.3 ? 0.7 : undefined, seed: (i % 7) + 1, look: rnd(i, 16) - 0.5 }, x, y, z });
      i++;
    }
  }
  const time: Outfit = { pqv: true, jacket: "#1f6b3e", pants: "#f1efe6", shorts: "#f1efe6", boots: "#3a2414", hat: "hair", hair: "#1c1a20", collar: "#f1efe6", laces: true, legSkin: true, socks: "#1f6b3e", skin: PELES[1] };
  out.push({ o: { ...time, skin: PELES[3], hair: "#241a14" }, fo: { mode: "stand", expr: "smile_closed", seed: 4, facing: -1, look: -0.6 }, x: 1.15, y: 0, z: -1.2 });
  out.push({ o: time, fo: { mode: "stand", expr: "cheer", wave: 1, seed: 2 }, x: 0, y: 0, z: 0 });
  return out;
}

const tier = (d: number): [number, number, number] => (d < 3.2 ? [1800, 3000, 3.0] : d < 6.5 ? [1080, 1800, 1.8] : d < 16 ? [480, 800, 0.8] : [240, 400, 0.4]);

const Inner: React.FC = () => {
  const { camera, scene } = useThree();
  const cam = camera as THREE.PerspectiveCamera;
  const fx = useMemo(() => ({
    ink: new InkPass(scene, cam),
    lens: new LensBlur({ maxCoC: 24, nearScale: 1.2 }),
    bloom: new BloomEffect({ blendFunction: BlendFunction.ADD, intensity: 0.5, luminanceThreshold: 1.0, luminanceSmoothing: 0.2, mipmapBlur: true, levels: 6, radius: 0.6 }),
    tone: new ToneMappingEffect({ mode: ToneMappingMode.NEUTRAL }),
    grade: new GradeEffect(GRADES.day, GRADE_STRENGTH.day),
  }), [scene, cam]);
  const root = useMemo(() => {
    const R = new THREE.Group();
    buildWorld(R);
    // uniforms from the day preset (world.ts does this per frame)
    TONE.uLitCol.value.set(...L.lit); TONE.uShadeCol.value.set(...L.shade); TONE.uShadeLift.value.set(...L.lift);
    TONE.uLambert.value = L.lambert; TONE.uSideK.value = L.sideK; TONE.uTerm.value = L.term; TONE.uBounce.value.set(...K.bounce); TONE.uSat.value = K.sat;
    CHAR.uCharTint.value.set(...L.charTint); CHAR.uCharShade.value = L.charShade; CHAR.uGrad.value = L.charGrad;
    CHAR.uBodyGrad.value = L.bodyGrad; CHAR.uSideTint.value.set(...L.sideTint);
    // camera
    cam.position.copy(CAM); cam.fov = FOV; cam.near = 0.2; cam.far = 1500; cam.lookAt(LOOKAT); cam.rotateZ((-2.5 * Math.PI) / 180); cam.updateProjectionMatrix(); cam.updateMatrixWorld();
    // sun: camera-relative az/el (az 0 = straight ahead)
    const fwd = LOOKAT.clone().sub(CAM).setY(0).normalize(), right = new THREE.Vector3().crossVectors(fwd, new THREE.Vector3(0, 1, 0)).normalize();
    const az = (L.az * Math.PI) / 180, el = (L.el * Math.PI) / 180;
    const sunDir = fwd.clone().multiplyScalar(Math.cos(az)).add(right.clone().multiplyScalar(Math.sin(az))).multiplyScalar(Math.cos(el)).add(new THREE.Vector3(0, Math.sin(el), 0)).normalize();
    const sun = new THREE.DirectionalLight(L.sunCol, L.sunI);
    sun.position.copy(sunDir.clone().multiplyScalar(60)); sun.target.position.set(0, 0, -6);
    sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096);
    const sc = sun.shadow.camera as THREE.OrthographicCamera; sc.left = -30; sc.right = 30; sc.top = 30; sc.bottom = -30; sc.near = 1; sc.far = 160;
    sun.shadow.bias = L.bias; sun.shadow.normalBias = L.normalBias;
    R.add(sun, sun.target, new THREE.HemisphereLight(L.sky, L.ground, L.hemiI));
    scene.fog = new THREE.Fog(untone(L.fog), L.fogNear, L.fogFar);
    // characters as lit cards
    const pool = new Pool(), used: Actor[] = [];
    const sx = sunDir.dot(right), sy = -sunDir.y, light = Math.round(Math.atan2(sy, sx) / (Math.PI / 4)) * (Math.PI / 4);
    const contacts: THREE.Mesh[] = [];
    for (const p of cast()) {
      const a = new Actor(R);
      const d = CAM.distanceTo(new THREE.Vector3(p.x, p.y + 1.2, p.z));
      const [w, h, k] = tier(d);
            a.r = p.o ? pool.req(`${JSON.stringify(p.o)}|${JSON.stringify(p.fo)}`, w, h, k, (pen) => bodyFront(pen, p.o!, { ...(p.fo as object), light })) : pool.req(`${JSON.stringify(p.r)}|${JSON.stringify(p.op)}`, w, h, k, (pen) => desenhaBoneco(pen, p.r!, p.op!));
      a.mesh.visible = true; a.mesh.position.set(p.x, p.y, p.z);
      a.mesh.rotation.set(0, Math.atan2(CAM.x - p.x, CAM.z - p.z), 0);
      used.push(a);
      if (p.z > -1) { // contact shadow pool under the near players
        const cv = document.createElement("canvas"); cv.width = cv.height = 128; const t = new THREE.CanvasTexture(cv);
        // fxContact draws into a Pen-like canvas through the pool; simpler: a radial multiply blob
        const g2 = cv.getContext("2d")!; const gr = g2.createRadialGradient(64, 64, 4, 64, 64, 62);
        gr.addColorStop(0, "rgba(40,36,70,0.55)"); gr.addColorStop(1, "rgba(40,36,70,0)"); g2.fillStyle = gr; g2.fillRect(0, 0, 128, 128); t.needsUpdate = true;
        const m = new THREE.Mesh(new THREE.PlaneGeometry(0.9, 0.45), new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false }));
        m.rotation.x = -Math.PI / 2; m.position.set(p.x + 0.12, 0.02, p.z + 0.05); m.layers.set(NOINK); contacts.push(m); R.add(m);
      }
    }
    pool.flush(); for (const a of used) a.bind();
    // heróis em 3D de verdade
    const noInk = (o: THREE.Object3D) => o.traverse((c) => c.layers.set(NOINK));
    const heroi = criaBoneco({ pele: "#e5ad7f", cabelo: "liso", camisa: "#1f6b3e", gola: "#f1efe6", cordao: true, calcao: "#f1efe6", meiao: "#1f6b3e", perna: "#e5ad7f", tenis: "#3a2414" }, "dentes", "comemora");
    heroi.rotation.y = Math.atan2(CAM.x, CAM.z) * 0.6; noInk(heroi); if (!MODO_SKILL) R.add(heroi);
    const mate = criaBoneco({ pele: "#8d5a37", cabelo: "crespo", camisa: "#1f6b3e", gola: "#f1efe6", cordao: true, calcao: "#f1efe6", meiao: "#1f6b3e", perna: "#8d5a37", tenis: "#3a2414" }, "sorriso", "cintura");
    mate.position.set(1.05, 0, -1.3); mate.rotation.y = -0.3; noInk(mate); if (!MODO_SKILL) R.add(mate);
    // grama de fios perto da câmera
    const fio = new THREE.ConeGeometry(0.012, 0.09, 3); fio.translate(0, 0.045, 0);
    const fm = new THREE.MeshLambertMaterial({ color: "#5d8f34" });
    const N = 70000, gi = new THREE.InstancedMesh(fio, fm, N), mm = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), cor = new THREE.Color();
    for (let i = 0; i < N; i++) {
      const x = (rnd(i, 30) - 0.5) * 9, z = 2.8 - rnd(i, 31) * 8.5;
      e.set((rnd(i, 32) - 0.5) * 0.6, rnd(i, 33) * 6.28, (rnd(i, 34) - 0.5) * 0.6); q.setFromEuler(e);
      const k = 0.7 + rnd(i, 35) * 0.9; mm.compose(new THREE.Vector3(x, 0, z), q, new THREE.Vector3(k, k, k)); gi.setMatrixAt(i, mm);
      gi.setColorAt(i, cor.setHSL(0.26 + rnd(i, 36) * 0.04, 0.5, 0.25 + rnd(i, 37) * 0.15));
    }
    gi.receiveShadow = true; gi.layers.set(NOINK); R.add(gi);
    void fxContact;
    return R;
  }, [scene, cam]);
  useEffect(() => () => fx.ink.dispose(), [fx]);
  // focus on the hero's eyes
  const fwdv = new THREE.Vector3(); cam.getWorldDirection(fwdv);
  fx.lens.focus = new THREE.Vector3(0, 1.55, 0).sub(cam.position).dot(fwdv);
  fx.lens.cInf = Number((getInputProps() as { cinf?: number }).cinf ?? 13);
  return (
    <>
      <primitive object={root} dispose={null} />
      <EffectComposer multisampling={4}>
        <primitive object={fx.ink} dispose={null} />
        <primitive object={fx.lens.pre} dispose={null} />
        <primitive object={fx.lens.main} dispose={null} />
        <primitive object={fx.bloom} dispose={null} />
        <primitive object={fx.tone} dispose={null} />
        <primitive object={fx.grade} dispose={null} />
      </EffectComposer>
    </>
  );
};

export const DerbyStill: React.FC = () => {
  const [h] = useState(() => delayRender("derby still"));
  useEffect(() => { const t = setTimeout(() => continueRender(h), 1500); return () => clearTimeout(t); }, [h]);
  return (
    <AbsoluteFill style={{ background: "#cfe3f2" }}>
      <ThreeCanvas width={1080} height={1920} shadows gl={{ antialias: false, stencil: false, toneMappingExposure: 1.0 }} camera={{ fov: FOV, near: 0.2, far: 1500 }}>
        <Inner />
      </ThreeCanvas>
    </AbsoluteFill>
  );
};
