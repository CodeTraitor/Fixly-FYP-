const paths: Record<string, string[]> = {
  home: ['M4 11 12 4l8 7', 'M6 10v9h12v-9'],
  report: ['M7 3h7l4 4v14H7z', 'M14 3v4h4', 'M10 12h5M10 16h5'],
  map: ['M9 4 3 6v14l6-2 6 2 6-2V4l-6 2-6-2z', 'M9 4v14M15 6v14'],
  people: ['M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z', 'M3 20c0-3 3-5 6-5s6 2 6 5', 'M16 5a3.5 3.5 0 0 1 0 7M18 15c2 .7 3 2.3 3 5'],
  shield: ['M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6z', 'M9 12l2 2 4-4'],
  grid: ['M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z'],
  bolt: ['M13 2 5 13h5l-1 9 8-11h-5z'],
  copy: ['M9 9h11v11H9z', 'M5 15H4V4h11v1'],
  chart: ['M4 20V10M10 20V4M16 20v-8M22 20H2'],
  clock: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z', 'M12 7v5l3 2'],
  alert: ['M12 4 2 20h20z', 'M12 10v5M12 18h.01'],
  search: ['M11 19a8 8 0 1 0 0-16 8 8 0 0 0 0 16z', 'M21 21l-4.3-4.3'],
  check: ['M4 12l5 5L20 6'],
  pin: ['M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11z', 'M12 13a3 3 0 1 0 0-6 3 3 0 0 0 0 6z'],
  road: ['M6 21 10 3M18 21 14 3M12 18v-3M12 11V8M12 5V3'],
};

export default function Icon({ name, size = 20 }: { name: string; size?: number }) {
  const d = paths[name] ?? paths.report;
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor"
      strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      {d.map((p, i) => <path key={i} d={p} />)}
    </svg>
  );
}

export function Brand({ light = false }: { light?: boolean }) {
  return (
    <span className={light ? 'brand brand-light' : 'brand'}>
      <span className="brand-mark"><Icon name="road" size={20} /></span>
      Fixly
    </span>
  );
}
