import Link from 'next/link';
import {
  ArrowDownToLine,
  ArrowRight,
  ArrowUpRight,
  BatteryMedium,
  Bookmark,
  Check,
  CircleCheckBig,
  CircleDot,
  Clock3,
  CloudOff,
  Code2,
  Diamond,
  DoorOpen,
  GitPullRequest,
  LockKeyhole,
  Mic,
  Phone,
  Plus,
  Power,
  Route,
  Scale,
  Square,
  Triangle,
  Vibrate,
  Wifi,
} from 'lucide-react';
import { GitHubMark, Header, LogoMark } from '@/components/landing/Header';
import { HeroBackdrop } from '@/components/landing/hero/HeroBackdrop';
import { HeroStage } from '@/components/landing/hero/HeroStage';
import { LiquidGlassFilter } from '@/components/landing/LiquidGlass';
import { SignalGlobe } from '@/components/landing/SignalGlobe';
import { ResponseLab } from '@/components/landing/ResponseLab';
import { TriggerDemoStage } from '@/components/landing/TriggerDemoStage';
import { SafetyRadar } from '@/components/landing/SafetyRadar';
import { AiDemo } from '@/components/landing/AiDemo';
import { ListenerDemo } from '@/components/landing/ListenerDemo';
import { SosTimeline } from '@/components/landing/SosTimeline';
import { Spotlight } from '@/components/landing/Spotlight';
import { MotionToggle } from '@/components/landing/MotionToggle';
import { BlurText } from '@/components/motion/BlurText';
import { Magnet } from '@/components/motion/Magnet';
import { Parallax } from '@/components/motion/Parallax';
import { Reveal } from '@/components/motion/Reveal';
import { SmoothScroll } from '@/components/motion/SmoothScroll';
import {
  BRAND,
  DOWNLOAD_URL,
  FAQS,
  GITHUB_URL,
  GUIDES,
  IM_SAFE,
  IN_DEVELOPMENT,
  LISTENER_POINTS,
  MEDICAL_ID,
  NEW_IN_RELEASE,
  OFFLINE_ROWS,
  PRIVACY,
  RIDE_SAFE,
  SAFE_HOME_POINTS,
  TOOLKIT,
  type Feature,
} from '@/components/landing/content';
import { HELPLINES } from '@/lib/helplines';
import './demos.css';
import './landing.css';

const MARQUEE = [
  { icon: Power, label: 'Power key ×3' },
  { icon: Vibrate, label: 'Hard shake' },
  { icon: Mic, label: 'Your spoken phrase' },
  { icon: Clock3, label: 'Missed Walk With Me check-in' },
  { icon: LockKeyhole, label: 'Silent duress PIN' },
  { icon: CircleDot, label: 'The SOS button' },
] as const;

const RADAR_LEGEND = [
  { icon: CircleDot, label: 'Police stations' },
  { icon: Square, label: 'Hospitals' },
  { icon: Triangle, label: 'Pharmacies' },
  { icon: Diamond, label: 'Shelters' },
] as const;

const OPEN_SOURCE = [
  { icon: Scale, title: 'Apache-2.0', body: 'Use it, study it, adapt it. The licence is in the repository.' },
  { icon: Code2, title: 'Every line is public', body: 'The Flutter app, the Supabase backend and this website, in one repository.' },
  { icon: GitPullRequest, title: 'Checked in the open', body: 'CI runs analysis, tests, the Android build, functions, migrations and row-level security checks.' },
] as const;

function Tag({ status }: { status?: Feature['status'] | 'new' }) {
  if (status === 'in-development') return <span className="s-tag s-tag-dev">In development</span>;
  if (status === 'new') return <span className="s-tag">New</span>;
  return null;
}

function TileHead({ feature }: { feature: Feature }) {
  const Icon = feature.icon;
  return (
    <>
      <span className="bento-icon" aria-hidden="true"><Icon size={20} /></span>
      <h3>
        {feature.title}
        <Tag status={feature.status ?? (feature.isNew ? 'new' : undefined)} />
      </h3>
      <p>{feature.body}</p>
    </>
  );
}

function SectionHead({
  id,
  eyebrow,
  lines,
  lede,
  align = 'start',
}: {
  id: string;
  eyebrow?: string;
  lines: readonly (string | { text: string; soft?: boolean })[];
  lede?: React.ReactNode;
  align?: 'start' | 'center';
}) {
  return (
    <div className={`s-head${align === 'center' ? ' s-head-center' : ''}`}>
      {eyebrow ? <p className="s-eyebrow">{eyebrow}</p> : null}
      <BlurText id={id} lines={lines} />
      {lede ? <Reveal><p className="s-lede">{lede}</p></Reveal> : null}
    </div>
  );
}

