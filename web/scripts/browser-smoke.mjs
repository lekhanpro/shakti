import { spawn } from 'node:child_process';
import { mkdir } from 'node:fs/promises';
const { chromium, expect } = await import(process.env.PLAYWRIGHT_MODULE || '@playwright/test');

const origin = 'http://127.0.0.1:3100';
const server = spawn(process.execPath, ['node_modules/next/dist/bin/next', 'start', '--hostname', '127.0.0.1', '--port', '3100'], {
  stdio: 'inherit',
});
let browser;
let activePage;
try {
  let started = false;
  for (let attempt = 0; attempt < 60; attempt++) {
    if (server.exitCode !== null) throw new Error('Next.js exited before readiness');
    try {
      const response = await fetch(origin);
      if (response.ok) { started = true; break; }
    } catch {}
    await new Promise((resolve) => setTimeout(resolve, 500));
  }
  if (!started) throw new Error('Next.js did not become ready');
  await mkdir('test-results', { recursive: true });
  browser = await chromium.launch();
  for (const [name, viewport, reducedMotion] of [
    ['desktop', { width: 1440, height: 1000 }, 'no-preference'],
    ['desktop-reduced-motion', { width: 1440, height: 1000 }, 'reduce'],
    ['mobile-reduced-motion', { width: 390, height: 844 }, 'reduce'],
  ]) {
    const context = await browser.newContext({ viewport, reducedMotion });
    const page = await context.newPage();
    activePage = page;
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.goto(origin, { waitUntil: 'domcontentloaded' });
    await expect(page.getByRole('heading', { level: 1 })).toContainText('Your strength.');
    // Original product chapters remain reachable after the redesign.
    for (const id of ['features', 'trigger', 'story', 'response', 'ride', 'network', 'map', 'listener', 'ai', 'safe-home', 'privacy', 'helplines', 'opensource', 'faq', 'download']) {
      await expect(page.locator('#' + id)).toHaveCount(1);
    }
    if (reducedMotion === 'reduce') {
      const scenes = page.locator('#story .sos-step');
      await expect(scenes).toHaveCount(5);
      const bounds = await scenes.evaluateAll((cards) => cards.map((card) => {
        const rect = card.getBoundingClientRect();
        return { top: rect.top, bottom: rect.bottom, height: rect.height, opacity: getComputedStyle(card).opacity };
      }));
      for (let i = 0; i < bounds.length; i++) {
        expect(bounds[i].height, 'every SOS step must occupy space').toBeGreaterThan(0);
        expect(Number(bounds[i].opacity), 'every SOS step must be visible').toBe(1);
        if (i > 0) expect(bounds[i].top, 'SOS steps must not overlap').toBeGreaterThanOrEqual(bounds[i - 1].bottom);
      }
      await page.locator('#story').screenshot({ path: 'test-results/' + name + '-story.png' });
    }
    // The hero handset: start the scripted SOS, then cancel it.
    await page.getByRole('button', { name: 'SOS, tap to try the demo' }).click();
    await page.getByRole('button', { name: 'Cancel', exact: true }).click();
    await expect(page.getByRole('button', { name: 'SOS, tap to try the demo' })).toBeVisible();
    await page.getByRole('button', { name: /Alert/ }).click();
    await page.getByRole('button', { name: 'Internet connected', exact: true }).click();
    await expect(page.getByText('Queued', { exact: true })).toBeVisible();
    await expect(page.getByText('Android handoff · simulated, delivery unconfirmed')).toBeVisible();
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1);
    expect(overflow, name + ' must fit its viewport').toBe(false);
    await page.screenshot({ path: 'test-results/' + name + '.png', fullPage: true });
    await page.goto(origin + '/track/demo', { waitUntil: 'domcontentloaded' });
    await expect(page.locator('body')).toContainText(/demo|simulat/i);
    expect(errors, name + ' must not throw browser errors').toEqual([]);
    await context.close();
  }
  const fallback = await browser.newContext({ reducedMotion: 'reduce' });
  await fallback.addInitScript(() => {
    const original = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (type, ...args) {
      if (String(type).includes('webgl')) return null;
      return original.call(this, type, ...args);
    };
  });
  const page = await fallback.newPage();
  activePage = page;
  await page.goto(origin, { waitUntil: 'domcontentloaded' });
  await expect(page.getByRole('heading', { level: 1 })).toContainText('Your strength.');
  await expect(page.getByRole('link', { name: /Try the guardian demo/ }).first()).toBeVisible();
  await page.screenshot({ path: 'test-results/no-webgl.png', fullPage: true });
  await fallback.close();
} catch (error) {
  await activePage?.screenshot({ path: 'test-results/failure.png', fullPage: true }).catch(() => {});
  throw error;
} finally {
  await browser?.close();
  server.kill('SIGTERM');
}
