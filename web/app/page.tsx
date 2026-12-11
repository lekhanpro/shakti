import Link from 'next/link';
import { GitHubMark, LogoMark } from '@/components/landing/Header';
import { QuickExit } from '@/components/landing/QuickExit';
import { SceneMount } from '@/components/site/SceneMount';
import { BRAND, DOWNLOAD_URL, FAQS, GITHUB_URL, TAGLINE } from '@/components/landing/content';
import { HELPLINES } from '@/lib/helplines';
import './site.css';

/** The four beats of an SOS. Facts from SOS_STEPS in components/landing/content.ts. */
const STORY = [
  {
    title: 'Something starts it.',
    body: 'The SOS button, three power-key presses, a shake, your spoken phrase or a missed check-in.',
    shot: '/site/home-dark.webp',
    alt: 'The Shakti home screen with its SOS button',
  },
  {
    title: 'Five seconds to change your mind.',
    body: 'A countdown with a large Cancel. Swipe it away and nothing is sent.',
    shot: '/site/sos-countdown-dark.webp',
    alt: 'The SOS countdown at three seconds, with Swipe to cancel',
  },
  {
    title: 'Saved first, then texted.',
    body: 'The incident is saved on the phone, then your SMS goes to the carrier without waiting for mobile data.',
    note: 'A handoff to Android is not proof of delivery, and the app says so.',
    shot: '/site/sos-active-dark.webp',
    alt: 'The SOS active screen listing each channel and its status',
  },
  {
    title: 'Your circle follows along.',
    body: 'Once the phone is online, guardians watch your trail from a link in any browser.',
    shot: '/site/map-dark.webp',
    alt: 'The Shakti safety map',
  },
] as const;

/** Trimmed from TOOLKIT, RIDE_SAFE and MEDICAL_ID in content.ts; same claims, fewer words. */
const TOOLS = [
  { title: 'Silent duress PIN', body: 'A second PIN opens decoy notes and quietly starts an alert.' },
  { title: 'Walk With Me', body: 'Miss a check-in on the walk home and an SOS starts for you.' },
  { title: 'Ride Safe', body: 'Texts the cab’s number plate and driver name to your circle.' },
  { title: 'Fake call', body: 'A believable incoming call, on a delay you pick.' },
  { title: 'Evidence vault', body: 'Optional audio, encrypted on your phone behind your PIN.' },
  { title: 'Medical ID', body: 'Blood group and allergies for responders, only if you choose.' },
] as const;

const PRIVACY = [
  { title: 'PINs never leave the phone.', body: 'Salted and hashed on the device. Shakti keeps the hash, never the PIN.' },
  { title: 'A link, not an account.', body: 'Guardians read one incident through a share token, behind row-level security.' },
  { title: 'No ads, no tracking SDKs.', body: 'No advertising or analytics libraries ship in the app.' },
] as const;

const FAQ_PICK = [
  'What if I trigger it by accident?',
  'Is Shakti ready to rely on?',
  'What is the danger listener, and is it always on?',
  'Where can I read the code?',
];

