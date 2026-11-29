import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_theme.dart';

class AuthController extends GetxController {
  final _auth = FirebaseAuth.instance;
  Rx<User?> user = Rx<User?>(null);
  RxBool isLoading = false.obs;

  @override
  void onInit() {
    user.bindStream(_auth.authStateChanges());
    super.onInit();
  }

  Future login(String email, String password) async {
    try {
      isLoading.value = true;
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      showMessage('Login Error', e.message ?? e.code);
    } catch (e) {
      showMessage('Error', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future register(String email, String password) async {
    try {
      isLoading.value = true;
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } on FirebaseAuthException catch (e) {
      showMessage('Register Error', e.message ?? e.code);
    } catch (e) {
      showMessage('Error', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  void logout() => _auth.signOut();
}
