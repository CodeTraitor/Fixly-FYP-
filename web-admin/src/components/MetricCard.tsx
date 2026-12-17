import Icon from './Icon';

export default function MetricCard({ label, value, note, icon = 'report', strong = false }: {
  label: string; value: number | string; note: string; icon?: string; strong?: boolean;
}) {
  return (
    <section className={strong ? 'metric-card strong' : 'metric-card'}>
      <div className="metric-top">
        <span>{label}</span>
        <span className="metric-icon"><Icon name={icon} size={18} /></span>
      </div>
      <strong className="metric-value">{value}</strong>
      <p>{note}</p>
    </section>
  );
}
