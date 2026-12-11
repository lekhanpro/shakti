import {
  AudioLines,
  BellRing,
  Bookmark,
  Car,
  PackageOpen,
  CircleCheckBig,
  EyeOff,
  FileLock2,
  Footprints,
  HardDrive,
  HeartPulse,
  KeyRound,
  LibraryBig,
  Link2,
  MapPinned,
  MessageSquareText,
  PhoneIncoming,
  ShieldCheck,
  Siren,
  Sparkles,
  type LucideIcon,
} from 'lucide-react';

/**
 * Landing-page copy. Every claim here is checked against the app source and
 * the root README (claim review of 2026-12-09). Rules that keep it honest:
 * - An SMS handoff to Android is not delivery, and never reads as delivery.
 * - Anything that needs internet, a configured backend or device permission says so.
 * - Route and place information helps someone decide; it never promises safety.
 * - No user counts, testimonials, press logos or response-time numbers.
 */

/**
 * Brand lines from the v3 identity (brand/v3/README.md, "Sakhi S"). The hero
 * h1 repeats the tagline as text and the browser smoke test asserts it, so
 * change them together.
 */
export const BRAND = {
  name: 'Shakti',
  wordmark: 'shakti',
  TAGLINE: 'Your strength. Your circle.',
  /** Hindi companion line. Set with lang="hi": Google Sans Flex has no Devanagari. */
  TAGLINE_HI: 'हिम्मत भी, साथ भी।',
  DESCRIPTOR:
    'Shakti is a free, open-source Android app that sends your SOS by text message to the people you trust, no internet needed.',
} as const;
export const TAGLINE = BRAND.TAGLINE;

export const GITHUB_URL = 'https://github.com/lekhanpro/shakti';
/** Always the latest GitHub release; no client request to the GitHub API. */
export const DOWNLOAD_URL = process.env.NEXT_PUBLIC_DOWNLOAD_URL?.trim() || `${GITHUB_URL}/releases/latest`;

/** Built and shipped in a release, or still being built on a branch. */
export type FeatureStatus = 'shipped' | 'in-development';

export interface Feature {
  icon: LucideIcon;
  title: string;
  body: string;
  /** True for features introduced in the current release. */
  isNew?: boolean;
  /** Omitted means shipped. */
  status?: FeatureStatus;
}

/** The release ribbon above the bento grid. */
export const NEW_IN_RELEASE = [
  'Safe Home',
  'Vector map with place search',
  'Ride Safe',
  'One-tap "I’m safe"',
  'Medical ID',
  'Offline Safety Guides',
] as const;

export const RIDE_SAFE: Feature = {
  icon: Car,
  title: 'Ride Safe',
  body: 'Before a cab pulls away, share the number plate and driver name with your circle by SMS. Walk With Me starts on its own, so the trip has a check-in timer.',
  isNew: true,
};

export const IM_SAFE: Feature = {
  icon: CircleCheckBig,
  title: 'One tap: "I\'m safe"',
  body: 'Home, or out of the situation? One tap sends your circle a check-in, so nobody is left wondering.',
  isNew: true,
};

export const MEDICAL_ID: Feature = {
  icon: HeartPulse,
  title: 'Medical ID',
  body: 'An optional card for responders: blood group, allergies, conditions and an emergency contact. You choose what goes on it and whether it shows on the lock screen.',
  isNew: true,
};

export const GUIDES: Feature = {
  icon: LibraryBig,
  title: 'Safety Guides, offline',
  body: 'Short, practical guides stored on the phone, readable with no signal at all.',
  isNew: true,
};

/** Smaller bento tiles, in reading order after the large ones. */
export const TOOLKIT: readonly Feature[] = [
  {
    icon: EyeOff,
    title: 'Silent duress PIN',
    body: 'Forced to unlock? A second PIN opens harmless decoy notes and quietly starts an alert, with no countdown on screen.',
  },
  {
    icon: Footprints,
    title: 'Walk With Me',
    body: 'Set an escort timer for the walk home. Miss a check-in and Shakti starts an SOS for you.',
  },
  {
    icon: FileLock2,
    title: 'Evidence vault',
    body: 'Optional audio is recorded during an incident and encrypted on your phone, behind your PIN.',
  },
  {
    icon: PhoneIncoming,
    title: 'Fake call',
    body: 'A believable incoming call on a delay you pick: a polite way out of a conversation.',
  },
  {
    icon: Siren,
    title: 'Siren and strobe',
    body: 'A loud alarm and the camera flash to draw attention, when you want to be noticed.',
  },
  {
    icon: MapPinned,
    title: 'Safety map',
    body: 'Search any place, and see nearby police stations, hospitals, pharmacies and shelters, with walking routes scored for context. Fresh results need internet.',
  },
  {
    icon: MessageSquareText,
    title: 'AI guard and FIR draft',
    body: 'Talk it through, then turn it into a First Information Report draft to review. Needs internet; an offline FIR template is always there.',
  },
  {
    icon: Sparkles,
    title: 'A calmer interface',
    body: 'The app now uses a liquid-glass design with large targets, high contrast and reduced-motion support, in light and dark.',
    isNew: true,
  },
];

