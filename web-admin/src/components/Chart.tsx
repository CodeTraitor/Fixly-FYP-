// Simple SVG line chart — no external chart library.
export default function Chart({ labels, primary, secondary }: {
  labels: string[]; primary: number[]; secondary?: number[];
}) {
  const w = 640, h = 240, padL = 36, padR = 12, padT = 14, padB = 30;
  // Small live counts get a finer scale; large series keep the original
  // round-to-20 axis. The floor of 5 also avoids dividing by zero when a
  // department has received no reports yet.
  const rawMax = Math.max(...primary, ...(secondary ?? []), 0);
  const max = rawMax <= 20
    ? Math.max(4, Math.ceil(rawMax / 4) * 4)
    : Math.ceil(rawMax / 20) * 20;
  const x = (i: number) => padL + (i * (w - padL - padR)) / (labels.length - 1);
  const y = (v: number) => padT + (1 - v / max) * (h - padT - padB);
  const line = (series: number[]) => series.map((v, i) => `${x(i)},${y(v)}`).join(' ');
  const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => Math.round(max * f));
  return (
    <svg className="chart" viewBox={`0 0 ${w} ${h}`} role="img" aria-label="Reports line chart">
      {ticks.map((t) => (
        <g key={t}>
          <line x1={padL} x2={w - padR} y1={y(t)} y2={y(t)} className="chart-grid" />
          <text x={padL - 8} y={y(t) + 4} textAnchor="end" className="chart-label">{t}</text>
        </g>
      ))}
      {secondary && <polyline points={line(secondary)} className="chart-line secondary" />}
      <polyline points={line(primary)} className="chart-line" />
      {primary.map((v, i) => <circle key={i} cx={x(i)} cy={y(v)} r="4" className="chart-dot" />)}
      {labels.map((label, i) => (
        <text key={label} x={x(i)} y={h - 8} textAnchor="middle" className="chart-label">{label}</text>
      ))}
    </svg>
  );
}
