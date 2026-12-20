function tone(status: string): string {
  const s = status.toLowerCase();
  if (/(inactive|category fallback)/.test(s)) return 'grey';
  if (/(auto-assigned|assigned to|verified|active|automatic|on duty|approved|covered)/.test(s)) return 'green';
  if (/(field assigned|assigned|in progress|invited)/.test(s)) return 'blue';
  if (/(submitted|reopened|awaiting|review needed|escalated|high|pending|open|no officer)/.test(s)) return 'amber';
  return 'grey';
}

export default function StatusPill({ status }: { status: string }) {
  return <span className={`pill pill-${tone(status)}`}>{status}</span>;
}
