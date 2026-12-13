import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { english, arabic }

class AppLocaleStorage {
  static const _key = 'app_language';

  Future<AppLanguage> load() async {
    final value = (await SharedPreferences.getInstance()).getString(_key);
    return value == 'ar' ? AppLanguage.arabic : AppLanguage.english;
  }

  Future<void> save(AppLanguage language) async {
    await (await SharedPreferences.getInstance()).setString(
      _key,
      language == AppLanguage.arabic ? 'ar' : 'en',
    );
  }
}

class AppLocaleScope extends InheritedWidget {
  const AppLocaleScope({
    super.key,
    required this.language,
    required this.onLanguageChanged,
    required super.child,
  });
  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;
  bool get isArabic => language == AppLanguage.arabic;
  static AppLocaleScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLocaleScope>()!;
  @override
  bool updateShouldNotify(AppLocaleScope oldWidget) =>
      language != oldWidget.language;
}

extension AppTranslations on BuildContext {
  String tr(String key) =>
      _strings[key]?[AppLocaleScope.of(this).isArabic ? 1 : 0] ?? key;
}

String localized(BuildContext context, String english, String arabic) =>
    AppLocaleScope.of(context).isArabic ? arabic : english;

/// Localizes backend-provided exam titles when an Arabic translation exists.
/// Unknown titles intentionally fall back to the backend text.
String localizedExamTitle(BuildContext context, String title) {
  if (!AppLocaleScope.of(context).isArabic) return title;
  const titles = <String, String>{
    'Biology Question Bank': 'بنك أسئلة الأحياء',
    'Physics Question Bank': 'بنك أسئلة الفيزياء',
    'Earth Science Question Bank': 'بنك أسئلة علم الأرض',
    'Chemistry Question Bank': 'بنك أسئلة الكيمياء',
    'Numbers Question Bank': 'بنك أسئلة الأعداد',
    'Algebra Question Bank': 'بنك أسئلة الجبر',
    'Geometry & Measurement Question Bank': 'بنك أسئلة الهندسة والقياس',
    'Data & Probability Question Bank': 'بنك أسئلة البيانات والاحتمالات',
    'Grade 8 Full Exam': 'الامتحان الشامل للصف الثامن',
  };
  return titles[title] ?? title;
}

