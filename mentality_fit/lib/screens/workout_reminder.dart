import 'package:material_ui/material_ui.dart';

import '../data/store.dart';

String saat(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}.${(minute % 60).toString().padLeft(2, '0')}';

/// Saati sorar, bildirimi açar. İzin verilmezse nereden açılacağını söyler.
Future<void> askWorkoutReminder(BuildContext context) async {
  final store = StoreScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final now = store.workoutReminder ?? 18 * 60;
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
    helpText: 'Antrenman saatin',
    confirmText: 'Kaydet',
    cancelText: 'Vazgeç',
  );
  if (t == null) return;
  final minute = t.hour * 60 + t.minute;
  final ok = await store.setWorkoutReminder(minute);
  messenger.showSnackBar(SnackBar(
      content: Text(ok
          ? 'Her gün ${saat(minute)} gibi hatırlatırım.'
          : 'Bildirim izni kapalı. Telefon ayarlarından MENTALITY FIT için aç.')));
}
