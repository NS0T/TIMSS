import '../../domain/student_progress.dart';
import '../auth/student_repository.dart';
import '../guest/guest_results_store.dart';

/// Loads the student's real saved progress.
///
/// This is the single source every progress surface (home journey card,
/// dashboard achievements, celebration screen) reads from: registered
/// students from their saved attempts in the database (via the history
/// API, so progress survives logout and login on any device), and guests
/// from the attempts stored on this device only. Rewards are derived
/// from those saved attempts, never stored separately, so they stay in
/// sync with the saved exam results and cannot be granted twice.
typedef StudentProgressLoader = Future<StudentProgress> Function();

StudentProgressLoader defaultStudentProgressLoader({required bool isGuest}) {
  return () async {
    final history = isGuest
        ? await const GuestResultsStore().history()
        : await const StudentRepository().history();
    return StudentProgress.fromHistory(history);
  };
}
