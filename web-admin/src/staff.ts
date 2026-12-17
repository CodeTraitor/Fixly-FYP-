import { deleteApp, initializeApp } from 'firebase/app';
import {
  connectAuthEmulator, createUserWithEmailAndPassword, deleteUser,
  getAuth, signOut,
} from 'firebase/auth';
import {
  collection, deleteField, doc, onSnapshot, query, serverTimestamp,
  setDoc, updateDoc, where,
} from 'firebase/firestore';
import { db, firebaseConfig, useEmulators } from './firebase';

/** Departments a staff account can belong to (must match report routing). */
export const DEPARTMENTS = [
  'Roads Department',
  'Sanitation',
  'Street Lighting',
  'Water & Sewerage',
] as const;

export type StaffRole = 'admin' | 'officer' | 'employee' | 'disabled';

/** A staff account: Firestore `users/{uid}` with a staff/admin role. */
export interface StaffRecord {
  uid: string;
  name: string;
  email: string;
  role: StaffRole | string;
  department?: string;
}

export const ROLE_LABELS: Record<string, string> = {
  admin: 'System administrator',
  officer: 'Department officer',
  employee: 'Field employee',
  disabled: 'Disabled',
  citizen: 'Citizen',
};

/**
 * Live list of staff accounts (admin/officer/employee, plus disabled staff
 * so they can be re-enabled). Citizens are excluded. The Firestore rules
 * only let an admin list `users`, so this only works in the admin workspace.
 * Returns the unsubscribe function.
 */
export function subscribeStaff(
  onData: (staff: StaffRecord[]) => void,
  onError: (error: Error) => void,
): () => void {
  const staffQuery = query(
    collection(db, 'users'),
    where('role', 'in', ['admin', 'officer', 'employee', 'disabled']),
  );
  return onSnapshot(
    staffQuery,
    (snapshot) => {
      const staff = snapshot.docs.map((d) => {
        const data = d.data();
        return {
          uid: d.id,
          name: typeof data.name === 'string' ? data.name : '',
          email: typeof data.email === 'string' ? data.email : '',
          role: typeof data.role === 'string' ? data.role : '',
          department: typeof data.department === 'string' ? data.department : undefined,
        };
      });
      staff.sort((a, b) => (a.name || a.email).localeCompare(b.name || b.email));
      onData(staff);
    },
    (error) => onError(error),
  );
}

export interface NewStaffAccount {
  name: string;
  email: string;
  role: 'officer' | 'employee';
  department: string;
  /** Temporary password set by the admin; staff change it on first login. */
  password: string;
}

let secondaryCounter = 0;

/**
 * Create a staff account without signing the admin out.
 *
 * `createUserWithEmailAndPassword` signs in as the new user on whichever
 * Auth instance it is called on, so it runs on a throwaway secondary
 * Firebase app. The profile document is then written with the primary
 * `db` (the admin's session, which the rules allow), and the secondary
 * app is signed out and deleted. This works on the Spark plan — no
 * Cloud Functions / Admin SDK needed.
 */
export async function createStaffAccount(account: NewStaffAccount): Promise<string> {
  const name = account.name.trim();
  const email = account.email.trim().toLowerCase();
  secondaryCounter += 1;
  const secondaryApp = initializeApp(
    firebaseConfig,
    `fixly-staff-creation-${Date.now()}-${secondaryCounter}`,
  );
  const secondaryAuth = getAuth(secondaryApp);
  if (useEmulators) {
    connectAuthEmulator(secondaryAuth, 'http://127.0.0.1:9099', { disableWarnings: true });
  }
  try {
    const credential = await createUserWithEmailAndPassword(
      secondaryAuth, email, account.password,
    );
    const uid = credential.user.uid;
    try {
      await setDoc(doc(db, 'users', uid), {
        name,
        email,
        role: account.role,
        department: account.department,
        createdAt: serverTimestamp(),
      });
    } catch (profileError) {
      // Roll back the Auth user so a retry with the same email can succeed
      // instead of leaving an orphan login with no profile/role.
      await deleteUser(credential.user).catch(() => undefined);
      throw profileError;
    }
    return uid;
  } finally {
    await signOut(secondaryAuth).catch(() => undefined);
    await deleteApp(secondaryApp).catch(() => undefined);
  }
}

/**
 * Change a staff member's role/department. Setting role to 'disabled'
 * blocks dashboard/mobile access (sign-in rejects unknown roles) while
 * keeping the account listed so it can be re-enabled; the Firebase Auth
 * user itself cannot be deleted from the client.
 */
export async function updateStaffAccess(
  uid: string,
  role: StaffRole,
  department: string,
): Promise<void> {
  await updateDoc(doc(db, 'users', uid), {
    role,
    // Admins belong to no department; everyone else keeps theirs
    // (including disabled staff, so re-enabling restores their department).
    department: role === 'admin' ? deleteField() : department,
  });
}

/** Human-readable message for staff creation / edit failures. */
export function friendlyStaffError(error: unknown): string {
  const code = (error as { code?: string })?.code ?? '';
  switch (code) {
    case 'auth/email-already-in-use':
      return 'An account with this email already exists. Use a different email, or edit the existing staff member below.';
    case 'auth/invalid-email':
      return 'Enter a valid email address.';
    case 'auth/weak-password':
      return 'Temporary password is too weak — use at least 6 characters.';
    case 'auth/network-request-failed':
      return 'Network error. Check your connection and try again.';
    case 'auth/too-many-requests':
      return 'Too many attempts. Wait a few minutes and try again.';
    case 'permission-denied':
    case 'firestore/permission-denied':
      return 'Permission denied by Firestore rules. Make sure you are signed in as admin and the latest rules are published.';
    case 'not-found':
    case 'firestore/not-found':
      return 'That staff profile no longer exists. Refresh the staff list.';
    default:
      return 'Something went wrong. Please try again.';
  }
}
