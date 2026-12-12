'use client';

import { DoorOpen } from 'lucide-react';

const EXIT_URL = 'https://www.google.com/search?q=weather';

/**
 * Leaves the page for a neutral one. With script, it replaces the current
 * history entry, so Back does not return here; without script it is a plain
 * link. A last line of help, not a substitute for clearing history.
 */
export function QuickExit() {
  return (
    <a
      className="sh-exit"
      href={EXIT_URL}
      rel="noreferrer"
      onClick={(event) => {
        event.preventDefault();
        window.location.replace(EXIT_URL);
      }}
    >
      leave this page <DoorOpen size={14} aria-hidden="true" />
    </a>
  );
}
