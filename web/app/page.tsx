import Link from 'next/link';
import {
  ArrowDownToLine,
  ArrowRight,
  ArrowUpRight,
  BatteryMedium,
  Check,
  CircleCheckBig,
  CircleDot,
  Clock3,
  CloudOff,
  Diamond,
  Mic,
  Phone,
  Plus,
  Power,
  Route,
  Square,
  Triangle,
  Vibrate,
  Wifi,
} from 'lucide-react';
import { GitHubMark, Header, LogoMark } from '@/components/landing/Header';
import { HeroPhone } from '@/components/landing/HeroPhone';
import { SignalGlobe } from '@/components/landing/SignalGlobe';
import { ResponseLab } from '@/components/landing/ResponseLab';
import { TriggerDemoStage } from '@/components/landing/TriggerDemoStage';
import { SafetyRadar } from '@/components/landing/SafetyRadar';
import { AiDemo } from '@/components/landing/AiDemo';
import { SosTimeline } from '@/components/landing/SosTimeline';
import { Spotlight } from '@/components/landing/Spotlight';
import { MotionToggle } from '@/components/landing/MotionToggle';
import { Magnet } from '@/components/motion/Magnet';
import { Reveal } from '@/components/motion/Reveal';
import { SmoothScroll } from '@/components/motion/SmoothScroll';
import {
  FAQS,
  GUIDES,
  IM_SAFE,
  MEDICAL_ID,
  NEW_IN_RELEASE,
  OFFLINE_ROWS,
  PRIVACY,
  RIDE_SAFE,
  TOOLKIT,
  type Feature,
} from '@/components/landing/content';
import { HELPLINES } from '@/lib/helplines';
import './landing.css';

const GITHUB_URL = 'https://github.com/lekhanpro/shakti';
const DOWNLOAD_URL = process.env.NEXT_PUBLIC_DOWNLOAD_URL?.trim() || `${GITHUB_URL}/releases/latest`;

const PRINCIPLES = [
  { title: 'Saved on the phone first.', body: 'The incident is written locally before Shakti asks the network for anything.' },
  { title: 'Every channel on its own.', body: 'A failed internet request never holds up the SMS handed to your carrier.' },
  { title: 'Guardians need only a browser.', body: 'Your circle opens a link. No app to install, no account to make.' },
] as const;

const TRIGGER_CHIPS = [
  { icon: Power, label: 'Power key ×3' },
  { icon: Vibrate, label: 'Hard shake' },
  { icon: Mic, label: 'Your phrase' },
  { icon: Clock3, label: 'Missed check-in' },
] as const;

const RADAR_LEGEND = [
  { icon: CircleDot, label: 'Police stations' },
  { icon: Square, label: 'Hospitals' },
  { icon: Triangle, label: 'Pharmacies' },
  { icon: Diamond, label: 'Shelters' },
] as const;

function NewTag() {
  return <span className="s-new">New</span>;
}

function TileHead({ feature }: { feature: Feature }) {
  const Icon = feature.icon;
  return (
    <>
      <span className="bento-icon" aria-hidden="true"><Icon size={20} /></span>
      <h3>
        {feature.title}
        {feature.isNew ? <NewTag /> : null}
      </h3>
      <p>{feature.body}</p>
    </>
  );
}

function SectionHead({ id, title, lede, eyebrow }: { id: string; title: React.ReactNode; lede?: React.ReactNode; eyebrow?: string }) {
  return (
    <Reveal className="s-head">
      {eyebrow ? <p className="s-eyebrow">{eyebrow}</p> : null}
      <h2 id={id}>{title}</h2>
      {lede ? <p className="s-lede">{lede}</p> : null}
    </Reveal>
  );
}

