import * as THREE from 'three';
// Pass 1: flat two-tone colour + (normal, part id). Pass 2: ink lines. No outline around the silhouette.
// Bodies are one soft skin: a joint's vertices near its pivot stay with the parent and the turn grows along the limb,
// and the whole body can lean and stretch. Shared by every material.
// melt: how far parts flow together. loose: how much the body gives.
export const look = { melt: 1, loose: 1 };
export const jelly = { lean: { value: new THREE.Vector2() }, tall: { value: 1 }, wob: { value: 0 } };
const VERT = `
uniform mat4 uLocal, uParent; uniform vec4 uTurn; uniform vec3 uP0, uP1; uniform vec2 uReach; uniform float uSkin;
uniform vec2 lean; uniform float tall, wob;
out vec3 vN; out float vD;
vec3 turn(vec3 v, vec3 k, float a){ float c = cos(a), s = sin(a); return v*c + cross(k,v)*s + k*dot(k,v)*(1.0-c); }
void main(){
  vec4 p; vec3 n;
  if(uSkin > 0.5){
    vec3 q = (uLocal * vec4(position,1.0)).xyz; float w = smoothstep(uReach.x, uReach.y, length(q));
    p = uParent * vec4(turn(q, uTurn.xyz, uTurn.w*w) + mix(uP0, uP1, w), 1.0);
    n = mat3(uParent) * turn(mat3(uLocal) * normal, uTurn.xyz, uTurn.w*w);
  } else { p = modelMatrix * vec4(position,1.0); n = mat3(modelMatrix) * normal; }
  float h = max(p.y, 0.0), t = h*h/(h+0.9);
  p.xz += lean * t; p.y *= tall; p.xz *= 1.0 + (1.0-tall)*0.5; p.x += sin(h*2.4)*wob*h*0.4;
  vec4 e = viewMatrix * p; vD = -e.z; vN = normalize(mat3(viewMatrix) * n); gl_Position = projectionMatrix * e;
}`;
const FRAG = `
precision highp float;
layout(location=0) out vec4 oColor; layout(location=1) out vec4 oInfo; layout(location=2) out vec4 oMore;
uniform vec3 color; uniform float part; uniform float glow; in vec3 vN; in float vD;
void main(){
  vec3 n = normalize(gl_FrontFacing ? vN : -vN);
  oColor = vec4(color,1.0); oInfo = vec4(n.xy*0.5+0.5, part, 1.0); oMore = vec4(clamp((vD-9.0)/6.0,0.0,1.0), glow, n.z*0.5+0.5, 1.0);
}`;
let nextPart = 1;
export function toon(hex, { shade, glow = 0, part } = {}) {
  const c = new THREE.Color(hex).convertLinearToSRGB();
  const id = part ?? (nextPart = (nextPart % 250) + 1);
  return new THREE.ShaderMaterial({
    glslVersion: THREE.GLSL3, vertexShader: VERT, fragmentShader: FRAG, side: THREE.DoubleSide,
    uniforms: { color: { value: c }, part: { value: id / 255 }, glow: { value: glow }, ...jelly,
      uSkin: { value: 0 }, uLocal: { value: new THREE.Matrix4() }, uParent: { value: new THREE.Matrix4() }, uTurn: { value: new THREE.Vector4(0, 1, 0, 0) }, uP0: { value: new THREE.Vector3() }, uP1: { value: new THREE.Vector3() }, uReach: { value: new THREE.Vector2(0, 1) } },
  });
}
const FLAT = 'out vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.0,1.0);} ';
// Soft copy of the whole figure: how much body is nearby, and which way that body faces.
const BLUR = `
precision highp float; uniform sampler2D tA, tB; uniform vec2 dir; in vec2 vUv;
layout(location=0) out vec4 oA; layout(location=1) out vec4 oB;
void main(){ vec4 a = vec4(0.0), b = vec4(0.0); float s = 0.0;
  for(int i=-10;i<=10;i++){ float w = exp(-float(i*i)/40.0); vec2 u = vUv + dir*float(i); a += texture(tA,u)*w; b += texture(tB,u)*w; s += w; }
  oA = a/s; oB = b/s; }`;
