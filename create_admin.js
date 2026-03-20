const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

async function createAdmin() {
  try {
    let user;
    try {
      user = await admin.auth().createUser({
        email: 'admin@venturelink.com',
        password: 'Admin123!',
        displayName: 'Admin',
        emailVerified: true,
      });
      console.log('Auth user created:', user.uid);
    } catch (e) {
      if (e.code === 'auth/email-already-exists') {
        user = await admin.auth().getUserByEmail('admin@venturelink.com');
        console.log('Auth user already exists, proceeding to update document:', user.uid);
      } else {
        throw e;
      }
    }

    // Create Firestore document
    await admin.firestore().collection('users').doc(user.uid).set({
      uid: user.uid,
      email: 'admin@venturelink.com',
      displayName: 'Admin',
      role: 'admin',
      isVerified: true,
      photoUrl: null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
 // Admin login took me to investor account.
    console.log('Firestore document created');
    console.log('');
    console.log('=== ADMIN CREDENTIALS ===');
    console.log('Email:    admin@venturelink.com');
    console.log('Password: Admin123!');
    console.log('UID:      ' + user.uid);
    console.log('=========================');

    process.exit(0);
  } catch (error) {
    console.error('Error:', error.message);
    process.exit(1);
  }
}

createAdmin();