export default function Home() {
  const faqs = FAQS.filter((f) => FAQ_PICK.includes(f.question));
  return (
    <>
      <SceneMount />
      <header className="nav">
        <div className="wrap nav-row">
          <a className="brand" href="#hero" aria-label="Shakti, back to top">
            <LogoMark />
            <span>{BRAND.wordmark}</span>
          </a>
          <nav aria-label="Page" className="nav-links">
            <a href="#story">How it works</a>
            <a href="#guardian">Guardian view</a>
            <a href="#helplines">Helplines</a>
            <a className="btn btn-small" href={DOWNLOAD_URL}>
              Download
            </a>
          </nav>
        </div>
      </header>
      <QuickExit />

      <main id="main">
        <section id="hero" className="hero" aria-labelledby="hero-title">
          <div className="wrap hero-grid">
            <div className="hero-copy">
              <h1 id="hero-title" className="display">
                {TAGLINE}
              </h1>
              <p className="lede">One press texts your trusted people from your SIM, no data needed.</p>
              <div className="actions">
                <a className="btn" href={DOWNLOAD_URL}>
                  Download for Android
                </a>
                <Link className="btn btn-ghost" href="/track/demo">
                  Try the guardian demo
                </Link>
              </div>
            </div>
            <figure className="hero-shot scene-fallback">
              <img src="/site/sos-countdown-dark.webp" width={512} height={1128} alt="The Shakti SOS countdown, with a large Swipe to cancel" fetchPriority="high" />
            </figure>
          </div>
        </section>

        <section id="story" className="story" aria-labelledby="story-title">
          <div className="story-pin">
            <div className="wrap story-grid">
              <div className="story-copy">
                <h2 id="story-title" className="section-head">What one press sets off</h2>
                <ol className="steps">
                  {STORY.map((s, i) => (
                    <li key={s.title} className="sos-step" data-i={i}>
                      <span className="step-n" aria-hidden="true">{i + 1}</span>
                      <div>
                        <h3>{s.title}</h3>
                        <p>{s.body}</p>
                        {'note' in s ? <p className="note">{s.note}</p> : null}
                      </div>
                      <img className="step-shot scene-fallback" src={s.shot} width={512} height={1128} alt={s.alt} loading="lazy" />
                    </li>
                  ))}
                </ol>
              </div>
            </div>
          </div>
        </section>

        <section id="tools" className="band tools" aria-labelledby="tools-title">
          <div className="wrap">
            <h2 id="tools-title" className="section-head">For the minutes before it gets worse</h2>
            <ul className="tool-list">
              {TOOLS.map((t) => (
                <li key={t.title}>
                  <h3>{t.title}</h3>
                  <p>{t.body}</p>
                </li>
              ))}
            </ul>
          </div>
        </section>

        <section id="privacy" className="band privacy" aria-labelledby="privacy-title">
          <div className="wrap privacy-grid">
            <h2 id="privacy-title" className="statement">Kept on your phone, not on a server.</h2>
            <dl className="facts">
              {PRIVACY.map((p) => (
                <div key={p.title}>
                  <dt>{p.title}</dt>
                  <dd>{p.body}</dd>
                </div>
              ))}
            </dl>
          </div>
        </section>

        <section id="guardian" className="band guardian" aria-labelledby="guardian-title">
          <div className="wrap guardian-grid">
            <div>
              <h2 id="guardian-title" className="section-head">Your circle needs only a browser.</h2>
              <p className="body-lg">The SMS carries a private link. It opens a live map with your status and battery, with nothing to install.</p>
              <Link className="btn btn-ghost" href="/track/demo">
                Open the guardian demo
              </Link>
            </div>
            <figure className="guardian-shot">
              <img src="/site/tracker-demo.webp" width={1280} height={800} alt="The guardian tracker demo in a browser: a map with the trail and the incident status" loading="lazy" />
              <figcaption>The tracker demo at /track/demo, with simulated data.</figcaption>
            </figure>
          </div>
        </section>

        <section id="helplines" className="band helplines" aria-labelledby="helplines-title">
          <div className="wrap">
            <h2 id="helplines-title" className="section-head">In danger right now? Call first.</h2>
            <ul className="lines">
              {HELPLINES.map((h) => (
                <li key={h.number}>
                  <a href={`tel:${h.number}`} className={h.number === '112' ? 'line line-sos' : 'line'} aria-label={`Call ${h.number}, ${h.name}`}>
                    <span className="line-n">{h.number}</span>
                    <span className="line-name">{h.name}</span>
                    <span className="line-detail">{h.detail}</span>
                  </a>
                </li>
              ))}
            </ul>
          </div>
        </section>

        <section id="faq" className="band faq" aria-labelledby="faq-title">
          <div className="wrap faq-grid">
            <h2 id="faq-title" className="section-head">Before you rely on it</h2>
            <div className="qa">
              {faqs.map((f) => (
                <details key={f.question}>
                  <summary>{f.question}</summary>
                  <p>{f.answer}</p>
                </details>
              ))}
            </div>
          </div>
        </section>

        <section id="download" className="band download" aria-labelledby="download-title">
          <div className="wrap download-row">
            <h2 id="download-title" className="statement">Set it up before the walk home.</h2>
            <div>
              <div className="actions">
                <a className="btn" href={DOWNLOAD_URL}>
                  Download for Android
                </a>
                <a className="btn btn-ghost" href={GITHUB_URL} rel="noopener noreferrer" target="_blank">
                  <GitHubMark size={17} /> Read the code
                </a>
              </div>
              <p className="small">An alpha in testing. Builds are on GitHub releases; there is no Play Store listing yet.</p>
            </div>
          </div>
        </section>
      </main>

      <footer className="foot">
        <div className="wrap foot-row">
          <p className="foot-brand">
            <LogoMark /> {BRAND.wordmark}
            <span lang="hi">{BRAND.TAGLINE_HI}</span>
          </p>
          <p className="small">A free, open-source community project at Don Bosco Institute of Technology, Bengaluru. Apache-2.0.</p>
        </div>
      </footer>
    </>
  );
}
