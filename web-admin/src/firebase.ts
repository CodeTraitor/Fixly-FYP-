import { initializeApp } from 'firebase/app';
import { connectAuthEmulator, getAuth } from 'firebase/auth';
import { connectFirestoreEmulator, doc, getDoc, getFirestore } from 'firebase/firestore';
import type { Workspace } from './data';

// Fixly Firebase project fixly-691c0 (Spark / free plan only — never upgrade to Blaze).
// This web config is public by design; access is controlled by Firebase
// Authentication plus the Firestore security rules in ../../firebase/.
export const firebaseConfig = {
  apiKey: 'AIzaSyAGKjB0TKCoRs-cyqjqJKzQ1HFikjSqMNk',
  authDomain: 'fixly-691c0.firebaseapp.com',
  projectId: 'fixly-691c0',
  storageBucket: 'fixly-691c0.firebasestorage.app',
  messagingSenderId: '384918130352',
  appId: '1:384918130352:web:776add76f5338211ff3575',
  measurementId: 'G-L36P597SNP',
};

const app = initializeApp(firebaseConfig);

export const auth = getAuth(app);
export const db = getFirestore(app);

// Local development against the Firebase emulators (see ../../firebase/README.md):
//   firebase emulators:start --only auth,firestore   (from the repo root)
//   VITE_FIREBASE_EMULATORS=true npm run dev          (from web-admin/)
export const useEmulators = import.meta.env.VITE_FIREBASE_EMULATORS === 'true';

if (useEmulators) {
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  connectFirestoreEmulator(db, '127.0.0.1', 8080);
}

export type UserRole = 'admin' | 'officer' | 'employee' | 'citizen' | 'disabled';

/** Shape of a Firestore `users/{uid}` document, created by the administrator. */
export interface UserProfile {
  name?: string;
  email?: string;
  role?: UserRole | string;
  department?: string;
}

/** Read the signed-in user's profile document; null when it does not exist. */
export async function fetchUserProfile(uid: string): Promise<UserProfile | null> {
  const snapshot = await getDoc(doc(db, 'users', uid));
  return snapshot.exists() ? (snapshot.data() as UserProfile) : null;
}

/**
 * Dashboard workspace for a role, or null when the account has no dashboard
 * access (citizens use the mobile app; a missing profile has no role at all).
 */
export function workspaceForRole(role: UserProfile['role']): Workspace | null {
  if (role === 'admin') return 'admin';
  if (role === 'officer' || role === 'employee') return 'department';
  return null;
}
