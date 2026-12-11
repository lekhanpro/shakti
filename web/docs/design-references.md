# Shakti landing-page direction

Reviewed 9 December 2026. These are design references. Shakti uses its own implementation, copy and self-hosted fonts.

| Reference | Pattern applied to Shakti |
| --- | --- |
| Apple Liquid Glass (iOS 26, visionOS) | Translucent surfaces with a specular rim, inner highlight and backdrop blur over soft ambient light. Content stays high-contrast on top. |
| Linear | A dark ground with slow light behind it, tight display type, and quiet hairline structure. |
| Stripe | A bento feature grid where each tile has a small illustration that explains the feature. |
| Raycast / Arc | Floating pill navigation, a pearl primary button, and a pointer-following spotlight on cards. |
| Vercel | Short, plain section copy, an honest final call to action, and a fast, static first paint. |

## The resulting experience

- The hero pairs the headline with an interactive glass handset that runs a scripted SOS (countdown, channels, "I'm safe"). It sends nothing and says so.
- A bento grid introduces the release (Ride Safe, one-tap "I'm safe", Medical ID, offline Safety Guides, the redesign) beside the existing toolkit.
- "How an SOS works" is an ordinary ordered list; scrolling only draws the rail beside it.
- The response lab, trigger demo, signal globe, safety radar and scripted AI demo stay, restyled in glass.
- Privacy is stated plainly, with a table of what works without mobile data.
- Reduced motion turns off Lenis, animation and transforms. A floating control pauses continuous motion. Three.js still loads only after WebGL is probed, beside the globe.

## Landing 3 (11 December 2026)

The page was rebuilt around the v3 "Sakhi S" identity. The rules behind it are in [`DESIGN.md`](../DESIGN.md), and the licences in [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md).

| Reference | Pattern applied to Shakti |
| --- | --- |
| ThreeUI (threeui.com, MIT Community components) | Shader hero. ThreeUI's Liquid Form raymarch is adapted into Shakti's own domain-warped field, using plain three.js. |
| VoltAgent awesome-design-md (Linear, Apple, Vercel, Raycast, Stripe) | Type scale, surface steps, hairlines, rhythm and restrained glass. |
| motionsites.ai | A motion-first hero, staggered headline reveals and scroll-linked depth. These are patterns only. |
| Forge UI, Magic UI, React Bits | Blur-in text, marquee and sheen as patterns. No code was copied; Forge UI's licence forbids redistribution in public repositories. |
| Apple Liquid Glass | SVG displacement refraction on the navigation (Chromium), with blur and a specular rim elsewhere. |
