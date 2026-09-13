import fs from 'fs';
import admin from 'firebase-admin';
import dotenv from 'dotenv';

dotenv.config();

const credPath = process.env.GOOGLE_APPLICATION_CREDENTIALS || './serviceAccount.json';

let serviceAccount: admin.ServiceAccount;
try {
  serviceAccount = JSON.parse(fs.readFileSync(credPath, 'utf8'));
} catch (err) {
  console.error(`\n[firebase] Could not read the Admin service account at "${credPath}".`);
  console.error('  Firebase console -> Project settings -> Service accounts -> Generate new');
  console.error('  private key, then save it there (see .env / .env.example).\n');
  throw err;
}

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: process.env.FIREBASE_DB_URL,
});

export const db = admin.database();
export const auth = admin.auth();
export default admin;
