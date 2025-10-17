# Guest Login Troubleshooting Guide

## Common Issues and Solutions

### 1. Firebase Anonymous Authentication Not Enabled
**Most Common Issue**: Anonymous authentication is not enabled in Firebase Console.

**Solution**:
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to **Authentication** → **Sign-in method**
4. Find **Anonymous** in the list
5. Click on **Anonymous** and toggle **Enable**
6. Click **Save**

### 2. Firebase Configuration Issues
**Issue**: Firebase not properly initialized or configured.

**Check**:
- Ensure `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) are properly added
- Verify Firebase is initialized in `main.dart`

### 3. Network/Permissions Issues
**Issue**: Network connectivity or app permissions.

**Check**:
- Ensure device has internet connectivity
- Check if Firebase rules allow anonymous users

### 4. Code Issues
**Issue**: Implementation errors in the guest login flow.

**Debug Steps**:
1. Add debug prints in AuthRepository.signInAnonymously()
2. Check AuthBloc state changes
3. Verify error handling in UI

## Debug Code Addition

Add this to AuthRepository.signInAnonymously() method for debugging:

```dart
Future<UserModel?> signInAnonymously() async {
  try {
    print('🔄 Starting anonymous sign in...');
    final credential = await _firebaseAuth.signInAnonymously();
    print('✅ Anonymous sign in successful: ${credential.user?.uid}');

    if (credential.user != null) {
      final user = UserModel(
        id: credential.user!.uid,
        email: null,
        name: 'Guest User',
        isGuest: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      print('🔄 Storing guest user data in Firestore...');
      await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .set(user.toFirestore());
      print('✅ Guest user data stored successfully');

      return user;
    }
    return null;
  } on FirebaseAuthException catch (e) {
    print('❌ Firebase Auth Error: ${e.code} - ${e.message}');
    throw _handleAuthException(e);
  } catch (e) {
    print('❌ Unexpected Error: $e');
    rethrow;
  }
}
```

## Testing Steps

1. Enable Anonymous Authentication in Firebase Console
2. Add debug code above
3. Run the app and try guest login
4. Check console output for error messages
5. Report the specific error message you see
