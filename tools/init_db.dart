import 'package:bc_smart_things/firebase/init_firebase.dart' as firebase_init;

void main() async {
  print('Initializing Firebase data...');
  await firebase_init.initializeFirebaseData();
  print('Done!');
}
