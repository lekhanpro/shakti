import type { Metadata, Viewport } from 'next';
import localFont from 'next/font/local';
import './globals.css';

// Google Sans Flex (SIL OFL 1.1, see app/fonts/GoogleSansFlex-OFL.txt) is vendored
// as one latin-subset variable woff2 with the wdth (75-125), wght (300-900) and
// ROND (0-100) axes, self-hosted by next/font/local: no runtime request, no
// build-time fetch, and font-src 'self' in the CSP still holds.
const googleSansFlex = localFont({
  src: [{ path: './fonts/google-sans-flex-latin-variable.woff2', weight: '300 900', style: 'normal' }],
  variable: '--font-gsf',
  display: 'swap',
  declarations: [{ prop: 'font-stretch', value: '75% 125%' }],
});

const SITE_URL = process.env.NEXT_PUBLIC_SITE_URL || 'http://localhost:3000';

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: 'Shakti: Your people. One signal away.',
    template: '%s | Shakti',
  },
  description:
    'Shakti is an Android personal safety network with local-first SOS, trusted-contact alerts, and a browser-based guardian tracker.',
  applicationName: 'Shakti',
  openGraph: {
    type: 'website',
    siteName: 'Shakti',
    locale: 'en_IN',
    title: 'Shakti: Your people. One signal away.',
    description:
      'Local-first SOS, trusted-contact alerts, and a browser-based guardian tracker.',
  },
  twitter: {
    card: 'summary_large_image',
    title: 'Shakti: Your people. One signal away.',
    description:
      'Local-first SOS, trusted-contact alerts, and a browser-based guardian tracker.',
  },
};

export const viewport: Viewport = {
  // Matches --color-night, so the browser chrome is the page's own ground.
  themeColor: '#0b0917',
  colorScheme: 'dark',
  width: 'device-width',
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={`${googleSansFlex.variable}`}>
      <body className="min-h-dvh antialiased">
        <a href="#main" className="skip-link">
          Skip to main content
        </a>
        {children}
      </body>
    </html>
  );
}
