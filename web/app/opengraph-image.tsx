import { ImageResponse } from 'next/og';

export const alt = 'Shakti: Your people. One signal away. Personal Safety Network.';
export const size = { width: 1200, height: 630 };
export const contentType = 'image/png';

export default function OpenGraphImage() {
  return new ImageResponse(
    (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
          padding: '72px 84px',
          // --color-deep to --color-night, the page's own ground.
          background: 'linear-gradient(160deg, #141128 0%, #0B0917 62%)',
          color: '#F5F2FD',
          fontFamily: 'sans-serif',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '20px' }}>
          <div
            style={{
              width: '64px',
              height: '64px',
              borderRadius: '32px',
              background: 'linear-gradient(135deg, #5E22C7 0%, #3B1590 100%)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <svg width="48" height="48" viewBox="0 0 256 256" fill="none">
              <path d="M153.88 31.41 A100 100 0 0 1 224.59 153.88 M198.71 198.71 A100 100 0 0 1 57.29 198.71 M31.41 153.88 A100 100 0 0 1 102.12 31.41" stroke="#FFFFFF" strokeWidth="16" strokeLinecap="round" />
              <path d="M116 28 A12 12 0 1 0 140 28 A12 12 0 1 0 116 28 Z M202.6 178 A12 12 0 1 0 226.6 178 A12 12 0 1 0 202.6 178 Z M29.4 178 A12 12 0 1 0 53.4 178 A12 12 0 1 0 29.4 178 Z" fill="#FFFFFF" />
              <path d="M134 48 C128 70 150 84 162 104 C176 128 172 166 150 182 C138 191 118 192 104 184 C84 172 80 146 90 124 C96 112 104 104 108 96 C110 108 116 116 122 120 C118 96 120 68 134 48 Z M130 122 C134 136 146 144 146 158 C146 168 138 174 128 174 C118 174 110 168 110 158 C110 146 122 140 130 122 Z" fill="#FFFFFF" fillRule="evenodd" />
            </svg>
          </div>
          <div style={{ fontSize: '40px', fontWeight: 700, letterSpacing: '-0.02em' }}>Shakti</div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column' }}>
          <div style={{ fontSize: '76px', fontWeight: 700, lineHeight: 1.08, letterSpacing: '-0.03em' }}>
            Your people.
          </div>
          {/* Second line in --ink-3, mirroring the page's own heading emphasis. */}
          <div style={{ fontSize: '76px', fontWeight: 700, lineHeight: 1.08, letterSpacing: '-0.03em', color: '#AAA2C8' }}>
            One signal away.
          </div>
          <div style={{ marginTop: '28px', fontSize: '30px', color: '#CCC5E3' }}>
            Personal Safety Network
          </div>
        </div>

        <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '24px', color: '#AAA2C8' }}>
          <div style={{ display: 'flex', gap: '28px' }}>
            <span>SMS-first</span>
            <span>Live tracker</span>
            <span>AI guardian</span>
          </div>
          <span>Android</span>
        </div>
      </div>
    ),
    size,
  );
}