const _strings = <String, List<String>>{
  'settings': [
    'Settings',
    '\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a',
  ],
  'account': ['Account', '\u0627\u0644\u062d\u0633\u0627\u0628'],
  'home': ['Home', '\u0627\u0644\u0631\u0626\u064a\u0633\u064a\u0629'],
  'dashboard': [
    'Dashboard',
    '\u0644\u0648\u062d\u0629 \u0627\u0644\u062a\u062d\u0643\u0645',
  ],
  'history': ['History', '\u0627\u0644\u0633\u062c\u0644'],
  'language': ['Language', '\u0627\u0644\u0644\u063a\u0629'],
  'english': [
    'English',
    '\u0627\u0644\u0625\u0646\u062c\u0644\u064a\u0632\u064a\u0629',
  ],
  'arabic': ['Arabic', '\u0627\u0644\u0639\u0631\u0628\u064a\u0629'],
  'changePhoto': [
    'Change photo',
    '\u062a\u063a\u064a\u064a\u0631 \u0627\u0644\u0635\u0648\u0631\u0629',
  ],
  'name': ['Name', '\u0627\u0644\u0627\u0633\u0645'],
  'school': ['School', '\u0627\u0644\u0645\u062f\u0631\u0633\u0629'],
  'section': ['Section', '\u0627\u0644\u0634\u0639\u0628\u0629'],
  'phoneNumber': [
    'Phone number',
    '\u0631\u0642\u0645 \u0627\u0644\u0647\u0627\u062a\u0641',
  ],
  'email': [
    'Email',
    '\u0627\u0644\u0628\u0631\u064a\u062f \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a',
  ],
  'currentPassword': [
    'Current password',
    '\u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631 \u0627\u0644\u062d\u0627\u0644\u064a\u0629',
  ],
  'newPassword': [
    'New password',
    '\u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631 \u0627\u0644\u062c\u062f\u064a\u062f\u0629',
  ],
  'confirmNewPassword': [
    'Confirm new password',
    '\u062a\u0623\u0643\u064a\u062f \u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631 \u0627\u0644\u062c\u062f\u064a\u062f\u0629',
  ],
  'saveChanges': [
    'Save changes',
    '\u062d\u0641\u0638 \u0627\u0644\u062a\u063a\u064a\u064a\u0631\u0627\u062a',
  ],
  'logOut': [
    'Log out',
    '\u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062e\u0631\u0648\u062c',
  ],
  'theme': ['Theme', '\u0627\u0644\u0645\u0638\u0647\u0631'],
  'changePassword': [
    'Change password',
    '\u062a\u063a\u064a\u064a\u0631 \u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631',
  ],
  'editDetails': [
    'Edit details',
    '\u062a\u0639\u062f\u064a\u0644 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a',
  ],
  'cancel': ['Cancel', '\u0625\u0644\u063a\u0627\u0621'],
  'uploading': [
    'Uploading...',
    '\u062c\u0627\u0631\u064d \u0627\u0644\u0631\u0641\u0639...',
  ],
  'saving': [
    'Saving...',
    '\u062c\u0627\u0631\u064d \u0627\u0644\u062d\u0641\u0638...',
  ],
  'teacherNameLocked': [
    'Your name can’t be changed in the app. Ask someone with database access to change it.',
    '\u0644\u0627 \u064a\u0645\u0643\u0646 \u062a\u063a\u064a\u064a\u0631 \u0627\u0633\u0645\u0643 \u0645\u0646 \u0627\u0644\u062a\u0637\u0628\u064a\u0642. \u0627\u0637\u0644\u0628 \u0645\u0646 \u0634\u062e\u0635 \u0644\u062f\u064a\u0647 \u0635\u0644\u0627\u062d\u064a\u0629 \u0627\u0644\u0648\u0635\u0648\u0644 \u0625\u0644\u0649 \u0642\u0627\u0639\u062f\u0629 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a \u062a\u063a\u064a\u064a\u0631\u0647.',
  ],
  'selectLanguage': [
    'Select language',
    '\u0627\u062e\u062a\u0631 \u0627\u0644\u0644\u063a\u0629',
  ],
  'teacherName': [
    'Teacher name',
    '\u0627\u0633\u0645 \u0627\u0644\u0645\u0639\u0644\u0645',
  ],
  'allStudents': [
    'All students',
    '\u062c\u0645\u064a\u0639 \u0627\u0644\u0637\u0644\u0627\u0628',
  ],
  'examQuestions': [
    'Exam questions',
    '\u0623\u0633\u0626\u0644\u0629 \u0627\u0644\u0627\u0645\u062a\u062d\u0627\u0646',
  ],
  'studentSignIn': [
    'Student sign in',
    '\u062a\u0633\u062c\u064a\u0644 \u062f\u062e\u0648\u0644 \u0627\u0644\u0637\u0627\u0644\u0628',
  ],
  'teacherSignIn': [
    'Teacher sign in',
    '\u062a\u0633\u062c\u064a\u0644 \u062f\u062e\u0648\u0644 \u0627\u0644\u0645\u0639\u0644\u0645',
  ],
  'fullName': [
    'Full name (four parts)',
    '\u0627\u0644\u0627\u0633\u0645 \u0627\u0644\u0631\u0628\u0627\u0639\u064a',
  ],
  'password': [
    'Password',
    '\u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631',
  ],
  'createStudentAccount': [
    'Create student account',
    '\u0625\u0646\u0634\u0627\u0621 \u062d\u0633\u0627\u0628 \u0637\u0627\u0644\u0628',
  ],
  'signInTeacher': [
    'Sign in as teacher',
    '\u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644 \u0643\u0645\u0639\u0644\u0645',
  ],
  'grade': ['Grade', '\u0627\u0644\u0635\u0641'],
  'grade4': [
    'Grade 4',
    '\u0627\u0644\u0635\u0641 \u0627\u0644\u0631\u0627\u0628\u0639',
  ],
  'grade8': [
    'Grade 8',
    '\u0627\u0644\u0635\u0641 \u0627\u0644\u062b\u0627\u0645\u0646',
  ],
  'selectSchool': [
    'Select your school',
    '\u0627\u062e\u062a\u0631 \u0645\u062f\u0631\u0633\u062a\u0643',
  ],
  'selectSection': [
    'Select your section',
    '\u0627\u062e\u062a\u0631 \u0634\u0639\u0628\u062a\u0643',
  ],
  'signIn': [
    'Sign in',
    '\u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644',
  ],
  'signingIn': [
    'Signing in...',
    '\u062c\u0627\u0631\u064d \u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644...',
  ],
  'alreadyHaveAccount': [
    'Already have an account? Sign in',
    '\u0644\u062f\u064a\u0643 \u062d\u0633\u0627\u0628 \u0628\u0627\u0644\u0641\u0639\u0644\u061f \u0633\u062c\u0651\u0644 \u0627\u0644\u062f\u062e\u0648\u0644',
  ],
  'dontHaveAccount': [
    "Don't have an account? Sign up",
    '\u0644\u064a\u0633 \u0644\u062f\u064a\u0643 \u062d\u0633\u0627\u0628\u061f \u0623\u0646\u0634\u0626 \u062d\u0633\u0627\u0628\u064b\u0627',
  ],
  'enterFourPartName': [
    'Enter your four-part full name',
    '\u0623\u062f\u062e\u0644 \u0627\u0633\u0645\u0643 \u0627\u0644\u0631\u0628\u0627\u0639\u064a',
  ],
  'passwordRequired': [
    'Password is required',
    '\u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631 \u0645\u0637\u0644\u0648\u0628\u0629',
  ],
  'teacherSignInSubtitle': [
    'Sign in with your teacher account',
    '\u0633\u062c\u0651\u0644 \u0627\u0644\u062f\u062e\u0648\u0644 \u0628\u062d\u0633\u0627\u0628 \u0627\u0644\u0645\u0639\u0644\u0645',
  ],
  'enterEmail': [
    'Enter your email address',
    '\u0623\u062f\u062e\u0644 \u0628\u0631\u064a\u062f\u0643 \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a',
  ],
  'emailRequired': [
    'Email address is required',
    '\u0627\u0644\u0628\u0631\u064a\u062f \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a \u0645\u0637\u0644\u0648\u0628',
  ],
  'validEmail': [
    'Enter a valid email address',
    '\u0623\u062f\u062e\u0644 \u0628\u0631\u064a\u062f\u064b\u0627 \u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a\u064b\u0627 \u0635\u062d\u064a\u062d\u064b\u0627',
  ],
  'enterPassword': [
    'Enter your password',
    '\u0623\u062f\u062e\u0644 \u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631',
  ],
  'teacherAccountNote': [
    'Teacher accounts can only be created by the school.',
    '\u062d\u0633\u0627\u0628\u0627\u062a \u0627\u0644\u0645\u0639\u0644\u0645\u064a\u0646 \u064a\u0646\u0634\u0626\u0647\u0627 \u0627\u0644\u0645\u062f\u0631\u0633\u0629 \u0641\u0642\u0637.',
  ],
  'showCountdown': [
    'Show countdown during exams',
    '\u0625\u0638\u0647\u0627\u0631 \u0627\u0644\u0639\u062f \u0627\u0644\u062a\u0646\u0627\u0632\u0644\u064a \u0623\u062b\u0646\u0627\u0621 \u0627\u0644\u0627\u0645\u062a\u062d\u0627\u0646\u0627\u062a',
  ],
  'notifications': [
    'Get notifications',
    '\u062a\u0644\u0642\u064a \u0627\u0644\u0625\u0634\u0639\u0627\u0631\u0627\u062a',
  ],
  'createStudentSubtitle': [
    'Create your student account to continue',
    'أنشئ حساب الطالب للمتابعة',
  ],
  'fullNameHint': ['Enter your full name in Arabic', 'أدخل اسمك الرباعي'],
  'fullNameHelper': [
    'Use Arabic letters only. Enter four name parts.',
    'استخدم الحروف العربية فقط وأدخل أربعة أسماء.',
  ],
  'studentNameRequired': ['Student name is required', 'اسم الطالب مطلوب'],
  'nameArabicOnly': [
    'Write the name in Arabic only',
    'اكتب الاسم بالحروف العربية فقط',
  ],
  'enterFourNameParts': [
    'Enter exactly four name parts',
    'أدخل أربعة أسماء بالضبط',
  ],
  'passwordMinLength': ['Use at least 8 characters', 'استخدم 8 أحرف على الأقل'],
  'showPassword': ['Show password', 'إظهار كلمة المرور'],
  'hidePassword': ['Hide password', 'إخفاء كلمة المرور'],
  'creatingAccount': ['Creating account…', 'جارٍ إنشاء الحساب…'],
  'profileSavedOnDevice': [
    'Your profile will be saved on this device.',
    'سيتم حفظ ملفك الشخصي على هذا الجهاز.',
  ],
};
