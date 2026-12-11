/**
 * The hero's WebGL backdrop: a slow field of liquid jamun light with the
 * Guardian Ring's signal pulse radiating from behind the handset.
 *
 * Plain three.js, one full-screen triangle and one fragment shader. The field
 * (domain-warped noise) is Shakti's own; the liquid-glass body behind the
 * handset is ThreeUI's MIT-licensed Liquid Form shader (see liquidFormGlsl.ts).
 * Loaded only after a WebGL probe, never for reduced motion.
 */
import {
  BufferAttribute,
  BufferGeometry,
  Mesh,
  OrthographicCamera,
  RawShaderMaterial,
  Scene,
  Vector2,
  WebGLRenderer,
} from 'three';
import { LIQUID_FORM_GLSL } from './liquidFormGlsl';

const VERTEX = /* glsl */ `
precision highp float;
attribute vec3 position;
varying vec2 vUv;
void main() {
  vUv = position.xy * 0.5 + 0.5;
  gl_Position = vec4(position.xy, 0.0, 1.0);
}
`;

const FRAGMENT = /* glsl */ `
precision highp float;
varying vec2 vUv;
uniform float uTime;
uniform vec2 uRes;
uniform vec2 uPointer;
uniform vec2 uFocus;
uniform float uScroll;
uniform float uForm;

// Hash-based value noise and fbm (public-domain idioms).
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123); }
float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  mat2 r = mat2(0.8, -0.6, 0.6, 0.8);
  for (int i = 0; i < 4; i++) { v += a * noise(p); p = r * p * 2.02; a *= 0.5; }
  return v;
}
${LIQUID_FORM_GLSL}

void main() {
  float aspect = uRes.x / max(uRes.y, 1.0);
  vec2 p = vec2(vUv.x * aspect, vUv.y);
  float t = uTime * 0.045;

  // Domain warp: two fbm passes bend the field into slow liquid folds.
  vec2 q = vec2(fbm(p * 1.6 + vec2(0.0, t)), fbm(p * 1.6 + vec2(5.2, -t)));
  vec2 pointer = vec2(uPointer.x * aspect, uPointer.y);
  float pull = exp(-3.5 * length(p - pointer));
  vec2 r = vec2(
    fbm(p * 1.4 + 3.0 * q + vec2(1.7, 9.2) + 0.12 * t + pull * 0.35),
    fbm(p * 1.4 + 3.0 * q + vec2(8.3, 2.8) - 0.09 * t)
  );
  float f = fbm(p * 1.2 + 2.6 * r);

  vec3 night = vec3(0.043, 0.035, 0.090);
  vec3 jamun = vec3(0.368, 0.133, 0.780);
  vec3 lilac = vec3(0.804, 0.714, 1.0);
  vec3 peacock = vec3(0.055, 0.561, 0.639);

  vec3 col = night;
  col = mix(col, jamun * 0.85, smoothstep(0.25, 0.95, f) * 0.9);
  col = mix(col, peacock * 0.55, smoothstep(0.55, 1.0, r.y) * 0.35);
  // Specular folds: thin bright ridges where the warp folds over itself.
  float ridge = smoothstep(0.012, 0.0, abs(f - 0.62)) * 0.55 + smoothstep(0.02, 0.0, abs(r.x - 0.58)) * 0.25;
  col += lilac * ridge * 0.35;

  // The Guardian Ring pulse: soft rings radiating from behind the handset.
  vec2 focus = vec2(uFocus.x * aspect, uFocus.y);
  float d = length(p - focus);
  float wave = sin(d * 26.0 - uTime * 1.1) * 0.5 + 0.5;
  float rings = pow(wave, 18.0) * smoothstep(0.95, 0.15, d) * smoothstep(0.05, 0.18, d);
  col += lilac * rings * 0.16;
  col += jamun * exp(-d * 3.2) * 0.35;

  // ThreeUI Liquid Form: a liquid-glass body behind the handset.
  // Offset up and left of the handset so the form shows around it.
  vec2 ouv = (vUv - uFocus - vec2(-0.07, 0.05)) * uRes / min(uRes.x, uRes.y) * 1.35;
  if (uForm > 0.5) {
    vec4 form = liquidForm(ouv, uTime * 0.8, (uPointer - uFocus) * 2.0, 5.5);
    col = mix(col, form.rgb * 1.25, form.a * 0.92);
  }

  // Pointer light and a vignette that settles into the page ground.
  col += lilac * pull * 0.07;
  float vig = smoothstep(1.25, 0.25, length((vUv - 0.5) * vec2(1.15, 1.0)));
  col = mix(night, col, vig);
  col = mix(col, night, smoothstep(0.35, 0.0, vUv.y) * 0.85 + uScroll * 0.4);

  gl_FragColor = vec4(col, 1.0);
}
`;

export interface HeroShaderHandle {
  setPaused(paused: boolean): void;
  setScroll(progress: number): void;
  destroy(): void;
}