const COMP = `
precision highp float;
uniform sampler2D tC, tI, tM, tS, tN; uniform vec2 px; uniform float ink, reach;
in vec2 vUv; out vec4 o;
void main(){
  vec4 c = texture(tC, vUv), m = texture(tM, vUv), near = texture(tS, vUv);
  // Corners where parts meet are filled in, so limbs flow out of the body.
  float fill = smoothstep(0.515, 0.535, near.a), al = max(c.a, fill); if(al < 0.004) discard;
  vec3 col = c.rgb/max(c.a, 0.001);
  if(c.a < 0.98 && fill > c.a){ // take the colour of the closest body
    float best = 9.0; vec3 pick = near.rgb/max(near.a, 0.001);
    for(int r=1;r<=8;r++) for(int i=0;i<12;i++){ float a = float(i)*0.5235988, d = float(r)*reach/8.0; vec4 q = texture(tC, vUv+vec2(cos(a),sin(a))*d*px); if(q.a>0.95 && d<best){ best = d; pick = q.rgb; } if(best<9.0 && i==11) r = 9; }
    col = mix(pick, col, c.a);
  }
  o = vec4(col*al, al);
}`;
export class Stage {
  constructor(canvas, size = 220, dpr = 2) {
    this.gl = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: false, premultipliedAlpha: true, preserveDrawingBuffer: true });
    this.gl.outputColorSpace = THREE.LinearSRGBColorSpace;
    this.gl.setClearColor(0, 0); this.gl.autoClear = false;
    this.scene = new THREE.Scene();       // inked character
    this.over = new THREE.Scene();        // effects in front
    this.behind = new THREE.Scene();      // effects behind the character (z < 0)
    this.camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 40);
    const pass = (frag, uniforms, extra) => new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, depthTest: false, depthWrite: false, vertexShader: FLAT, fragmentShader: frag, uniforms, ...extra });
    this.blur = pass(BLUR, { tA: { value: null }, tB: { value: null }, dir: { value: new THREE.Vector2() } });
    this.comp = pass(COMP, { tC: { value: null }, tI: { value: null }, tM: { value: null }, tS: { value: null }, tN: { value: null }, px: { value: new THREE.Vector2() }, ink: { value: 1.3 }, reach: { value: 10 } },
      { transparent: true, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor });
    this.quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), this.comp);
    this.flat = new THREE.Scene(); this.flat.add(this.quad); this.flatCam = new THREE.Camera();
    this.resize(size, dpr);
  }
  // pad > 1 adds room around the figure without changing its size, for tails, toys and stretches
  resize(size, dpr = 2, pad = this.pad ?? 1) {
    this.pad = pad; size *= pad;
    const n = Math.round(size * dpr * 2); // drawn at twice the output size, then scaled down for clean edges
    this.gl.setPixelRatio(1); this.gl.setSize(n, n, false);
    this.rt?.dispose(); this.soft?.forEach(t => t.dispose());
    this.rt = new THREE.WebGLRenderTarget(n, n, { count: 3, samples: 4 });
    this.soft = [0, 1].map(() => new THREE.WebGLRenderTarget(n >> 1, n >> 1, { count: 2, type: THREE.HalfFloatType, depthBuffer: false }));
    const u = this.comp.uniforms; this.n = n;
    u.tC.value = this.rt.textures[0]; u.tI.value = this.rt.textures[1]; u.tM.value = this.rt.textures[2]; u.tS.value = this.soft[1].textures[0]; u.tN.value = this.soft[1].textures[1]; u.px.value.set(1 / n, 1 / n); u.reach.value = n * 0.055 / pad;
    u.ink.value = Math.max(1, n * 0.0040);
    const half = 2.05 * pad, c = this.camera, el = 0.36; // 4.1 world units across, about 20 degrees of tilt
    c.left = -half; c.right = half; c.top = half; c.bottom = -half;
    c.position.set(0, 1.12 + Math.sin(el) * 12, Math.cos(el) * 12); c.lookAt(0, 1.12, 0); c.updateProjectionMatrix();
  }
  render() {
    const g = this.gl;
    g.setRenderTarget(this.rt); g.clear(); g.render(this.scene, this.camera);
    const b = this.blur.uniforms, step = 0.0052 * look.melt / this.pad; this.quad.material = this.blur; // a pair of quick blurs at half size
    b.tA.value = this.rt.textures[0]; b.tB.value = this.rt.textures[1]; b.dir.value.set(step, 0); g.setRenderTarget(this.soft[0]); g.render(this.flat, this.flatCam);
    b.tA.value = this.soft[0].textures[0]; b.tB.value = this.soft[0].textures[1]; b.dir.value.set(0, step); g.setRenderTarget(this.soft[1]); g.render(this.flat, this.flatCam); this.quad.material = this.comp;
    g.setRenderTarget(null); g.clear(); if (this.under) g.render(this.under, this.camera); g.render(this.behind, this.camera); g.render(this.flat, this.flatCam); g.render(this.over, this.camera);
  }
}
