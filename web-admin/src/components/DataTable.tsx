import type { ReactNode } from 'react';

export interface Column<T> {
  header: string;
  render: (row: T) => ReactNode;
}

export default function DataTable<T>({ columns, rows, onRowClick, footer }: {
  columns: Column<T>[];
  rows: T[];
  onRowClick?: (row: T) => void;
  footer?: string;
}) {
  return (
    <div className="table-wrap">
      <table>
        <thead>
          <tr>{columns.map((c) => <th key={c.header}>{c.header}</th>)}{onRowClick && <th aria-label="Open" />}</tr>
        </thead>
        <tbody>
          {rows.map((row, i) => (
            <tr key={i} className={onRowClick ? 'clickable' : undefined}
              onClick={onRowClick ? () => onRowClick(row) : undefined}>
              {columns.map((c) => <td key={c.header}>{c.render(row)}</td>)}
              {onRowClick && <td className="chevron">›</td>}
            </tr>
          ))}
        </tbody>
      </table>
      {footer && <p className="table-footer">{footer}</p>}
    </div>
  );
}
