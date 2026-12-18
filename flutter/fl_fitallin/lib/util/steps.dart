import 'package:permission_handler/permission_handler.dart';

bool isStepBasedName(String name) {
  final n = name.toLowerCase();
  return n.contains('corsa leggera') || n.contains('running') || n.contains('camminata') || n.contains('walk');
}

Future<bool> ensureActivityPermissionIfNeeded({required bool stepBased, required void Function(String) onDenied}) async {
  if (!stepBased) return true;
  final status = await Permission.activityRecognition.request();
  if (status != PermissionStatus.granted) {
    onDenied('Permesso negato: passi e distanze non verranno registrati');
    return false;
  }
  return true;
}