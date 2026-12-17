import { useState } from 'react';
import { signOut } from 'firebase/auth';
import type { Navigate, Route } from '../data';
import { auth } from '../firebase';
import type { UserProfile } from '../firebase';
import Icon, { Brand } from './Icon';

const roleLabels: Record<string, string> = {
  admin: 'System administrator',
  officer: 'Department officer',
  employee: 'Field employee',
};

function initials(name: string): string {
  return name.split(/\s+/).filter(Boolean).slice(0, 2)
    .map((part) => part[0].toUpperCase()).join('') || '?';
}

interface NavItem { page: string; label: string; icon: string; match?: string[] }

const departmentNav: NavItem[] = [
  { page: 'overview', label: 'Overview', icon: 'home' },
  { page: 'reports', label: 'Reports', icon: 'report', match: ['reports', 'report-details', 'assignment'] },
  { page: 'map', label: 'Maintenance map', icon: 'map' },
  { page: 'employees', label: 'Field employees', icon: 'people' },
  { page: 'verification', label: 'Repair verification', icon: 'shield', match: ['verification', 'verify-repair'] },
];

const adminNav: NavItem[] = [
  { page: 'overview', label: 'Overview', icon: 'home' },
  { page: 'departments', label: 'Departments', icon: 'grid' },
  { page: 'staff', label: 'Staff & access', icon: 'people', match: ['staff', 'edit-access'] },
  { page: 'routing', label: 'Locality routing', icon: 'map' },
  { page: 'ai-review', label: 'AI review', icon: 'bolt', match: ['ai-review', 'review-first', 'review-second'] },
  { page: 'merges', label: 'Merge history', icon: 'copy', match: ['merges', 'merge-details'] },
  { page: 'complaints', label: 'Complaints', icon: 'report', match: ['complaints', 'escalation'] },
  { page: 'analytics', label: 'Analytics', icon: 'chart' },
  { page: 'audit', label: 'Audit log', icon: 'clock' },
];

export default function Sidebar({ route, navigate, profile, onSignOut }: {
  route: Route; navigate: Navigate; profile: UserProfile; onSignOut: () => void;
}) {
  const [signingOut, setSigningOut] = useState(false);
  const isDept = route.workspace === 'department';
  const nav = isDept ? departmentNav : adminNav;
  const displayName = profile.name || profile.email || 'Fixly user';
  return (
    <aside className="sidebar">
      <Brand light />
      <div className="sidebar-workspace">
        <strong>{isDept ? (profile.department || 'Department workspace') : 'System administration'}</strong>
        <span>{isDept ? 'Department workspace' : 'Fixly administration'}</span>
      </div>
      <nav>
        {nav.map((item) => {
          const active = (item.match ?? [item.page]).includes(route.page);
          return (
            <button key={item.page} className={active ? 'nav-item active' : 'nav-item'}
              onClick={() => navigate({ workspace: route.workspace, page: item.page })}>
              <Icon name={item.icon} size={19} /> {item.label}
            </button>
          );
        })}
      </nav>
      <div className="sidebar-footer">
        <div className="sidebar-user">
          <span className="avatar">{initials(displayName)}</span>
          <span>
            <strong>{displayName}</strong>
            <small>{roleLabels[profile.role ?? ''] ?? profile.role ?? ''}</small>
          </span>
        </div>
        <button className="sign-out" disabled={signingOut} onClick={async () => {
          setSigningOut(true);
          try {
            await signOut(auth);
          } finally {
            // App's onAuthStateChanged listener also returns to sign-in.
            onSignOut();
          }
        }}>{signingOut ? 'Signing out…' : 'Sign out'}</button>
      </div>
    </aside>
  );
}