export default function Home() {
  return (
    <div className="shakti-site">
      <SmoothScroll />
      <LiquidGlassFilter />
      <div className="s-ground" aria-hidden="true" />
      <div className="s-grain" aria-hidden="true" />

      <Header downloadHref={DOWNLOAD_URL} githubHref={GITHUB_URL} />

      <main id="main" tabIndex={-1}>
        {/* ---------- Hero ---------- */}
        <section className="hx" aria-labelledby="hero-title">
          <HeroBackdrop />
          <div className="s-wrap hx-grid">
            <div className="hx-copy">
              <p className="hx-pill glass">
                <span className="hx-pill-dot" aria-hidden="true" />
                <span><b>2.1</b> Safe Home, a new map and place search</span>
              </p>
              <h1 id="hero-title" className="hx-title">
                <span className="hx-line">Your strength.</span>
                <span className="hx-line hx-accent">Your circle.</span>
              </h1>
              <p className="hx-lede">
                {BRAND.name} is a free, open-source safety app for Android. One trigger starts a short
                countdown, hands an SMS with your location to your carrier without waiting on mobile data,
                and gives your circle a tracker link they open in any browser.
              </p>
              <div className="s-actions">
                <Magnet>
                  <a className="s-button s-button-primary" href={DOWNLOAD_URL}>
                    <ArrowDownToLine size={18} aria-hidden="true" />
                    Download for Android
                  </a>
                </Magnet>
                <Link className="s-button s-button-glass" href="/track/demo">
                  Try the guardian demo <ArrowUpRight size={17} aria-hidden="true" />
                </Link>
              </div>
              <ul className="hx-facts" aria-label="At a glance">
                <li><Check size={15} aria-hidden="true" /> Android 7.0 and later</li>
                <li><Check size={15} aria-hidden="true" /> SMS without mobile data</li>
                <li><Check size={15} aria-hidden="true" /> No ads · Apache-2.0</li>
              </ul>
            </div>
            <HeroStage />
          </div>
          <a className="hx-scroll" href="#features" aria-label="Scroll to features">
            <span aria-hidden="true" />
          </a>
        </section>

        {/* ---------- Trigger marquee ---------- */}
        <section className="mq" aria-label="Ways to start an SOS">
          <ul className="mq-list">
            {MARQUEE.map((item) => {
              const Icon = item.icon;
              return <li key={item.label}><Icon size={18} aria-hidden="true" />{item.label}</li>;
            })}
          </ul>
          <ul className="mq-list mq-copy" aria-hidden="true">
            {MARQUEE.map((item) => {
              const Icon = item.icon;
              return <li key={item.label}><Icon size={18} />{item.label}</li>;
            })}
          </ul>
        </section>

        {/* ---------- Features bento ---------- */}
        <section className="s-section" id="features" aria-labelledby="features-title">
          <div className="s-wrap">
            <SectionHead
              id="features-title"
              eyebrow="The toolkit"
              lines={['Everything you reach for,', { text: 'in one calm app.', soft: true }]}
              lede="Built for the walk home, the late cab and the moment something feels off. Large targets, plain words, and nothing that needs a second try."
            />
            <ul className="s-ribbon" aria-label="New in 2.0 and 2.1">
              {NEW_IN_RELEASE.map((item) => <li key={item}><Tag status="new" />{item}</li>)}
            </ul>

            <Spotlight className="bento">
              <article className="bento-tile spot glass bento-sos">
                <span className="bento-icon bento-icon-sos" aria-hidden="true"><Power size={20} /></span>
                <h3>SOS, however you can reach it.</h3>
                <p>
                  Tap the button, press the power key three times, shake hard, or say your phrase.
                  A five-second countdown lets you cancel; the silent duress PIN skips it.
                </p>
                <div className="bento-sos-visual" aria-hidden="true">
                  <span /><span /><span />
                  <b>SOS</b>
                </div>
              </article>

              <article className="bento-tile spot glass bento-safe">
                <TileHead feature={IM_SAFE} />
                <div className="bento-safe-visual" aria-hidden="true">
                  <span><CircleCheckBig size={18} /> I&rsquo;m safe</span>
                </div>
              </article>

              <article className="bento-tile spot glass bento-medical">
                <TileHead feature={MEDICAL_ID} />
                <div className="med-card" aria-hidden="true">
                  <div><small>Blood</small><b>B+</b></div>
                  <div><small>Allergies</small><b>Dust</b></div>
                  <div><small>Contact</small><b>Amma</b></div>
                </div>
              </article>

              <article className="bento-tile spot glass bento-guides">
                <TileHead feature={GUIDES} />
                <div className="bento-guides-visual" aria-hidden="true">
                  <CloudOff size={16} /> Works with no signal
                </div>
              </article>

              {TOOLKIT.map((feature) => (
                <article key={feature.title} className="bento-tile spot glass bento-small">
                  <TileHead feature={feature} />
                </article>
              ))}
            </Spotlight>

            <div className="s-next">
              <div className="s-next-head">
                <h3>Being built for 3.0</h3>
                <p>Not in a release yet. They will be labelled here until they ship.</p>
              </div>
              <ul className="s-next-grid">
                {IN_DEVELOPMENT.map((feature) => (
                  <li key={feature.title} className="bento-tile glass bento-next">
                    <TileHead feature={feature} />
                  </li>
                ))}
              </ul>
            </div>
            <p className="s-note">
              Illustrations use made-up details. Power-key, shake and voice triggers depend on the phone and the permissions you grant.
            </p>
          </div>
        </section>

        {/* ---------- How an SOS works (scroll story) ---------- */}
        <section className="s-section" id="story" aria-labelledby="story-title">
          <div className="s-wrap">
            <SectionHead
              id="story-title"
              eyebrow="How an SOS works"
              lines={['Five steps,', { text: 'each one on its own.', soft: true }]}
              lede="The order matters: save first, then reach out on every channel separately, so one failure cannot stall the rest."
            />
            <SosTimeline />
          </div>
        </section>

        {/* ---------- Trigger demo ---------- */}
        <section className="s-section" id="trigger" aria-labelledby="trigger-title">
          <div className="s-wrap s-split">
            <div className="s-split-copy">
              <SectionHead
                id="trigger-title"
                eyebrow="Try it"
                lines={['A pattern your hand', { text: 'remembers in the dark.', soft: true }]}
                lede="Three quick presses of the side key inside 1.2 seconds start the countdown, even with the screen off on supported phones. Try the rule on the phone here."
              />
              <ol className="s-mini-steps">
                <li><b>Press three times.</b> A slower rhythm resets, so a pocket bump does not count.</li>
                <li><b>Feel the countdown.</b> Five seconds by default, with a large Cancel.</li>
                <li><b>Let it go.</b> Shakti saves the incident and starts each channel.</li>
              </ol>
            </div>
            <Reveal className="s-trigger-stage glass">
              <TriggerDemoStage />
            </Reveal>
          </div>
        </section>

        {/* ---------- Response lab ---------- */}
        <section className="s-section" id="response" aria-labelledby="response-title">
          <div className="s-wrap">
            <SectionHead
              id="response-title"
              eyebrow="See it respond"
              lines={['Switch the internet off.', { text: 'The SMS handoff still happens.', soft: true }]}
              lede="Step through an SOS, then turn off the simulated connection. Cloud updates queue for later; the local save and the carrier SMS do not wait for them."
            />
            <Reveal>
              <ResponseLab />
            </Reveal>
          </div>
        </section>

        {/* ---------- Ride Safe ---------- */}
        <section className="s-section" id="ride" aria-labelledby="ride-title">
          <div className="s-wrap s-split">
            <div className="s-split-copy">
              <SectionHead
                id="ride-title"
                eyebrow="Ride Safe"
                lines={['Before the cab pulls away,', { text: 'your circle has the plate.', soft: true }]}
                lede={RIDE_SAFE.body}
              />
              <ul className="s-checks">
                <li><Check size={17} aria-hidden="true" /> Cab, auto, bike taxi or bus</li>
                <li><Check size={17} aria-hidden="true" /> State (KA 01 AB 1234) and Bharat (22 BH 1234 AA) plates formatted for you</li>
                <li><Check size={17} aria-hidden="true" /> If the SMS runs long, the plate and location link always fit</li>
              </ul>
              <p className="s-note">Sent by SMS; an SMS handoff is not confirmation of delivery.</p>
            </div>
            <div className="ride-stage" aria-hidden="true">
              <Parallax speed={40} className="ride-layer ride-layer-back">
                <div className="ride-route glass"><Route size={16} /> Walk With Me · 32 min</div>
              </Parallax>
              <Parallax speed={-24} className="ride-layer ride-layer-front">
                <div className="ride-ticket glass">
                  <small>Cab shared with your circle</small>
                  <strong className="ride-plate">KA 05 MX 4821</strong>
                  <span>Driver: R. Kumar · White hatchback</span>
                  <span className="ride-sent"><Check size={14} /> Handed to your carrier</span>
                </div>
              </Parallax>
              <Parallax speed={70} className="ride-layer ride-layer-top">
                <div className="ride-pin glass"><Bookmark size={15} /> Hostel, 4.2 km</div>
              </Parallax>
            </div>
          </div>
        </section>

        {/* ---------- Guardians ---------- */}
        <section className="s-section" id="network" aria-labelledby="network-title">
          <div className="s-wrap s-split s-split-globe">
            <div className="s-split-copy">
              <SectionHead
                id="network-title"
                eyebrow="For your guardians"
                lines={['Your circle sees what you see.', { text: 'No app required.', soft: true }]}
                lede="The alert carries a private link. Guardians open it in any browser to follow the incident while the phone can reach the internet."
              />
              <ul className="s-checks">
                <li><BatteryMedium size={17} aria-hidden="true" /> Status, battery and the time of the last update</li>
                <li><Route size={17} aria-hidden="true" /> The location trail that has synced, on a map</li>
                <li><Wifi size={17} aria-hidden="true" /> Refreshes on its own, with ten-second polling as a fallback</li>
              </ul>
              <div className="s-actions">
                <Link className="s-button s-button-glass" href="/track/demo">
                  Open the tracker demo <ArrowUpRight size={17} aria-hidden="true" />
                </Link>
              </div>
              <p className="s-note">The demo uses made-up data. A real link only shows data once the phone has synced it.</p>
            </div>
            <div className="s-globe-shell glass">
              <SignalGlobe />
            </div>
          </div>
        </section>

        {/* ---------- Safety map ---------- */}
        <section className="s-section" id="map" aria-labelledby="map-title">
          <div className="s-wrap s-split">
            <div className="s-split-copy">
              <SectionHead
                id="map-title"
                eyebrow="Safety map"
                lines={['Know where help is', { text: 'before you need it.', soft: true }]}
                lede="Search any place, then see police stations, hospitals, pharmacies and shelters near it from OpenStreetMap, on a vector map with walking routes scored for context."
              />
              <ul className="s-legend">
                {RADAR_LEGEND.map((entry) => {
                  const Icon = entry.icon;
                  return <li key={entry.label}><Icon size={15} aria-hidden="true" />{entry.label}</li>;
                })}
                <li className="s-legend-dev"><Bookmark size={15} aria-hidden="true" />Saved places <Tag status="in-development" /></li>
              </ul>
              <p className="s-note">
                A route score is context, not a promise of safety. Fresh places and routes need internet; places you have already loaded stay available.
              </p>
            </div>
            <Reveal className="s-radar glass">
              <SafetyRadar />
            </Reveal>
          </div>
        </section>

        {/* ---------- Danger listener ---------- */}
        <section className="s-section" id="listener" aria-labelledby="listener-title">
          <div className="s-wrap s-split">
            <div className="s-split-copy">
              <SectionHead
                id="listener-title"
                eyebrow="In development · danger listener"
                lines={['When you cannot reach the phone,', { text: 'your voice can start the countdown.', soft: true }]}
                lede="An opt-in listener for your keyword or a scream, running on the phone. It is an extra trigger with limits, and it is being built for 3.0."
              />
              <ul className="s-points">
                {LISTENER_POINTS.map((point) => (
                  <li key={point.title}><b>{point.title}</b> {point.body}</li>
                ))}
              </ul>
              <p className="s-note">It will miss some sounds and mistake others. That is why it only opens the countdown you can stop.</p>
            </div>
            <Reveal>
              <ListenerDemo />
            </Reveal>
          </div>
        </section>

        {/* ---------- AI guard ---------- */}
        <section className="s-section" id="ai" aria-labelledby="ai-title">
          <div className="s-wrap s-split s-split-ai">
            <div className="s-split-copy">
              <SectionHead
                id="ai-title"
                eyebrow="Afterwards"
                lines={['Say what happened.', { text: 'Leave with a draft.', soft: true }]}
                lede="The AI guard puts helplines first, then helps you write things down. It can turn your account into a First Information Report draft for you to review and take to the police."
              />
              <p className="s-note">
                The AI needs internet. The FIR is a draft, not an official filing. An offline template is built in.
              </p>
            </div>
            <Reveal className="s-ai-shell">
              <AiDemo />
            </Reveal>
          </div>
        </section>

        {/* ---------- Safe Home (quiet by design) ---------- */}
        <section className="s-section sh" id="safe-home" aria-labelledby="safe-home-title">
          <div className="s-wrap">
            <div className="sh-card glass">
              <div className="sh-copy">
                <p className="s-eyebrow">Safe Home</p>
                <h2 id="safe-home-title">A private place to write things down.</h2>
                <p className="s-lede">
                  For anyone documenting harm at home. A journal only you can open, kept on the phone and out of sight,
                  with a safety plan and a guide to your rights, including the Domestic Violence Act 2005 and Zero FIR.
                </p>
                <p className="s-note">
                  If someone may check your phone, read this page somewhere safe. You can leave quickly at any time:
                  {' '}<a className="sh-exit" href="https://www.google.com/search?q=weather" rel="noreferrer">leave this page <DoorOpen size={14} aria-hidden="true" /></a>
                </p>
              </div>
              <ul className="sh-list">
                {SAFE_HOME_POINTS.map((point) => (
                  <li key={point}><LockKeyhole size={15} aria-hidden="true" />{point}</li>
                ))}
              </ul>
            </div>
          </div>
        </section>

        {/* ---------- Privacy ---------- */}
        <section className="s-section" id="privacy" aria-labelledby="privacy-title">
          <div className="s-wrap">
            <SectionHead
              id="privacy-title"
              eyebrow="Privacy and trust"
              lines={['Built to keep your secrets', { text: 'on your phone.', soft: true }]}
              lede="A safety app knows where you go and who you trust. Shakti keeps as much of that as possible on the device, and says plainly what leaves it."
            />
            <div className="s-privacy">
              {PRIVACY.map((item, index) => {
                const Icon = item.icon;
                return (
                  <Reveal key={item.title} delay={index * 70} className="s-privacy-card glass">
                    <span className="bento-icon" aria-hidden="true"><Icon size={20} /></span>
                    <h3>{item.title}</h3>
                    <p>{item.body}</p>
                  </Reveal>
                );
              })}
            </div>

            <Reveal className="s-offline glass">
              <h3>With no mobile data</h3>
              <table>
                <caption className="sr-only">What keeps working without mobile data, and what needs internet</caption>
                <thead>
                  <tr>
                    <th scope="col">Keeps working</th>
                    <th scope="col">Needs internet</th>
                  </tr>
                </thead>
                <tbody>
                  {OFFLINE_ROWS.map((row) => (
                    <tr key={row.works}>
                      <td><Check size={15} aria-hidden="true" />{row.works}</td>
                      <td><Wifi size={15} aria-hidden="true" />{row.needs}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
              <p className="s-note">Carrier SMS is handed to Android, not confirmed as delivered. It still needs a SIM, signal, permission and a plan that can send it.</p>
            </Reveal>
          </div>
        </section>

        {/* ---------- Helplines ---------- */}
        <section className="s-section" id="helplines" aria-labelledby="helplines-title">
          <div className="s-wrap">
            <SectionHead
              id="helplines-title"
              eyebrow="India helplines"
              lines={['In danger right now?', { text: 'Call first.', soft: true }]}
              lede="These national numbers are free to call. Shakti keeps them one tap away inside the app too."
            />
            <ul className="s-helplines">
              {HELPLINES.map((line) => (
                <li key={line.number}>
                  <a className="glass" href={`tel:${line.number}`} aria-label={`Call ${line.number}, ${line.name}`}>
                    <span className="s-helpline-icon" aria-hidden="true"><Phone size={17} /></span>
                    <strong>{line.number}</strong>
                    <span className="s-helpline-name">{line.name}</span>
                    <small>{line.detail}</small>
                  </a>
                </li>
              ))}
            </ul>
          </div>
        </section>

        {/* ---------- Open source ---------- */}
        <section className="s-section" id="opensource" aria-labelledby="opensource-title">
          <div className="s-wrap">
            <div className="os-card glass">
              <div className="os-copy">
                <SectionHead
                  id="opensource-title"
                  eyebrow="Open source"
                  lines={['Read every line', { text: 'before you trust it.', soft: true }]}
                  lede="A safety app asks for a lot of trust. Shakti earns it the plain way: the code is public, and so are its limits."
                />
                <div className="s-actions">
                  <a className="s-button s-button-glass" href={GITHUB_URL} rel="noopener noreferrer" target="_blank">
                    <GitHubMark size={17} /> Read the code on GitHub
                  </a>
                  <a className="s-link" href={`${GITHUB_URL}/issues`} rel="noopener noreferrer" target="_blank">
                    Open an issue <ArrowUpRight size={15} aria-hidden="true" />
                  </a>
                </div>
              </div>
              <ul className="os-grid">
                {OPEN_SOURCE.map((item) => {
                  const Icon = item.icon;
                  return (
                    <li key={item.title}>
                      <span className="bento-icon" aria-hidden="true"><Icon size={20} /></span>
                      <h3>{item.title}</h3>
                      <p>{item.body}</p>
                    </li>
                  );
                })}
              </ul>
            </div>
          </div>
        </section>

        {/* ---------- FAQ ---------- */}
        <section className="s-section" id="faq" aria-labelledby="faq-title">
          <div className="s-wrap s-faq-wrap">
            <SectionHead
              id="faq-title"
              eyebrow="Questions"
              lines={['Straight answers,', { text: 'including the limits.', soft: true }]}
            />
            <div className="s-faq">
              {FAQS.map((item) => (
                <details key={item.question} className="glass">
                  <summary>
                    {item.question}
                    <Plus size={18} aria-hidden="true" />
                  </summary>
                  <p>{item.answer}</p>
                </details>
              ))}
            </div>
          </div>
        </section>

        {/* ---------- Download ---------- */}
        <section className="s-section s-final" id="download" aria-labelledby="download-title">
          <div className="s-wrap">
            <Reveal className="s-final-card glass">
              {/* The v3 lockup draws itself on (brand/v3/logo-animated.svg); it is static under reduced motion. */}
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img className="s-final-lockup" src="/brand/shakti-logo-animated.svg" width={371} height={176} alt="Shakti" loading="lazy" />
              <p className="s-final-tagline" lang="hi">{BRAND.TAGLINE_HI}</p>
              <h2 id="download-title">Set it up before<br /><span className="s-soft">the walk home.</span></h2>
              <p className="s-lede">
                Shakti is in alpha. Testing builds are published on GitHub; there is no Play Store listing yet.
                Add your circle, send them a test with their consent, and check the triggers on your own phone.
              </p>
              <div className="s-actions s-actions-center">
                <Magnet>
                  <a className="s-button s-button-primary" href={DOWNLOAD_URL}>
                    <ArrowDownToLine size={18} aria-hidden="true" />
                    Download the latest release
                  </a>
                </Magnet>
                <a className="s-button s-button-glass" href={`${GITHUB_URL}/releases`} rel="noopener noreferrer" target="_blank">
                  All releases <ArrowUpRight size={17} aria-hidden="true" />
                </a>
              </div>
              <p className="s-final-small">
                Android 7.0 or later. <Link href="/track/demo">Open the guardian demo <ArrowRight size={13} aria-hidden="true" /></Link>
              </p>
            </Reveal>
          </div>
        </section>
      </main>

      <footer className="s-footer">
        <div className="s-wrap s-footer-inner">
          <div className="s-footer-brand">
            <a href="#main" className="s-brand"><LogoMark /><span>{BRAND.wordmark}</span></a>
            <p className="s-footer-tagline">{BRAND.TAGLINE}</p>
            <p>A community project by Lekhan, Manas, Vikat and Hemanth, Department of Computer Science and Engineering, Don Bosco Institute of Technology, Bengaluru.</p>
          </div>
          <nav className="s-footer-nav" aria-label="Footer">
            <a href="#features">Features</a>
            <a href="#story">How it works</a>
            <a href="#safe-home">Safe Home</a>
            <a href="#privacy">Privacy</a>
            <a href="#helplines">Helplines</a>
            <Link href="/track/demo">Guardian demo</Link>
            <a href={GITHUB_URL} rel="noopener noreferrer" target="_blank">GitHub</a>
          </nav>
        </div>
        <p className="s-wrap s-footer-fine">
          Shakti supports, but does not replace, emergency services. In immediate danger, call 112.
          Open source under Apache-2.0. Set in Google Sans Flex (SIL OFL 1.1).
        </p>
      </footer>
      <MotionToggle />
    </div>
  );
}
