import fs from 'node:fs';
import path from 'node:path';
import { cert, getApps, initializeApp, type App, type ServiceAccount } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, type Firestore } from 'firebase-admin/firestore';

interface AppletFirebaseConfig {
  projectId?: string;
  firestoreDatabaseId?: string;
}

function readAppletFirebaseConfig(): AppletFirebaseConfig {
  try {
    const configPath = path.resolve(process.cwd(), 'firebase-applet-config.json');
    if (!fs.existsSync(configPath)) return {};
    return JSON.parse(fs.readFileSync(configPath, 'utf8')) as AppletFirebaseConfig;
  } catch {
    return {};
  }
}

function parseServiceAccountFromEnv(): ServiceAccount | null {
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT_JSON?.trim();
  if (!raw) return null;
  try {
    const parsed = JSON.parse(raw) as ServiceAccount;
    if (!parsed || typeof parsed !== 'object') return null;
    return parsed;
  } catch {
    return null;
  }
}

/**
 * Returns an initialized Firebase Admin app strictly for verifying ID tokens
 * (requires no IAM role; works with projectId alone).
 */
function getOrCreateProjectApp(projectId: string, namePrefix: string): App {
  const existing = getApps().find((app) => app.options.projectId === projectId);
  if (existing) return existing;
  const safeName = `${namePrefix}-${projectId}`.replace(/[^a-zA-Z0-9_-]/g, '-');
  const named = getApps().find((app) => app.name === safeName);
  return named ?? initializeApp({ projectId }, safeName);
}

export function getAdminAuthApp(): App | null {
  const appletConfig = readAppletFirebaseConfig();
  const projectId = process.env.FIREBASE_PROJECT_ID?.trim() || appletConfig.projectId?.trim();
  if (!projectId) return null;
  return getOrCreateProjectApp(projectId, 'safepay-auth');
}

export async function verifyBearerIdToken(
  authorizationHeader: string | undefined,
): Promise<{ uid: string; email?: string } | null> {
  if (!authorizationHeader || !authorizationHeader.startsWith('Bearer ')) {
    return null;
  }
  const token = authorizationHeader.slice('Bearer '.length).trim();
  if (!token) return null;

  const app = getAdminAuthApp();
  if (!app) return null;

  try {
    const decoded = await getAuth(app).verifyIdToken(token);
    return { uid: decoded.uid, email: decoded.email };
  } catch {
    return null;
  }
}

/**
 * Lazily returns a Firebase Admin Firestore instance when external serverless credentials
 * (FIREBASE_SERVICE_ACCOUNT_JSON) are configured for deployment on Vercel/Node.
 * Always passes the explicit firestoreDatabaseId when present and non-default.
 */
export function getAdminDb(): Firestore | null {
  const serviceAccount = parseServiceAccountFromEnv();
  if (!serviceAccount) {
    return null;
  }

  const appletConfig = readAppletFirebaseConfig();
  const projectId =
    process.env.FIREBASE_PROJECT_ID?.trim() ||
    serviceAccount.projectId ||
    appletConfig.projectId?.trim();

  const app =
    (projectId
      ? getApps().find((candidate) => candidate.options.projectId === projectId)
      : undefined) ??
    initializeApp(
      {
        credential: cert(serviceAccount),
        ...(projectId ? { projectId } : {}),
      },
      projectId ? `safepay-db-${projectId}` : undefined,
    );

  // The non-default applet database id is only valid for the applet project.
  // When an explicit different project (for example venturelink-dev) is used,
  // fall back to that project's default Firestore database unless explicitly set.
  const explicitDatabaseId = process.env.FIRESTORE_DATABASE_ID?.trim();
  const appletDatabaseId = appletConfig.firestoreDatabaseId?.trim();
  const databaseId =
    explicitDatabaseId ||
    (projectId &&
    appletConfig.projectId &&
    projectId === appletConfig.projectId
      ? appletDatabaseId
      : undefined);

  if (databaseId && databaseId !== '(default)') {
    return getFirestore(app, databaseId);
  }
  return getFirestore(app);
}
