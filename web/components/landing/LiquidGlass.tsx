'use client';

import { useEffect } from 'react';

/*
 * Liquid-glass refraction. A displacement map bends the backdrop near a
 * surface's edges, the way a thick glass lens does, while the centre stays
 * flat and readable. The map is a tiny inline SVG: red encodes the horizontal
 * offset, green the vertical, and a blurred neutral (#808000) panel keeps the
 * middle undistorted.
 *
 * Only Chromium renders `backdrop-filter: url(#…)`, so the refraction is armed
 * by a `data-refract` attribute on <html> there; every other browser keeps the
 * blur-and-rim glass from landing.css, which already reads as glass.
 */
const MAP =
  "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' preserveAspectRatio='none'%3E%3Cdefs%3E%3ClinearGradient id='r' x1='0' x2='1' y1='0' y2='0'%3E%3Cstop offset='0' stop-color='%23f00'/%3E%3Cstop offset='1' stop-color='%23000'/%3E%3C/linearGradient%3E%3ClinearGradient id='g' x1='0' x2='0' y1='0' y2='1'%3E%3Cstop offset='0' stop-color='%230f0'/%3E%3Cstop offset='1' stop-color='%23000'/%3E%3C/linearGradient%3E%3Cfilter id='b'%3E%3CfeGaussianBlur stdDeviation='5'/%3E%3C/filter%3E%3C/defs%3E%3Crect width='100' height='100' fill='%23000'/%3E%3Crect width='100' height='100' fill='url(%23r)'/%3E%3Crect width='100' height='100' fill='url(%23g)' style='mix-blend-mode:screen'/%3E%3Crect x='10' y='16' width='80' height='68' rx='22' fill='%23808000' filter='url(%23b)'/%3E%3C/svg%3E";

export function LiquidGlassFilter() {
  useEffect(() => {
    const brands = (navigator as Navigator & { userAgentData?: { brands?: { brand: string }[] } }).userAgentData?.brands ?? [];
    const chromium = brands.some((entry) => /Chromium|Google Chrome|Microsoft Edge/.test(entry.brand));
    if (chromium) document.documentElement.dataset.refract = 'true';
    return () => { delete document.documentElement.dataset.refract; };
  }, []);

  return (
    <svg className="sr-only" width="0" height="0" aria-hidden="true" focusable="false">
      <filter id="liquid-glass" x="0" y="0" width="100%" height="100%" colorInterpolationFilters="sRGB">
        <feImage href={MAP} x="0" y="0" width="100%" height="100%" preserveAspectRatio="none" result="map" />
        <feGaussianBlur in="SourceGraphic" stdDeviation="2" result="soft" />
        <feDisplacementMap in="soft" in2="map" scale="38" xChannelSelector="R" yChannelSelector="G" result="bent" />
        <feColorMatrix in="bent" type="saturate" values="1.6" />
      </filter>
    </svg>
  );
}