/** "How an SOS works": the same five stages the app's state machine moves through. */
export const SOS_STEPS = [
  {
    title: 'Something starts it.',
    body: 'The on-screen button, three quick power-key presses, a hard shake, your spoken phrase, a missed Walk With Me check-in, or the silent duress PIN.',
    note: 'Power-key and sensor triggers depend on the device and the permissions you grant.',
  },
  {
    title: 'Five seconds to change your mind.',
    body: 'An ordinary SOS opens a countdown, five seconds by default, with a large Cancel. The duress PIN skips it so nothing shows on screen.',
    note: 'The countdown length is yours to set.',
  },
  {
    title: 'Saved on the phone first.',
    body: 'Shakti records the incident locally before it asks the network for anything, so a dead connection cannot lose it.',
    note: 'Location is included when the phone has a fix.',
  },
  {
    title: 'Every channel on its own.',
    body: 'The SMS is handed to your carrier without waiting on mobile data. Cloud alerts, optional audio and the siren each run separately, so one failing cannot hold up another.',
    note: 'An SMS handoff is not confirmation that it was delivered or read.',
  },
  {
    title: 'Your circle follows along, until you are safe.',
    body: 'When the phone is online, guardians open a tracker link in any browser. When it is over, you confirm with your PIN and Shakti tries to let your circle know.',
    note: 'The tracker needs internet and a configured backend.',
  },
] as const;

export const PRIVACY: readonly Feature[] = [
  {
    icon: KeyRound,
    title: 'PINs never leave the phone',
    body: 'Your PINs are salted and hashed on the device with PBKDF2-SHA256. Shakti stores the hash, never the PIN.',
  },
  {
    icon: HardDrive,
    title: 'Evidence stays encrypted',
    body: 'Audio evidence is encrypted on your phone. You decide whether to play it back or export it.',
  },
  {
    icon: Link2,
    title: 'A link, not an account',
    body: 'Guardians read one incident through a share token. The database enforces row-level security, and anonymous visitors get no direct access to incident tables.',
  },
  {
    icon: ShieldCheck,
    title: 'No ads, no tracking SDKs',
    body: 'The app ships no advertising or analytics libraries. The source is public, so you can check.',
  },
];

/** What keeps working with no mobile data, straight from the README. */
export const OFFLINE_ROWS = [
  { works: 'Countdown, contacts, PIN and decoy notes', needs: 'Cloud alerts and tracker updates' },
  { works: 'Carrier SMS, with a SIM, signal and permission', needs: 'AI guard replies' },
  { works: 'Audio recording and encryption, siren and strobe', needs: 'Fresh map tiles, routes and nearby places' },
  { works: 'Location trail, when the phone has a fix', needs: 'Uploading the saved trail' },
  { works: 'Safety Guides, Medical ID and the FIR template', needs: 'Guardians opening the live tracker' },
] as const;

export interface Faq {
  question: string;
  answer: string;
}

