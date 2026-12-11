/*
 * GLSL adapted from ThreeUI's "Liquid Form" Community component
 * (@designcodeio/threeui 1.2.0, liquidFormShaders.js, https://threeui.com).
 *
 * MIT License. Copyright (c) 2026 Meng To. The full licence text is in
 * web/THIRD_PARTY_NOTICES.md.
 *
 * Changes for Shakti: the raymarched liquid form is a function that returns
 * colour and coverage instead of a full-screen pass, so it composites over the
 * hero field; a ray/sphere bound skips pixels that cannot hit it; the
 * environment light is tinted jamun and lilac; fewer steps. The simplex noise
 * (snoise) is Ashima Arts' MIT-licensed webgl-noise, as in the original.
 */
export const LIQUID_FORM_GLSL = /* glsl */ `
vec3 mod289(vec3 x){return x-floor(x*(1.0/289.0))*289.0;}
vec4 mod289(vec4 x){return x-floor(x*(1.0/289.0))*289.0;}
vec4 permute(vec4 x){return mod289(((x*34.0)+1.0)*x);}
vec4 taylorInvSqrt(vec4 r){return 1.79284291400159-0.85373472095314*r;}
float snoise(vec3 v){
  const vec2 C=vec2(1.0/6.0,1.0/3.0);
  const vec4 D=vec4(0.0,0.5,1.0,2.0);
  vec3 i=floor(v+dot(v,C.yyy));
  vec3 x0=v-i+dot(i,C.xxx);
  vec3 g=step(x0.yzx,x0.xyz);
  vec3 l=1.0-g;
  vec3 i1=min(g.xyz,l.zxy);
  vec3 i2=max(g.xyz,l.zxy);
  vec3 x1=x0-i1+C.xxx;
  vec3 x2=x0-i2+C.yyy;
  vec3 x3=x0-D.yyy;
  i=mod289(i);
  vec4 p=permute(permute(permute(i.z+vec4(0.0,i1.z,i2.z,1.0))+i.y+vec4(0.0,i1.y,i2.y,1.0))+i.x+vec4(0.0,i1.x,i2.x,1.0));
  float n_=0.142857142857;
  vec3 ns=n_*D.wyz-D.xzx;
  vec4 j=p-49.0*floor(p*ns.z*ns.z);
  vec4 x_=floor(j*ns.z);
  vec4 y_=floor(j-7.0*x_);
  vec4 x=x_*ns.x+ns.yyyy;
  vec4 y=y_*ns.x+ns.yyyy;
  vec4 h=1.0-abs(x)-abs(y);
  vec4 b0=vec4(x.xy,y.xy);
  vec4 b1=vec4(x.zw,y.zw);
  vec4 s0=floor(b0)*2.0+1.0;
  vec4 s1=floor(b1)*2.0+1.0;
  vec4 sh=-step(h,vec4(0.0));
  vec4 a0=b0.xzyw+s0.xzyw*sh.xxyy;
  vec4 a1=b1.xzyw+s1.xzyw*sh.zzww;
  vec3 p0=vec3(a0.xy,h.x);
  vec3 p1=vec3(a0.zw,h.y);
  vec3 p2=vec3(a1.xy,h.z);
  vec3 p3=vec3(a1.zw,h.w);
  vec4 norm=taylorInvSqrt(vec4(dot(p0,p0),dot(p1,p1),dot(p2,p2),dot(p3,p3)));
  p0*=norm.x;p1*=norm.y;p2*=norm.z;p3*=norm.w;
  vec4 m=max(0.6-vec4(dot(x0,x0),dot(x1,x1),dot(x2,x2),dot(x3,x3)),0.0);
  m=m*m;
  return 42.0*dot(m*m,vec4(dot(p0,x0),dot(p1,x1),dot(p2,x2),dot(p3,x3)));
}

float lfMap(vec3 p, float t) {
  float radius = 1.8;
  float morph = snoise(p * 0.8 + t * 0.1) * 0.2;
  morph += snoise(p * 1.5 - t * 0.05 + 10.0) * 0.08;
  morph += snoise(p * 3.0 + t * 0.02) * 0.02;
  return length(p) - radius + morph;
}

vec3 lfNormal(vec3 p, float t) {
  vec2 e = vec2(0.002, 0.0);
  return normalize(vec3(
    lfMap(p+e.xyy, t) - lfMap(p-e.xyy, t),
    lfMap(p+e.yxy, t) - lfMap(p-e.yxy, t),
    lfMap(p+e.yyx, t) - lfMap(p-e.yyx, t)
  ));
}

vec3 lfEnv(vec3 rd, vec2 mouse) {
  vec3 col = vec3(0.05, 0.035, 0.10);
  vec3 keyDir = normalize(vec3(0.5 + mouse.x, 1.0 + mouse.y * 0.5, 1.2));
  float key = pow(max(dot(rd, keyDir), 0.0), 12.0);
  col += vec3(0.93, 0.89, 1.0) * key * 1.5;
  vec3 rimDir = normalize(vec3(-0.8, -0.2, -1.0));
  float rim = pow(max(dot(rd, rimDir), 0.0), 6.0);
  col += vec3(0.37, 0.13, 0.78) * rim * 1.4;
  vec3 fillDir = normalize(vec3(-1.0, 0.5, 0.5));
  float fill = pow(max(dot(rd, fillDir), 0.0), 3.0);
  col += vec3(0.06, 0.45, 0.52) * fill * 0.5;
  float panel = exp(-pow((rd.y - 0.2) * 4.0, 2.0)) * smoothstep(-0.5, 0.5, rd.z);
  col += vec3(0.5, 0.42, 0.7) * panel * 0.3;
  return col;
}

// uv: centred, unit = the shorter side. Returns rgb and coverage in a.
vec4 liquidForm(vec2 uv, float t, vec2 mouse, float camera) {
  vec3 ro = vec3(0.0, 0.0, camera);
  vec3 lookAt = vec3(mouse * 0.15, 0.0);
  vec3 fwd = normalize(lookAt - ro);
  vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd));
  vec3 up = cross(fwd, right);
  vec3 rd = normalize(fwd + uv.x * right + uv.y * up);
  // Bound: skip rays that cannot reach the form (radius 1.8 plus morph).
  float b = dot(ro, rd);
  float c = dot(ro, ro) - 2.2 * 2.2;
  if (b * b - c < 0.0) return vec4(0.0);
  float d = max(0.0, -b - sqrt(max(b * b - c, 0.0)));
  for (int i = 0; i < 48; i++) {
    float ds = lfMap(ro + rd * d, t);
    d += ds;
    if (d > 20.0 || abs(ds) < 0.003) break;
  }
  if (d >= 20.0) return vec4(0.0);
  vec3 p = ro + rd * d;
  vec3 n = lfNormal(p, t);
  vec3 r = reflect(rd, n);
  float fresnel = mix(0.4, 1.0, pow(1.0 - max(dot(n, -rd), 0.0), 4.0));
  vec3 col = lfEnv(r, mouse) * fresnel * 1.8;
  vec3 lightPos = normalize(vec3(0.5 + mouse.x, 1.0, 1.0));
  col += vec3(1.0) * pow(max(dot(r, lightPos), 0.0), 60.0) * 2.0;
  float disp = lfMap(p, t) - (length(p) - 1.8);
  col *= mix(0.7, 1.0, smoothstep(-0.1, 0.1, disp));
  col = col / (col + 0.5);
  // Soft edge: coverage falls off at grazing angles, so the form melts into the field.
  float edge = smoothstep(0.0, 0.35, max(dot(n, -rd), 0.0));
  return vec4(col, edge);
}
`;