export default function Home() {
  return (
    <div className="shakti-site">
      <SmoothScroll />
      <div className="s-aurora" aria-hidden="true">
        <span className="s-aurora-a" />
        <span className="s-aurora-b" />
        <span className="s-aurora-c" />
      </div>
      <div className="s-grain" aria-hidden="true" />

      <Header downloadHref={DOWNLOAD_URL} githubHref={GITHUB_URL} />

      <main id="main" tabIndex={-1}>
        {/* ---------- Hero ---------- */}
        <section className="s-hero s-wrap" aria-labelledby="hero-title">
          <div className="s-hero-copy">
            <p className="s-pill glass">
              <span className="s-pill-dot" aria-hidden="true" />
              New: Ride Safe, Medical ID and one-tap check-ins
            </p>
            <h1 id="hero-title">
              Your people.
              <span className="s-hero-accent">One signal away.</span>
            </h1>
            <p className="s-hero-lede">
              Shakti is a personal-safety app for Android. One trigger starts a short countdown, then
              hands an SMS with your location to your carrier without waiting on mobile data, and gives
              your circle a tracker link they open in any browser.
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
            <ul className="s-hero-facts" aria-label="At a glance">
              <li><Check size={15} aria-hidden="true" /> Android 7.0 and later</li>
              <li><Check size={15} aria-hidden="true" /> SMS without mobile data</li>
              <li><Check size={15} aria-hidden="true" /> No ads, open source (Apache-2.0)</li>
            </ul>
          </div>
          <div className="s-hero-stage">
            <HeroPhone />
          </div>
        </section>

        {/* ---------- Principles ---------- */}
        <section className="s-principles-band" aria-label="How Shakti is built">
          <dl className="s-wrap s-principles">
            {PRINCIPLES.map((item, index) => (
              <Reveal key={item.title} delay={index * 90} className="s-principle glass">
                <dt><span aria-hidden="true">0{index + 1}</span>{item.title}</dt>
                <dd>{item.body}</dd>
              </Reveal>
            ))}
          </dl>
        </section>

        {/* ---------- Features bento ---------- */}
        <section className="s-section" id="features" aria-labelledby="features-title">
          <div className="s-wrap">
            <SectionHead
              id="features-title"
              eyebrow="The toolkit"
              title={<>Everything you reach for,<br /><span className="s-soft">in one calm app.</span></>}
              lede="Built for the walk home, the late cab and the moment something feels off. Large targets, plain words, and nothing that needs a second try."
            />
            <ul className="s-ribbon" aria-label="New in this release">
              {NEW_IN_RELEASE.map((item) => <li key={item}><NewTag />{item}</li>)}
            </ul>

            <Spotlight className="bento">
              <article className="bento-tile spot glass bento-sos">
                <span className="bento-icon bento-icon-sos" aria-hidden="true"><Power size={20} /></span>
                <h3>SOS, however you can reach it.</h3>
                <p>
                  Tap the button, press the power key three times, shake hard, or say your phrase.
                  A five-second countdown lets you cancel; the silent duress PIN skips it.
                </p>
                <ul className="bento-chips" aria-label="Ways to start an SOS">
                  {TRIGGER_CHIPS.map((chip) => {
                    const Icon = chip.icon;
                    return <li key={chip.label}><Icon size={15} aria-hidden="true" />{chip.label}</li>;
                  })}
                </ul>
                <div className="bento-sos-visual" aria-hidden="true">
                  <span /><span /><span />
                  <b>SOS</b>
                </div>
              </article>

              <article className="bento-tile spot glass bento-ride">
                <TileHead feature={RIDE_SAFE} />
                <div className="bento-ride-visual" aria-hidden="true">
                  <div className="ride-card">
                    <small>Cab shared with your circle</small>
                    <strong className="ride-plate">KA 05 MX 4821</strong>
                    <span>Driver: R. Kumar · White hatchback</span>
                  </div>
                  <div className="ride-chip"><Route size={14} /> Walk With Me started · 32 min</div>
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
            <p className="s-note">
              Illustrations use made-up details. Power-key, shake and voice triggers depend on the phone and the permissions you grant.
            </p>
          </div>
        </section>

        {/* ---------- Trigger demo ---------- */}
        <section className="s-section" id="trigger" aria-labelledby="trigger-title">
          <div className="s-wrap s-split">
            <div className="s-split-copy">
              <SectionHead
                id="trigger-title"
                eyebrow="Try it"
                title={<>A pattern your hand<br /><span className="s-soft">remembers in the dark.</span></>}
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

        {/* ---------- How an SOS works ---------- */}
        <section className="s-section" id="story" aria-labelledby="story-title">
          <div className="s-wrap s-story">
            <div className="s-story-head">
              <SectionHead
                id="story-title"
                eyebrow="How an SOS works"
                title={<>Five steps,<br /><span className="s-soft">each one on its own.</span></>}
                lede="The order matters: save first, then reach out on every channel separately, so one failure cannot stall the rest."
              />
            </div>
            <SosTimeline />
          </div>
        </section>

        {/* ---------- Response lab ---------- */}
        <section className="s-section" id="response" aria-labelledby="response-title">
          <div className="s-wrap">
            <SectionHead
              id="response-title"
              eyebrow="See it respond"
              title={<>Switch the internet off.<br /><span className="s-soft">The SMS handoff still happens.</span></>}
              lede="Step through an SOS, then turn off the simulated connection. Cloud updates queue for later; the local save and the carrier SMS do not wait for them."
            />
            <Reveal>
              <ResponseLab />
            </Reveal>
          </div>
        </section>

        {/* ---------- Guardians ---------- */}
        <section className="s-section" id="network" aria-labelledby="network-title">
          <div className="s-wrap s-split s-split-globe">
            <div className="s-split-copy">
              <SectionHead
                id="network-title"
                eyebrow="For your guardians"
                title={<>Your circle sees what you see.<br /><span className="s-soft">No app required.</span></>}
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
                title={<>Know where help is<br /><span className="s-soft">before you need it.</span></>}
                lede="Shakti looks up police stations, hospitals, pharmacies and shelters near you from OpenStreetMap, and scores walking routes to give you more to go on."
              />
              <ul className="s-legend">
                {RADAR_LEGEND.map((entry) => {
                  const Icon = entry.icon;
                  return <li key={entry.label}><Icon size={15} aria-hidden="true" />{entry.label}</li>;
                })}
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

        {/* ---------- AI guard ---------- */}
        <section className="s-section" id="ai" aria-labelledby="ai-title">
          <div className="s-wrap s-split s-split-ai">
            <div className="s-split-copy">
              <SectionHead
                id="ai-title"
                eyebrow="Afterwards"
                title={<>Say what happened.<br /><span className="s-soft">Leave with a draft.</span></>}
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

        {/* ---------- Privacy ---------- */}
        <section className="s-section" id="privacy" aria-labelledby="privacy-title">
          <div className="s-wrap">
            <SectionHead
              id="privacy-title"
              eyebrow="Privacy and trust"
              title={<>Built to keep your secrets<br /><span className="s-soft">on your phone.</span></>}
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
            </Reveal>
          </div>
        </section>

        {/* ---------- Helplines ---------- */}
        <section className="s-section" id="helplines" aria-labelledby="helplines-title">
          <div className="s-wrap">
            <SectionHead
              id="helplines-title"
              eyebrow="India helplines"
              title={<>In danger right now?<br /><span className="s-soft">Call first.</span></>}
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

        {/* ---------- FAQ ---------- */}
        <section className="s-section" id="faq" aria-labelledby="faq-title">
          <div className="s-wrap s-faq-wrap">
            <SectionHead
              id="faq-title"
              eyebrow="Questions"
              title={<>Straight answers,<br /><span className="s-soft">including the limits.</span></>}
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
              <LogoMark className="s-final-logo" />
              <h2 id="download-title">Set it up before<br /><span className="s-soft">the walk home.</span></h2>
              <p className="s-lede">
                Shakti is in alpha. Testing builds are published on GitHub; there is no Play Store listing yet.
                Add your circle, send them a test with their consent, and check the triggers on your own phone.
              </p>
              <div className="s-actions s-actions-center">
                <Magnet>
                  <a className="s-button s-button-primary" href={DOWNLOAD_URL}>
                    <ArrowDownToLine size={18} aria-hidden="true" />
                    Download for Android
                  </a>
                </Magnet>
                <a className="s-button s-button-glass" href={GITHUB_URL} rel="noopener noreferrer" target="_blank">
                  <GitHubMark size={17} /> Read the code on GitHub
                </a>
              </div>
              <p className="s-final-small">
                Android 7.0 or later. <Link href="/track/demo">Try the guardian demo <ArrowRight size={13} aria-hidden="true" /></Link>
              </p>
            </Reveal>
          </div>
        </section>
      </main>

      <footer className="s-footer">
        <div className="s-wrap s-footer-inner">
          <div className="s-footer-brand">
            <a href="#main" className="s-brand"><LogoMark /><span>shakti</span></a>
            <p>A community project by Lekhan, Manas, Vikat and Hemanth, Department of Computer Science and Engineering, Don Bosco Institute of Technology, Bengaluru.</p>
          </div>
          <nav className="s-footer-nav" aria-label="Footer">
            <a href="#features">Features</a>
            <a href="#privacy">Privacy</a>
            <a href="#helplines">Helplines</a>
            <Link href="/track/demo">Guardian demo</Link>
            <a href={GITHUB_URL} rel="noopener noreferrer" target="_blank">GitHub</a>
          </nav>
        </div>
        <p className="s-wrap s-footer-fine">
          Shakti supports, but does not replace, emergency services. In immediate danger, call 112.
        </p>
      </footer>
      <MotionToggle />
    </div>
  );
}
