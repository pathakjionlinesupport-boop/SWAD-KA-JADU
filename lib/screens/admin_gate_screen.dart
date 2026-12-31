import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../theme/app_theme.dart';
import 'admin_local_security_screen.dart';

const Set<String> _approvedAdminEmails = {
  'swadkajaaduindia@gmail.com',
  'pathakjionlinesupport@gmail.com',
};

bool _isApprovedGoogleAdmin(User? user) {
  if (user == null || !user.emailVerified) return false;
  final email = user.email?.trim().toLowerCase();
  if (email == null || !_approvedAdminEmails.contains(email)) return false;
  return user.providerData.any((provider) => provider.providerId == 'google.com');
}

class AdminGateScreen extends StatefulWidget {
  AdminGateScreen({super.key});

  @override
  State<AdminGateScreen> createState() => _AdminGateScreenState();
}

class _AdminGateScreenState extends State<AdminGateScreen> {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _continueExistingSession();
    });
  }

  Future<void> _continueExistingSession() async {
    if (!mounted) return;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (_isApprovedGoogleAdmin(user)) {
        // Refresh verified Google claims before owner-side Firestore reads.
        await user!.getIdToken(true);
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AdminLocalSecurityScreen()),
        );
      }
    } on FirebaseException catch (error) {
      // Keep the gate usable in isolated widget tests or if Firebase
      // initialization is temporarily unavailable. Sign-in will show
      // a clear error instead of crashing the screen.
      debugPrint('Admin session restore unavailable: ' + error.code);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      // Clear the Google picker session so either approved Gmail can be chosen.
      // The Firebase session stays active until explicit admin logout.
      await _googleSignIn.signOut();
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'Google लॉगिन रद्द किया गया।';
          });
        }
        return;
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError('Google से सुरक्षित पहचान टोकन नहीं मिला।');
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: googleAuth.accessToken,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      await result.user?.reload();
      final verifiedUser = FirebaseAuth.instance.currentUser;

      if (!_isApprovedGoogleAdmin(verifiedUser)) {
        await FirebaseAuth.instance.signOut();
        await _googleSignIn.signOut();
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'यह Gmail एडमिन के लिए स्वीकृत नहीं है। केवल मालिक की दोनों Gmail से प्रवेश मिलेगा।';
          });
        }
        return;
      }

      // Refresh verified Google claims before owner-side Firestore reads.
      await verifiedUser!.getIdToken(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AdminLocalSecurityScreen()),
      );
    } on FirebaseAuthException catch (error) {
      debugPrint('Admin Google sign-in failed: ' + error.code + ' ' + (error.message ?? ''));
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Google सत्यापन पूरा नहीं हुआ। इंटरनेट और Google/Firebase सेटिंग जाँचकर फिर कोशिश करें।';
        });
      }
    } catch (error) {
      debugPrint('Admin Google sign-in error: ' + error.toString());
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Google से जुड़ने में समस्या आई। कृपया दोबारा कोशिश करें।';
        });
      }
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.adaptiveSurfaceColor,
    appBar: AppBar(title: Row(children: [BrandEmblem(size: 30), const SizedBox(width: 9), Expanded(child: Text('एडमिन Google सुरक्षा', maxLines: 1, overflow: TextOverflow.ellipsis))])),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user_rounded, size: 68, color: AppTheme.emerald),
              SizedBox(height: 18),
              Text(
                'मालिक की पहचान सत्यापित करें',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: AppTheme.adaptiveTextColor(AppTheme.forest)),
              ),
              SizedBox(height: 10),
              Text(
                'एडमिन पैनल केवल इन दो स्वीकृत Gmail खातों से खुलेगा।',
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                'swadkajaaduindia@gmail.com\npathakjionlinesupport@gmail.com',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.adaptiveTextColor(AppTheme.forest)),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _signInWithGoogle,
                  icon: _busy
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.login_rounded),
                  label: Text(_busy ? 'Google से जाँच हो रही है…' : 'Google से सुरक्षित प्रवेश करें'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
              ),
              if (_error != null) ...[
                SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Colors.red)),
              ],
              SizedBox(height: 18),
              Text(
                'सफल सत्यापन के बाद लॉगआउट बटन दबाने तक लॉगिन बना रहेगा।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.adaptiveTextColor(AppTheme.muted)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
