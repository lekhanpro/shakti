'use client';

import { useEffect, useRef } from 'react';
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';

/**
 * The landing page's one 3D scene: the Shakti phone, the SOS pulse, the
 * SMS handoff to five contacts and the guardian's live trail. Scroll drives a
 * single value `t` (0 hero, 1 trigger, 2 countdown, 3 text, 4 tracker); every
 * object is a pure function of `t`, so scrolling back plays the story back.
 *
 * It is decorative: every fact it shows is also in the page's text, and the
 * static screenshots under `.scene-fallback` stay visible without WebGL.
 */

const SCREENS = ['/site/home-dark.webp', '/site/sos-countdown-dark.webp', '/site/sos-active-dark.webp', '/site/map-dark.webp'];
// Brand colours, mirrored from the app tokens (app/globals.css @theme).
const C = {
  plum: 0x7445db,
  lilac: 0xcdb6ff,
  sos: 0xfb7185,
  safe: 0x6ee7b7,
  body: 0x1e1a38,
  grid: 0x5b4f8f,
};

const clamp = (v: number, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const smooth = (a: number, b: number, v: number) => {
  const x = clamp((v - a) / (b - a));
  return x * x * (3 - 2 * x);
};
const mix = (a: number, b: number, k: number) => a + (b - a) * k;

type Key = { t: number; cam: [number, number, number]; look: [number, number, number]; phone: [number, number, number]; ry: number; rx: number; s: number };

function keys(mobile: boolean): Key[] {
  if (mobile) {
    return [
      { t: 0, cam: [0, 0, 8.6], look: [0, -0.4, 0], phone: [0, -2.75, 0], ry: -0.35, rx: 0.1, s: 0.78 },
      { t: 1, cam: [0, 0, 8.4], look: [0, -0.5, 0], phone: [0, 0.45, 0], ry: -0.12, rx: 0.02, s: 0.74 },
      { t: 2, cam: [0, 0, 8.0], look: [0, -0.5, 0], phone: [0, 0.45, 0], ry: 0, rx: 0, s: 0.76 },
      { t: 3, cam: [0, 0.2, 10.5], look: [0, -0.4, 0], phone: [0, 0.2, 0], ry: 0, rx: 0, s: 0.58 },
      { t: 4, cam: [0, 7.2, 6.8], look: [0, -1.2, -0.4], phone: [0, 1.5, 1.4], ry: 0, rx: -0.75, s: 0.42 },
    ];
  }
  return [
    { t: 0, cam: [0, 0, 7.2], look: [0.9, 0, 0], phone: [2.3, -0.1, 0], ry: -0.5, rx: 0.08, s: 1.3 },
    { t: 1, cam: [0, 0, 7.0], look: [0.9, 0, 0], phone: [2.3, 0, 0], ry: -0.18, rx: 0.02, s: 1.15 },
    { t: 2, cam: [0, 0, 6.4], look: [1.1, 0, 0], phone: [2.3, 0, 0], ry: 0, rx: 0, s: 1.1 },
    { t: 3, cam: [0, 0.3, 8.4], look: [1.6, 0.3, 0], phone: [1.9, -0.35, 0], ry: 0.12, rx: 0, s: 0.86 },
    { t: 4, cam: [0.6, 6.2, 5.8], look: [1.6, -1.3, 0], phone: [4.1, 0.2, 0.9], ry: -0.35, rx: -0.45, s: 0.7 },
  ];
}

function sample(ks: Key[], t: number): Key {
  const i = Math.min(ks.length - 2, Math.max(0, Math.floor(t)));
  const a = ks[i];
  const b = ks[i + 1];
  const k = smooth(0, 1, t - i);
  const v3 = (x: [number, number, number], y: [number, number, number]) => [mix(x[0], y[0], k), mix(x[1], y[1], k), mix(x[2], y[2], k)] as [number, number, number];
  return { t, cam: v3(a.cam, b.cam), look: v3(a.look, b.look), phone: v3(a.phone, b.phone), ry: mix(a.ry, b.ry, k), rx: mix(a.rx, b.rx, k), s: mix(a.s, b.s, k) };
}

/** Where the reader is: hero (0 to 1), then the pinned story (1 to 4), then the tail fade. */
function readProgress() {
  const story = document.getElementById('story');
  const hero = document.getElementById('hero');
  const vh = window.innerHeight;
  let t = 0;
  let step = -1;
  let tail = 0;
  if (hero) {
    const r = hero.getBoundingClientRect();
    t = clamp(-r.top / Math.max(1, r.height));
  }
  if (story) {
    const r = story.getBoundingClientRect();
    const run = Math.max(1, r.height - vh);
    const p = clamp(-r.top / run);
    if (r.top <= 0) {
      t = 1 + p * 3;
      step = Math.min(3, Math.floor(p * 4 + 0.001));
    }
    tail = clamp((vh - r.bottom) / (vh * 0.7));
  }
  return { t, step, tail };
}

export default function SceneCanvas() {
  const host = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const el = host.current;
    if (!el) return;
    let renderer: THREE.WebGLRenderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, powerPreference: 'high-performance' });
    } catch {
      return; // No WebGL: the static fallback stays.
    }
    const root = document.documentElement;
    root.classList.add('has-scene');
    renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.75));
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    renderer.toneMapping = THREE.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.05;
    el.appendChild(renderer.domElement);
    renderer.domElement.setAttribute('aria-hidden', 'true');

    const scene = new THREE.Scene();
    const pmrem = new THREE.PMREMGenerator(renderer);
    const envTex = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
    scene.environment = envTex;
    const camera = new THREE.PerspectiveCamera(34, 1, 0.1, 100);

    const key = new THREE.DirectionalLight(0xf1e9ff, 1.4);
    key.position.set(-3, 4, 6);
    scene.add(key, new THREE.AmbientLight(0x6a5aa8, 0.35));
    const rim = new THREE.PointLight(C.plum, 18, 12);
    rim.position.set(3.5, 1.5, -2.5);
    scene.add(rim);

    // ---------- Phone ----------
    const phone = new THREE.Group();
    const W = 1.12;
    const H = 2.36;
    const bodyMat = new THREE.MeshPhysicalMaterial({ color: C.body, metalness: 0.55, roughness: 0.28, clearcoat: 1, clearcoatRoughness: 0.12 });
    const body = new THREE.Mesh(new RoundedBoxGeometry(W, H, 0.11, 6, 0.1), bodyMat);
    phone.add(body);
    const bezel = new THREE.Mesh(new THREE.PlaneGeometry(W - 0.05, H - 0.05), new THREE.MeshBasicMaterial({ color: 0x07060f }));
    bezel.position.z = 0.0565;
    phone.add(bezel);
    const loader = new THREE.TextureLoader();
    const screenGeo = new THREE.PlaneGeometry(W - 0.1, (W - 0.1) * (1128 / 512));
    const screens = SCREENS.map((src, i) => {
      const tex = loader.load(src);
      tex.colorSpace = THREE.SRGBColorSpace;
      tex.anisotropy = 4;
      const m = new THREE.MeshBasicMaterial({ map: tex, transparent: true, opacity: i === 0 ? 1 : 0, toneMapped: false });
      const mesh = new THREE.Mesh(screenGeo, m);
      mesh.position.z = 0.058 + i * 0.0004;
      phone.add(mesh);
      return m;
    });
    // Side key: the power button pressed three times.
    const keyBtn = new THREE.Mesh(new RoundedBoxGeometry(0.04, 0.3, 0.06, 2, 0.015), new THREE.MeshStandardMaterial({ color: C.lilac, metalness: 0.6, roughness: 0.3, emissive: C.plum, emissiveIntensity: 0 }));
    keyBtn.position.set(W / 2 + 0.012, 0.45, 0);
    phone.add(keyBtn);
    scene.add(phone);

    // ---------- SOS pulse ----------
    const pulses = [0, 1, 2].map(() => {
      const m = new THREE.MeshBasicMaterial({ color: C.sos, transparent: true, opacity: 0, side: THREE.DoubleSide, depthWrite: false, blending: THREE.AdditiveBlending });
      const ring = new THREE.Mesh(new THREE.RingGeometry(0.98, 1.0, 96), m);
      ring.position.z = -0.05;
      phone.add(ring);
      return ring;
    });

    // ---------- Contacts and the SMS handoff ----------
    const contacts = new THREE.Group();
    scene.add(contacts);
    const nodeGeo = new THREE.IcosahedronGeometry(0.13, 2);
    const haloGeo = new THREE.RingGeometry(0.2, 0.215, 48);
    const nodes: { mesh: THREE.Mesh; mat: THREE.MeshStandardMaterial; halo: THREE.Mesh; arc: THREE.Mesh; arcMat: THREE.MeshBasicMaterial; count: number; dot: THREE.Mesh; curve: THREE.QuadraticBezierCurve3 }[] = [];
    for (let i = 0; i < 5; i++) {
      const mat = new THREE.MeshStandardMaterial({ color: C.lilac, emissive: C.lilac, emissiveIntensity: 0.55, metalness: 0.1, roughness: 0.4, transparent: true, opacity: 0 });
      const mesh = new THREE.Mesh(nodeGeo, mat);
      const halo = new THREE.Mesh(haloGeo, new THREE.MeshBasicMaterial({ color: C.lilac, transparent: true, opacity: 0, depthWrite: false }));
      mesh.add(halo);
      contacts.add(mesh);
      const arcMat = new THREE.MeshBasicMaterial({ color: C.lilac, transparent: true, opacity: 0.85, depthWrite: false });
      const arc = new THREE.Mesh(new THREE.BufferGeometry(), arcMat);
      scene.add(arc);
      const dot = new THREE.Mesh(new THREE.SphereGeometry(0.045, 16, 16), new THREE.MeshBasicMaterial({ color: 0xf5f2fd, transparent: true, opacity: 0 }));
      scene.add(dot);
      nodes.push({ mesh, mat, halo, arc, arcMat, count: 0, dot, curve: new THREE.QuadraticBezierCurve3() });
    }

    // ---------- Guardian map: a grid of streets and the live trail ----------
    const map = new THREE.Group();
    map.position.set(1.7, -1.55, 0);
    scene.add(map);
    const gridPts: number[] = [];
    for (let x = -7; x <= 7; x += 0.35) for (let z = -5; z <= 4; z += 0.35) gridPts.push(x, 0, z);
    const gridGeo = new THREE.BufferGeometry();
    gridGeo.setAttribute('position', new THREE.Float32BufferAttribute(gridPts, 3));
    const gridMat = new THREE.PointsMaterial({ color: C.grid, size: 0.05, transparent: true, opacity: 0, depthWrite: false });
    map.add(new THREE.Points(gridGeo, gridMat));
    const streetMat = new THREE.LineBasicMaterial({ color: C.lilac, transparent: true, opacity: 0 });
    const streets: [number, number, number, number][] = [[-6, -1.4, 6, -1.4], [-6, 1.05, 6, 1.05], [-2.1, -5, -2.1, 4], [1.4, -5, 1.4, 4], [-6, -3.5, 6, 2.6]];
    for (const [x1, z1, x2, z2] of streets) {
      map.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(x1, 0.001, z1), new THREE.Vector3(x2, 0.001, z2)]), streetMat));
    }
    const trailCurve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(-2.9, 0.02, 2.5), new THREE.Vector3(-2.1, 0.02, 2.2), new THREE.Vector3(-2.1, 0.02, 1.05),
      new THREE.Vector3(0.2, 0.02, 1.05), new THREE.Vector3(1.4, 0.02, 0.2), new THREE.Vector3(1.4, 0.02, -1.4), new THREE.Vector3(3.6, 0.02, -1.4),
    ], false, 'catmullrom', 0.2);
    const trailGeo = new THREE.TubeGeometry(trailCurve, 220, 0.03, 8, false);
    const trailMat = new THREE.MeshBasicMaterial({ color: C.safe, transparent: true, opacity: 0, toneMapped: false });
    const trail = new THREE.Mesh(trailGeo, trailMat);
    map.add(trail);
    const trailCount = trailGeo.index ? trailGeo.index.count : 0;
    const pin = new THREE.Mesh(new THREE.SphereGeometry(0.11, 24, 24), new THREE.MeshBasicMaterial({ color: C.sos, transparent: true, opacity: 0, toneMapped: false }));
    const pinHalo = new THREE.Mesh(new THREE.RingGeometry(0.18, 0.2, 48), new THREE.MeshBasicMaterial({ color: C.sos, transparent: true, opacity: 0, side: THREE.DoubleSide, depthWrite: false }));
    pinHalo.rotation.x = -Math.PI / 2;
    map.add(pin, pinHalo);

    // ---------- Dust: depth without decoration ----------
    const dustPts: number[] = [];
    for (let i = 0; i < 420; i++) dustPts.push((Math.random() - 0.5) * 22, (Math.random() - 0.5) * 12, -2 - Math.random() * 10);
    const dustGeo = new THREE.BufferGeometry();
    dustGeo.setAttribute('position', new THREE.Float32BufferAttribute(dustPts, 3));
    const dust = new THREE.Points(dustGeo, new THREE.PointsMaterial({ color: C.lilac, size: 0.025, transparent: true, opacity: 0.45, depthWrite: false }));
    scene.add(dust);

    // ---------- Loop ----------
    let mobile = window.innerWidth < 860;
    let ks = keys(mobile);
    const resize = () => {
      const w = el.clientWidth;
      const h = el.clientHeight;
      renderer.setSize(w, h, false);
      camera.aspect = w / Math.max(1, h);
      camera.updateProjectionMatrix();
      mobile = w < 860;
      ks = keys(mobile);
      map.position.set(mobile ? 0.2 : 3.3, -1.55, mobile ? -2.8 : -0.9);
      map.scale.setScalar(mobile ? 0.55 : 1);
    };
    resize();
    window.addEventListener('resize', resize);

    let current = readProgress().t;
    let raf = 0;
    let running = true;
    let mx = 0;
    let my = 0;
    const onPointer = (e: PointerEvent) => {
      mx = (e.clientX / window.innerWidth) * 2 - 1;
      my = (e.clientY / window.innerHeight) * 2 - 1;
    };
    window.addEventListener('pointermove', onPointer, { passive: true });
    const clock = new THREE.Clock();
    const look = new THREE.Vector3();
    const tmp = new THREE.Vector3();
    const top = new THREE.Vector3();
    let lastStep = -2;

    const frame = () => {
      if (!running) return;
      raf = requestAnimationFrame(frame);
      const time = clock.getElapsedTime();
      const { t: target, step, tail } = readProgress();
      current += (target - current) * 0.085;
      const t = current;
      if (step !== lastStep) {
        lastStep = step;
        if (step >= 0) root.dataset.step = String(step);
        else delete root.dataset.step;
      }
      el.style.opacity = String(1 - tail * 0.9);

      const k = sample(ks, clamp(t, 0, 4));
      camera.position.set(k.cam[0] + mx * 0.18, k.cam[1] - my * 0.12, k.cam[2]);
      look.set(...k.look);
      camera.lookAt(look);

      const idle = t < 0.6 ? 1 : 0;
      phone.position.set(k.phone[0], k.phone[1] + Math.sin(time * 1.1) * 0.05 * idle, k.phone[2]);
      phone.rotation.set(k.rx + Math.sin(time * 0.7) * 0.03, k.ry + Math.sin(time * 0.5) * 0.06 * idle, 0);
      phone.scale.setScalar(k.s);

      // Screens: home, countdown, SOS active, guardian map.
      // Stacked front to back, so each later screen fades in over the one before.
      screens[1].opacity = smooth(1.4, 1.9, t);
      screens[2].opacity = smooth(2.45, 2.85, t);
      screens[3].opacity = smooth(3.45, 3.85, t);

      // Power key: three presses around the trigger step.
      const press = smooth(0.55, 0.8, t) * (1 - smooth(1.5, 1.8, t));
      const beat = Math.max(0, Math.sin(time * 9)) * press;
      (keyBtn.material as THREE.MeshStandardMaterial).emissiveIntensity = beat * 3;
      keyBtn.position.x = W / 2 + 0.012 - beat * 0.018;

      // SOS pulse: strongest through the countdown, gone once it is texted.
      const pulseAmt = smooth(0.7, 1.3, t) * (1 - smooth(2.6, 3.1, t));
      pulses.forEach((ring, i) => {
        const ph = (time * 0.55 + i / 3) % 1;
        const s = 1.1 + ph * 1.9;
        ring.scale.setScalar(s);
        (ring.material as THREE.MeshBasicMaterial).opacity = pulseAmt * (1 - ph) * 0.9;
      });

      // Contacts fan out, then each arc draws in, one after another.
      const fan = smooth(2.3, 2.9, t) * (1 - smooth(3.5, 3.9, t));
      phone.updateMatrixWorld();
      top.set(0, H / 2 - 0.25, 0.1);
      phone.localToWorld(top);
      nodes.forEach((n, i) => {
        const a = (-0.62 + (i / 4) * 1.24) + Math.PI / 2;
        const r = mobile ? 2.1 : 2.6;
        const base = mobile ? new THREE.Vector3(0, 0.55, -0.6) : new THREE.Vector3(1.9, -0.1, -0.8);
        tmp.set(base.x + Math.cos(a) * r * (mobile ? 0.9 : 1.15), base.y + Math.sin(a) * r * 0.72 - 0.4, base.z - Math.abs(i - 2) * 0.25);
        n.mesh.position.lerpVectors(top, tmp, fan);
        n.mesh.rotation.y = time * 0.6 + i;
        n.mat.opacity = fan;
        (n.halo.material as THREE.MeshBasicMaterial).opacity = fan * 0.5;
        n.halo.lookAt(camera.position);
        const p = smooth(2.75 + i * 0.07, 3.15 + i * 0.07, t);
        if (fan > 0.01) {
          const mid = top.clone().lerp(n.mesh.position, 0.5);
          mid.z += 0.9;
          mid.y += 0.5;
          n.curve.v0.copy(top);
          n.curve.v1.copy(mid);
          n.curve.v2.copy(n.mesh.position);
          n.arc.geometry.dispose();
          n.arc.geometry = new THREE.TubeGeometry(n.curve, 48, 0.012, 6, false);
          const total = n.arc.geometry.index ? n.arc.geometry.index.count : 0;
          n.arc.geometry.setDrawRange(0, Math.floor(total * p / 3) * 3);
          n.arcMat.opacity = 0.8 * fan;
          const run = p > 0 && p < 1 ? 1 : 0;
          n.dot.position.copy(n.curve.getPoint(p));
          (n.dot.material as THREE.MeshBasicMaterial).opacity = run * fan;
        } else {
          n.arc.geometry.setDrawRange(0, 0);
          (n.dot.material as THREE.MeshBasicMaterial).opacity = 0;
        }
      });

      // Guardian map.
      const mapIn = smooth(3.3, 3.85, t);
      gridMat.opacity = mapIn;
      streetMat.opacity = mapIn * 0.4;
      trailMat.opacity = mapIn;
      const tp = smooth(3.55, 4.0, t) * 0.92 + 0.08 * mapIn;
      trailGeo.setDrawRange(0, Math.floor((trailCount * tp) / 3) * 3);
      const pp = trailCurve.getPoint(clamp(tp, 0.001, 1));
      pin.position.set(pp.x, 0.12, pp.z);
      pinHalo.position.set(pp.x, 0.02, pp.z);
      const hp = (time * 0.8) % 1;
      pinHalo.scale.setScalar(1 + hp * 2.2);
      (pin.material as THREE.MeshBasicMaterial).opacity = mapIn;
      (pinHalo.material as THREE.MeshBasicMaterial).opacity = mapIn * (1 - hp);

      dust.rotation.y = time * 0.01;
      rim.intensity = 14 + pulseAmt * 26;
      rim.color.setHex(pulseAmt > 0.4 ? C.sos : C.plum);

      renderer.render(scene, camera);
    };
    frame();

    const onVisibility = () => {
      if (document.hidden) {
        running = false;
        cancelAnimationFrame(raf);
      } else if (!running) {
        running = true;
        clock.getDelta();
        frame();
      }
    };
    document.addEventListener('visibilitychange', onVisibility);

    return () => {
      running = false;
      cancelAnimationFrame(raf);
      window.removeEventListener('resize', resize);
      window.removeEventListener('pointermove', onPointer);
      document.removeEventListener('visibilitychange', onVisibility);
      root.classList.remove('has-scene');
      delete root.dataset.step;
      scene.traverse((o) => {
        const mesh = o as THREE.Mesh;
        mesh.geometry?.dispose?.();
        const m = mesh.material as THREE.Material | THREE.Material[] | undefined;
        if (Array.isArray(m)) m.forEach((x) => x.dispose());
        else m?.dispose?.();
      });
      envTex.dispose();
      pmrem.dispose();
      renderer.dispose();
      renderer.domElement.remove();
    };
  }, []);

  return <div ref={host} className="scene" aria-hidden="true" />;
}