export const FAQS: readonly Faq[] = [
  {
    question: 'Does Shakti work without mobile data?',
    answer:
      'The SOS itself does. The countdown, the local incident record and the SMS to your contacts do not wait on an internet request; the SMS needs a SIM, cellular signal, SMS permission and a plan that can send it. Cloud alerts, live tracker updates, the AI guard and fresh map results need internet, and queued data uploads once you are back online.',
  },
  {
    question: 'Will my contacts definitely get the alert?',
    answer:
      'Nobody can promise that, and Shakti does not. It hands the SMS to Android and tries each channel independently, but carrier delivery, the contact’s phone and whether they read it are outside the app’s control. Test with a contact who knows you are testing.',
  },
  {
    question: 'Do my guardians need to install anything?',
    answer:
      'No. They get a link they can open in any browser to see your status, battery and the location trail that has synced. The link works once the phone has been online and the backend is configured.',
  },
  {
    question: 'What if I trigger it by accident?',
    answer:
      'An ordinary SOS starts a countdown, five seconds by default, with a large Cancel button. The silent duress PIN is the one path that skips it, on purpose.',
  },
  {
    question: 'How does Ride Safe work?',
    answer:
      'Before a cab ride, enter or confirm the number plate and driver name. Shakti sends them to your circle by SMS and starts a Walk With Me timer for the trip, so a missed check-in can start an SOS.',
  },
  {
    question: 'What shows on the Medical ID?',
    answer:
      'Only what you type in, such as blood group, allergies, conditions and an emergency contact. It is optional, and you choose whether it appears on the lock screen.',
  },
  {
    question: 'Is Shakti ready to rely on?',
    answer:
      'Not yet. It is an alpha being verified by a university team. Testing builds appear on the GitHub releases page; there is no Play Store listing yet. Power-key behaviour, background limits and battery use vary by phone, so try it on yours before you need it.',
  },
  {
    question: 'Where can I read the code?',
    answer:
      'All of it, the Android app, the backend and this website, is public on GitHub. Issues and careful pull requests are welcome.',
  },
  {
    question: 'What is the danger listener, and is it always on?',
    answer:
      'It is being built for 3.0 and is off unless you turn it on. When enabled it listens on the phone for distress phrases and sounds such as screaming, shouting, crying or breaking glass, while the app is open or during Walk With Me. It needs microphone permission and can only start the ordinary countdown, which you can cancel. It will miss things and can be fooled, so it is an extra trigger, not a guarantee.',
  },
];

/**
 * Features being built for 3.0 on development branches. They are not in a
 * release yet (CHANGELOG 2.1.0), so the page labels them "In development".
 */
export const IN_DEVELOPMENT: readonly Feature[] = [
  {
    icon: BellRing,
    title: '"Check on me"',
    body: 'Schedule a check-in and confirm it with your PIN. If it goes unanswered past its deadline, Shakti starts the normal SOS countdown, which you can still cancel.',
    status: 'in-development',
  },
  {
    icon: Bookmark,
    title: 'Saved places on the map',
    body: 'Your saved places show on the map. Tap one to start Walk With Me there, or share your ETA with your circle.',
    status: 'in-development',
  },
  {
    icon: PackageOpen,
    title: 'Offline safety pack',
    body: 'Save nearby police stations, hospitals and other help, at least 5 km around you, to the phone before the signal drops. It tells you when the pack is over 30 days old.',
    status: 'in-development',
  },
  {
    icon: AudioLines,
    title: 'Danger listener',
    body: 'Opt in, and the phone listens on the device for distress phrases and sounds like screaming or breaking glass. It only starts the countdown, which you can cancel.',
    status: 'in-development',
  },
];

/** The danger listener, stated with its limits. */
export const LISTENER_POINTS = [
  { title: 'Off until you turn it on.', body: 'It is opt-in and needs microphone permission. On Android 12 and later, the status bar shows when the microphone is in use.' },
  { title: 'Heard on the phone.', body: 'Small speech and sound models run on the device, only while the app is open or during Walk With Me. Audio is not streamed anywhere to be analysed.' },
  { title: 'It can only start the countdown.', body: 'A match opens the same five-second countdown with a large Cancel. It never skips straight to an alert.' },
] as const;

/** Safe Home, described quietly. No realistic journal content anywhere. */
export const SAFE_HOME_POINTS = [
  'Hidden by default and opened only with your PIN',
  'Locks again with the PIN, and is never reachable from the decoy PIN',
  'Entries encrypted on the phone (AES-256-GCM) and hash-chained, so changes show',
  'A quick-exit control, an offline safety plan and a rights guide',
  'A PDF export, only when you decide to share it',
] as const;

/** The sticky phone beside "How an SOS works": what the phone shows at each step. */
export const STORY_SCREENS = [
  { kicker: 'Trigger', title: 'Power key ×3', detail: 'or a shake, your phrase, a missed check-in' },
  { kicker: 'Countdown', title: '5', detail: 'Cancel is the biggest thing on screen' },
  { kicker: 'Saved', title: 'Incident saved', detail: 'On the phone, before any network request' },
  { kicker: 'Channels', title: 'Each on its own', detail: 'SMS handoff · cloud · audio · siren' },
  { kicker: 'Resolved', title: 'I’m safe', detail: 'Your PIN closes it; Shakti tries to tell your circle' },
] as const;