export function mountHeroShader(canvas: HTMLCanvasElement): HeroShaderHandle {
  const renderer = new WebGLRenderer({ canvas, antialias: false, alpha: false, powerPreference: 'low-power' });
  // The field is soft, so it renders at a reduced resolution and is scaled up.
  const pixelRatio = Math.min(window.devicePixelRatio || 1, 1.25) * 0.6;
  renderer.setPixelRatio(pixelRatio);

  const geometry = new BufferGeometry();
  geometry.setAttribute('position', new BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
  const uniforms = {
    uTime: { value: 0 },
    uRes: { value: new Vector2(1, 1) },
    uPointer: { value: new Vector2(0.7, 0.55) },
    uFocus: { value: new Vector2(0.72, 0.5) },
    uScroll: { value: 0 },
    uForm: { value: 0 },
  };
  const material = new RawShaderMaterial({ vertexShader: VERTEX, fragmentShader: FRAGMENT, uniforms, depthTest: false, depthWrite: false });
  const scene = new Scene();
  const mesh = new Mesh(geometry, material);
  mesh.frustumCulled = false;
  scene.add(mesh);
  const camera = new OrthographicCamera(-1, 1, 1, -1, 0, 1);

  const target = new Vector2(0.7, 0.55);
  let paused = false;
  let visible = true;
  let raf = 0;
  let last = 0;
  let clock = 0;
  // Quality governor. The field alone is drawn first; the raymarched form is
  // added only if those frames are fast, and dropped again if it slows the
  // page. If even the field is slow (software WebGL), animation stops and the
  // last frame stays as a still image.
  type Quality = 'probe' | 'form' | 'field' | 'still';
  // Test hook: screenshot tooling on software WebGL can pin the full quality.
  const pinned = (window as Window & { __SHAKTI_HERO_QUALITY__?: string }).__SHAKTI_HERO_QUALITY__ === 'form';
  let quality: Quality = pinned ? 'form' : 'probe';
  let sampled = 0;
  let spent = 0;
  let wide = true;

  function resize() {
    const { clientWidth: w, clientHeight: h } = canvas;
    if (!w || !h) return;
    renderer.setSize(w, h, false);
    uniforms.uRes.value.set(w, h);
    // The handset sits right of centre on wide screens and below the copy on narrow ones.
    if (w >= 1024) uniforms.uFocus.value.set(0.72, 0.5);
    else uniforms.uFocus.value.set(0.5, 0.3);
    // On narrow screens the handset covers the form, so it is not drawn at all.
    wide = w >= 1024;
    uniforms.uForm.value = wide && quality === 'form' ? 1 : 0;
  }

  function frame(now: number) {
    raf = 0;
    const raw = last ? now - last : 0;
    const delta = Math.min(raw / 1000, 0.05);
    if (raw > 0 && !pinned && (quality === 'probe' || quality === 'form')) {
      sampled += 1;
      spent += raw;
      if (sampled === 24) {
        const average = spent / sampled;
        sampled = 0;
        spent = 0;
        if (quality === 'probe') quality = average < 22 ? 'form' : average > 45 ? 'still' : 'field';
        else if (average > 40) quality = 'field';
        uniforms.uForm.value = wide && quality === 'form' ? 1 : 0;
      }
    }
    last = now;
    clock += delta;
    uniforms.uTime.value = clock;
    uniforms.uPointer.value.lerp(target, 1 - Math.exp(-delta * 3));
    renderer.render(scene, camera);
    schedule();
  }

  function schedule() {
    if (!raf && !paused && visible && quality !== 'still') raf = requestAnimationFrame(frame);
  }

  function onPointer(event: PointerEvent) {
    const r = canvas.getBoundingClientRect();
    target.set((event.clientX - r.left) / r.width, 1 - (event.clientY - r.top) / r.height);
  }

  // rAF stops while the tab is hidden; the first frame back would count the
  // whole time away as one slow frame, so the governor starts its sample again.
  function onVisibility() {
    last = 0;
    sampled = 0;
    spent = 0;
  }
  document.addEventListener('visibilitychange', onVisibility);

  const ro = new ResizeObserver(resize);
  ro.observe(canvas);
  const io = new IntersectionObserver(([entry]) => {
    visible = entry.isIntersecting;
    last = 0;
    schedule();
  });
  io.observe(canvas);
  window.addEventListener('pointermove', onPointer, { passive: true });
  resize();
  renderer.render(scene, camera);
  schedule();

  return {
    setPaused(value) {
      paused = value;
      last = 0;
      if (paused && raf) { cancelAnimationFrame(raf); raf = 0; }
      schedule();
    },
    setScroll(progress) {
      uniforms.uScroll.value = Math.min(1, Math.max(0, progress));
      if (paused) renderer.render(scene, camera);
    },
    destroy() {
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
      window.removeEventListener('pointermove', onPointer);
      document.removeEventListener('visibilitychange', onVisibility);
      geometry.dispose();
      material.dispose();
      renderer.dispose();
    },
  };
}
