import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/preferences.dart';

/// The four languages shipped by the original app.
enum AppLanguage { en, fr, ar, zh }

extension AppLanguageX on AppLanguage {
  String get code => name;

  Locale get locale => switch (this) {
    AppLanguage.en => const Locale('en'),
    AppLanguage.fr => const Locale('fr'),
    AppLanguage.ar => const Locale('ar'),
    AppLanguage.zh => const Locale('zh'),
  };

  /// Locale name used for month/day labels (Latin digits in Arabic, like the
  /// original `ar-u-nu-latn`).
  String get labelLocale => switch (this) {
    AppLanguage.en => 'en_US',
    AppLanguage.fr => 'fr_FR',
    AppLanguage.ar => 'ar',
    AppLanguage.zh => 'zh_TW',
  };

  bool get isRtl => this == AppLanguage.ar;

  static AppLanguage? fromCode(String code) {
    final normalized = code.toLowerCase().split('_').first;
    for (final value in AppLanguage.values) {
      if (value.name == normalized) return value;
    }
    return null;
  }
}

/// Original `salaryLang` value. `auto` removes the key and follows the device.
const languageAuto = 'auto';

final languageChoiceProvider =
    NotifierProvider<LanguageChoiceController, String>(
      LanguageChoiceController.new,
    );

/// Persists the original `salaryLang` key: `auto` / `en` / `fr` / `ar` / `zh`.
/// Keeping the raw choice separate from the resolved locale makes the
/// "Auto (phone language)" option selectable before login as in the original.
class LanguageChoiceController extends Notifier<String> {
  late final SharedPreferences _prefs;

  @override
  String build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    return _prefs.getString('salaryLang') ?? languageAuto;
  }

  void set(String code) {
    if (code == languageAuto) {
      _prefs.remove('salaryLang');
    } else {
      _prefs.setString('salaryLang', code);
    }
    state = code;
  }
}

/// Resolved display language used by the app, strings and date labels.
final localeProvider = Provider<AppLanguage>((ref) {
  final choice = ref.watch(languageChoiceProvider);
  if (choice != languageAuto) {
    final selected = AppLanguageX.fromCode(choice);
    if (selected != null) return selected;
  }
  return _deviceLanguage();
});

AppLanguage _deviceLanguage() {
  final code = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  return AppLanguageX.fromCode(code) ?? AppLanguage.en;
}

final stringsProvider = Provider<Strings>((ref) {
  return Strings(ref.watch(localeProvider));
});

/// Mirrors the original `t(key, vars)`: keys are the English source strings
/// and unknown keys fall back to the key itself.
class Strings {
  const Strings(this.language);

  final AppLanguage language;

  String t(String key, [Map<String, String>? vars]) {
    var text = switch (language) {
      AppLanguage.en => key,
      AppLanguage.fr => _fr[key] ?? key,
      AppLanguage.ar => _ar[key] ?? key,
      AppLanguage.zh => _zh[key] ?? key,
    };
    if (vars != null) {
      for (final entry in vars.entries) {
        text = text.replaceAll('{${entry.key}}', entry.value);
      }
    }
    return text;
  }
}

const _fr = <String, String>{
  'Salary': 'Salaire',
  'Overview': 'Aperçu',
  'Calendar': 'Calendrier',
  'Breakdown': 'Détail',
  'Year': 'Année',
  'Settings': 'Réglages',
  'Log out': 'Se déconnecter',
  'Theme': 'Thème',
  'Previous period': 'Période précédente',
  'Next period': 'Période suivante',
  'Today': 'Aujourd’hui',
  'Estimated take-home': 'Net estimé à percevoir',
  'Approximate': 'Approximatif',
  'Includes extra pay': 'Primes et heures sup. incluses',
  'Base pay only': 'Salaire de base seul',
  'Pay mix': 'Répartition de la paie',
  'Last 6 pay periods': '6 dernières périodes de paie',
  'Annual leave': 'Congés annuels',
  'Performance bonus this period': 'Prime de performance de cette période',
  'Base (incl. meal)': 'Base (repas inclus)',
  'Overtime + holiday': 'Heures sup. + jours fériés',
  'Leave deduction': 'Retenue pour congés',
  'Insurance': 'Assurance',
  'Performance bonus': 'Prime de performance',
  'Quick add': 'Ajout rapide',
  'Day type': 'Type de journée',
  'Hours': 'Heures',
  'Add': 'Ajouter',
  'Nothing logged in this period yet': 'Rien d’enregistré sur cette période',
  'Tap below to add overtime, leave or a holiday.': 'Touchez ci-dessous pour ajouter des heures sup., un congé ou un jour férié.',
  'Open calendar': 'Ouvrir le calendrier',
  'vs previous period: {d}': 'vs période précédente : {d}',
  'vs previous period': 'vs période précédente',
  'Leave is counted in hours: 8 = a full day.':
      'Les congés se comptent en heures : 8 = une journée entière.',
  '{a} of {q} used, {l} left. Sick: {s}, personal: {p}.':
      '{a} utilisés sur {q}, {l} restants. Maladie : {s}, personnel : {p}.',
  '{d}d': '{d} j',
  '{h}h': '{h} h',
  'Normal work': 'Travail normal',
  'Weekday overtime': 'Heures sup. en semaine',
  'Saturday / rest-day work': 'Travail le samedi / jour de repos',
  'Work on national holiday': 'Travail un jour férié',
  'Annual leave (特休)': 'Congé annuel (特休)',
  'Sick leave (病假)': 'Congé maladie (病假)',
  'Personal leave (事假)': 'Congé personnel (事假)',
  'National holiday (paid)': 'Jour férié (payé)',
  'Day off': 'Jour de repos',
  'Saved {k}': '{k} enregistré',
  'Bonus updated': 'Prime mise à jour',
  'Select a day': 'Choisissez un jour',
  'Tap a day to mark overtime, rest-day work, leave or a holiday.': 'Touchez un jour pour indiquer des heures sup., un jour de repos travaillé, un congé ou un jour férié.',
  'Save day': 'Enregistrer',
  'Clear': 'Effacer',
  'Close': 'Fermer',
  'Leave (optional)': 'Congé (facultatif)',
  'No leave': 'Aucun congé',
  'Leave can be added to a normal day or a weekday overtime day.': 'Un congé peut être ajouté à une journée normale ou à une journée avec heures supplémentaires en semaine.',
  'Full day': 'Journée',
  'Hours (8 = full day)': 'Heures (8 = journée entière)',
  'Day cleared': 'Jour effacé',
  'Pay period (26th to 25th)': 'Période de paie (26 au 25)',
  'Summary': 'Résumé',
  'Allowance': 'Indemnités',
  'Income tax': 'Impôt sur le revenu',
  'Other deduction': 'Autre retenue',
  'Overtime': 'Heures sup.',
  'Holiday work': 'Travail férié',
  'Check against your payslip': 'Vérifier avec votre fiche de paie',
  'Amount you actually received (NT\$)': 'Montant réellement reçu (NT\$)',
  'Matches the estimate': 'Correspond à l’estimation',
  'Payslip is {d} higher than the estimate':
      'La fiche de paie est supérieure de {d} à l’estimation',
  'Payslip is {d} lower than the estimate':
      'La fiche de paie est inférieure de {d} à l’estimation',
  'Extra items this period': 'Éléments supplémentaires de la période',
  'Add allowances or deductions that are not in the settings. Use a minus sign for deductions.': 'Ajoutez des indemnités ou retenues absentes des réglages. Utilisez un signe moins pour une retenue.',
  'Name': 'Nom',
  'Amount': 'Montant',
  'Remove': 'Supprimer',
  'Saved.': 'Enregistré.',
  'How this period is calculated': 'Comment cette période est calculée',
  'No overtime or leave in this pay period.':
      'Aucune heure sup. ni congé sur cette période.',
  'Hourly rate = monthly salary ÷ days in the month the work was done ÷ 8: NT\$ {a} in a 30-day month, NT\$ {b} in a 31-day month.': 'Taux horaire = salaire mensuel ÷ jours du mois où le travail a été fait ÷ 8 : NT\$ {a} pour un mois de 30 jours, NT\$ {b} pour un mois de 31 jours.',
  'Rules used': 'Règles appliquées',
  'Weekday overtime: first 2h ×1.34, next 2h ×1.67, beyond 4h ×2.67.': 'Heures sup. en semaine : 2 premières h ×1,34, 2 suivantes ×1,67, au-delà de 4 h ×2,67.',
  'Rest-day work: first 2h ×1.34, hours 3 to 8 ×1.67, beyond 8h ×2.67.': 'Jour de repos travaillé : 2 premières h ×1,34, de la 3e à la 8e h ×1,67, au-delà de 8 h ×2,67.',
  'Holiday work: one extra day’s wage plus overtime beyond 8h.': 'Travail un jour férié : une journée de salaire en plus, plus les heures sup. au-delà de 8 h.',
  'Personal leave deducts salary ÷ 30; sick leave deducts half a day (check against your slip).': 'Le congé personnel retire salaire ÷ 30 ; le congé maladie retire une demi-journée (à vérifier avec votre fiche de paie).',
  'Leave is counted by the hour: 1 hour = salary ÷ 30 ÷ 8 (sick leave half of that, annual leave no deduction).': 'Les congés se comptent à l’heure : 1 heure = salaire ÷ 30 ÷ 8 (moitié pour la maladie, rien pour le congé annuel).',
  'Each pay period runs from the 26th to the 25th. Income tax is not included, so totals are estimates.': 'Chaque période de paie va du 26 au 25. L’impôt sur le revenu n’est pas inclus : les totaux sont des estimations.',
  'Take-home per month': 'Net par mois',
  'Overtime and holiday pay per month': 'Heures sup. et jours fériés par mois',
  'Total take-home': 'Net total',
  'Average per month': 'Moyenne par mois',
  'Total extra pay': 'Total heures sup. et jours fériés',
  'Total bonus': 'Total des primes',
  'Previous year': 'Année précédente',
  'Next year': 'Année suivante',
  'Language': 'Langue',
  'Auto (device language)': 'Auto (langue de l’appareil)',
  'Auto (phone language)': 'Auto (langue du téléphone)',
  'Monthly salary incl. meal (NT\$)': 'Salaire mensuel repas inclus (NT\$)',
  'Insurance per month (NT\$)': 'Assurance par mois (NT\$)',
  'Annual leave per year (days)': 'Congés annuels par an (jours)',
  'Allowance per month (NT\$)': 'Indemnités par mois (NT\$)',
  'Income tax withheld per month (NT\$)': 'Impôt retenu par mois (NT\$)',
  'Other fixed deduction per month (NT\$)':
      'Autre retenue fixe par mois (NT\$)',
  'The app does not calculate tax. Enter the amount shown on your payslip.': 'L’app ne calcule pas l’impôt. Saisissez le montant de votre fiche de paie.',
  'Your data is saved on this device. Cloud sync can be connected in a later step.': 'Vos données sont enregistrées sur cet appareil. La synchronisation cloud pourra être ajoutée plus tard.',
  'Appearance': 'Apparence',
  'Accent color': 'Couleur d’accent',
  'Auto': 'Auto',
  'Light': 'Clair',
  'Dark': 'Sombre',
  'Backup': 'Sauvegarde',
  'Save a copy of your days, bonuses and settings, or restore it on a new phone.': 'Enregistrez une copie de vos jours, primes et réglages, ou restaurez-la sur un nouveau téléphone.',
  'Download backup (.json)': 'Télécharger la sauvegarde (.json)',
  'Restore from backup': 'Restaurer une sauvegarde',
  'Replace all current data with this backup?':
      'Remplacer toutes les données actuelles par cette sauvegarde ?',
  'Backup restored.': 'Sauvegarde restaurée.',
  'This file is not a valid backup.':
      'Ce fichier n’est pas une sauvegarde valide.',
  'Export to Excel': 'Exporter vers Excel',
  'One sheet per month plus a Summary sheet.':
      'Une feuille par mois plus une feuille Résumé.',
  'Download Excel (.xlsx)': 'Télécharger Excel (.xlsx)',
  'Excel library did not load. Check your connection.':
      'La bibliothèque Excel ne s’est pas chargée. Vérifiez votre connexion.',
  'Download cancelled.': 'Téléchargement annulé.',
  'Download failed on this browser.':
      'Échec du téléchargement sur ce navigateur.',
  'Settings saved': 'Réglages enregistrés',
  'Data': 'Données',
  'Reset all data': 'Réinitialiser toutes les données',
  'This removes all saved salary data from this device.': 'Cela supprime toutes les données de salaire enregistrées sur cet appareil.',
  'All data reset.': 'Toutes les données ont été réinitialisées.',
  'Pay': 'Paie',
  'Date': 'Date',
  'Weekday': 'Jour',
  'Type': 'Type',
  'Hourly rate': 'Taux horaire',
  'Amount added': 'Montant ajouté',
  'Amount deducted': 'Montant déduit',
  'Calculation': 'Calcul',
  'Month totals': 'Totaux du mois',
  'Annual leave used (h)': 'Congés annuels utilisés (h)',
  'Sick leave (h)': 'Congé maladie (h)',
  'Personal leave (h)': 'Congé personnel (h)',
  'Welcome back': 'Bon retour',
  'Log in to open your salary calendar.':
      'Connectez-vous pour ouvrir votre calendrier de salaire.',
  'Create your account': 'Créez votre compte',
  'Set your login once. It is used to recover your password.': 'Définissez votre identifiant une fois. Il sert à récupérer votre mot de passe.',
  'Reset your password': 'Réinitialiser le mot de passe',
  'Enter the email address you signed up with.':
      'Saisissez l’adresse e-mail utilisée lors de l’inscription.',
  'Email address': 'Adresse e-mail',
  'Password': 'Mot de passe',
  'Confirm password': 'Confirmer le mot de passe',
  'New password': 'Nouveau mot de passe',
  'Confirm new password': 'Confirmer le nouveau mot de passe',
  'Show': 'Afficher',
  'Hide': 'Masquer',
  'Keep me signed in on this phone': 'Rester connecté sur ce téléphone',
  'Leave this off on a shared or public device.':
      'Ne cochez pas cette case sur un appareil partagé ou public.',
  'Forgot password?': 'Mot de passe oublié ?',
  'Already have an account?': 'Déjà un compte ?',
  'Create account': 'Créer un compte',
  'Log in': 'Se connecter',
  'Sign up': 'S’inscrire',
  'Send reset link': 'Envoyer le lien de réinitialisation',
  'Back to log in': 'Retour à la connexion',
  'Password needs at least 6 characters.':
      'Le mot de passe doit contenir au moins 6 caractères.',
  'Passwords do not match.': 'Les mots de passe ne correspondent pas.',
  'Enter your name.': 'Saisissez votre nom.',
  'Enter a valid email address.': 'Saisissez une adresse e-mail valide.',
  'Wrong email or password.': 'Adresse e-mail ou mot de passe incorrect.',
  'Please confirm your email first. Check your inbox.':
      'Confirmez d’abord votre e-mail. Consultez votre boîte de réception.',
  'Too many attempts. Wait a few minutes and try again.':
      'Trop de tentatives. Attendez quelques minutes puis réessayez.',
  'No internet connection. Try again when you are online.':
      'Pas de connexion internet. Réessayez une fois en ligne.',
  'Account created. Check your email to confirm it, then log in.':
      'Compte créé. Confirmez votre e-mail, puis connectez-vous.',
  'If this email has an account, a reset link has been sent. Open it on this phone.': 'Si cette adresse possède un compte, un lien de réinitialisation a été envoyé. Ouvrez-le sur ce téléphone.',
  'Something went wrong. Try again.': 'Une erreur est survenue. Réessayez.',
  'Try again': 'Réessayer',
  'Your salary data is still loading or could not be read. Try again in a moment.': 'Vos données de salaire sont encore en cours de chargement ou n’ont pas pu être lues. Réessayez dans un instant.',
  'Choose a new password': 'Choisissez un nouveau mot de passe',
  'Pick a new password for your account.':
      'Choisissez un nouveau mot de passe pour votre compte.',
  'Save password': 'Enregistrer le mot de passe',
  'Password changed.': 'Mot de passe modifié.',
  'Loading your data. Please wait.':
      'Chargement de vos données. Veuillez patienter.',
  'Offline. Showing the copy saved on this phone.':
      'Hors ligne. Affichage de la copie enregistrée sur ce téléphone.',
  'No internet. Connect to load your salary data.':
      'Pas d’internet. Connectez-vous pour charger vos données de salaire.',
  'No internet. Your change is kept on this phone and will upload when you are back online.': 'Pas d’internet. Votre modification est conservée sur ce téléphone et sera envoyée au retour de la connexion.',
  'No internet. Change not saved yet.':
      'Pas d’internet. Modification pas encore enregistrée.',
  'Saved online': 'Enregistré en ligne',
  'Not saved. Check your internet connection.':
      'Non enregistré. Vérifiez votre connexion internet.',
  'No internet. Changes are kept until you are back online.': 'Pas d’internet. Les modifications sont conservées jusqu’au retour de la connexion.',
  'Your salary data was also changed on another phone.':
      'Vos données de salaire ont aussi été modifiées sur un autre téléphone.',
  "OK = keep THIS phone's data and replace the cloud copy.\n\nCancel = use the cloud copy and discard this phone's unsaved changes.": 'OK = conserver LES données de CE téléphone et remplacer la copie cloud.\n\nAnnuler = utiliser la copie cloud et ignorer les modifications non enregistrées de ce téléphone.',
  'Keep this phone': 'Garder ce téléphone',
  'Use cloud copy': 'Utiliser la copie cloud',
  'Conflict not resolved. Your local changes are safe on this phone.': 'Conflit non résolu. Vos modifications locales sont conservées sur ce téléphone.',
  'Changes could not be saved on this device. Check browser storage settings.': 'Les modifications n’ont pas pu être enregistrées sur cet appareil. Vérifiez les paramètres de stockage du navigateur.',
  'Cloud sync could not start. Your data stays on this device; reload to try again.': 'La synchronisation cloud n’a pas pu démarrer. Vos données restent sur cet appareil ; rechargez pour réessayer.',
  'Annual overview': 'Vue annuelle',
  'Some changes are not saved online yet. Log out anyway? They will be lost.': 'Certaines modifications ne sont pas encore enregistrées en ligne. Déconnecter quand même ? Elles seront perdues.',
  'Cancel': 'Annuler',
  'Account': 'Compte',
  'Signed in as': 'Connecté en tant que',
  'Change password': 'Changer le mot de passe',
  'Current password': 'Mot de passe actuel',
  'Current password is wrong.': 'Le mot de passe actuel est incorrect.',
  'Please log in again.': 'Veuillez vous reconnecter.',
  'This phone stays signed in and keeps a copy of your data for offline use.': 'Ce téléphone reste connecté et garde une copie de vos données pour une utilisation hors ligne.',
  'You will be signed out when you close the app.':
      'Vous serez déconnecté à la fermeture de l’application.',
  'Cloud sync is not available in this build.':
      'La synchronisation cloud n’est pas disponible dans cette version.',
  'Your data is saved on this device and synced with your account when you are signed in.': 'Vos données sont enregistrées sur cet appareil et synchronisées avec votre compte lorsque vous êtes connecté.',
  'Your salary data is saved to your account, so it is safe if you change phones.': 'Vos données de salaire sont enregistrées dans votre compte, donc elles sont conservées si vous changez de téléphone.',
  'Enter the email you signed up with. We will send a reset link.': 'Saisissez l’e-mail utilisé lors de l’inscription. Nous enverrons un lien de réinitialisation.',
  'Insurance is LI 1,145 + NHI 710 + pension 1,374 from your slip. Your data is saved online in your account and syncs across your devices.': 'L’assurance = LI 1 145 + NHI 710 + retraite 1 374 d’après votre fiche de paie. Vos données sont enregistrées en ligne dans votre compte et synchronisées entre vos appareils.',
  'Collapse': 'Réduire',
  'Expand': 'Développer',
};

const _ar = <String, String>{
  'Salary': 'الراتب',
  'Overview': 'نظرة عامة',
  'Calendar': 'التقويم',
  'Breakdown': 'التفاصيل',
  'Year': 'السنة',
  'Settings': 'الإعدادات',
  'Log out': 'تسجيل الخروج',
  'Theme': 'المظهر',
  'Previous period': 'الفترة السابقة',
  'Next period': 'الفترة التالية',
  'Today': 'اليوم',
  'Estimated take-home': 'صافي الراتب التقديري',
  'Approximate': 'تقريبي',
  'Includes extra pay': 'يشمل الأجر الإضافي',
  'Base pay only': 'الراتب الأساسي فقط',
  'Pay mix': 'توزيع الراتب',
  'Last 6 pay periods': 'آخر 6 فترات رواتب',
  'Annual leave': 'الإجازة السنوية',
  'Performance bonus this period': 'مكافأة الأداء لهذه الفترة',
  'Base (incl. meal)': 'الأساسي (شامل الوجبات)',
  'Overtime + holiday': 'العمل الإضافي + العطل',
  'Leave deduction': 'خصم الإجازات',
  'Insurance': 'التأمين',
  'Performance bonus': 'مكافأة الأداء',
  'Quick add': 'إضافة سريعة',
  'Day type': 'نوع اليوم',
  'Hours': 'الساعات',
  'Add': 'إضافة',
  'Nothing logged in this period yet': 'لا توجد سجلات في هذه الفترة بعد',
  'Tap below to add overtime, leave or a holiday.':
      'اضغط أدناه لإضافة عمل إضافي أو إجازة أو عطلة.',
  'Open calendar': 'فتح التقويم',
  'vs previous period: {d}': 'مقارنة بالفترة السابقة: {d}',
  'vs previous period': 'مقارنة بالفترة السابقة',
  'Leave is counted in hours: 8 = a full day.':
      'تُحسب الإجازات بالساعات: 8 = يوم كامل.',
  '{a} of {q} used, {l} left. Sick: {s}, personal: {p}.':
      'تم استخدام {a} من {q}، المتبقي {l}. مرضي: {s}، شخصي: {p}.',
  '{d}d': '{d} يوم',
  '{h}h': '{h} س',
  'Normal work': 'عمل عادي',
  'Weekday overtime': 'عمل إضافي في أيام الأسبوع',
  'Saturday / rest-day work': 'العمل يوم السبت / يوم الراحة',
  'Work on national holiday': 'العمل في عطلة رسمية',
  'Annual leave (特休)': 'إجازة سنوية (特休)',
  'Sick leave (病假)': 'إجازة مرضية (病假)',
  'Personal leave (事假)': 'إجازة شخصية (事假)',
  'National holiday (paid)': 'عطلة رسمية (مدفوعة)',
  'Day off': 'يوم راحة',
  'Saved {k}': '{k} تم حفظه',
  'Bonus updated': 'تم تحديث المكافأة',
  'Select a day': 'اختر يومًا',
  'Tap a day to mark overtime, rest-day work, leave or a holiday.':
      'اضغط على يوم لتسجيل عمل إضافي أو عمل في يوم الراحة أو إجازة أو عطلة.',
  'Save day': 'حفظ اليوم',
  'Clear': 'مسح',
  'Close': 'إغلاق',
  'Leave (optional)': 'إجازة (اختياري)',
  'No leave': 'بدون إجازة',
  'Leave can be added to a normal day or a weekday overtime day.':
      'يمكن إضافة الإجازة ليوم عادي أو يوم عمل إضافي في أيام الأسبوع.',
  'Full day': 'يوم كامل',
  'Hours (8 = full day)': 'الساعات (8 = يوم كامل)',
  'Day cleared': 'تم مسح اليوم',
  'Pay period (26th to 25th)': 'فترة الراتب (26 إلى 25)',
  'Summary': 'ملخص',
  'Allowance': 'بدلات',
  'Income tax': 'ضريبة الدخل',
  'Other deduction': 'خصم آخر',
  'Overtime': 'العمل الإضافي',
  'Holiday work': 'العمل في العطل',
  'Check against your payslip': 'قارن مع كشف راتبك',
  'Amount you actually received (NT\$)': 'المبلغ الذي استلمته فعليًا (NT\$)',
  'Matches the estimate': 'مطابق للتقدير',
  'Payslip is {d} higher than the estimate':
      'كشف الراتب أعلى من التقدير بمقدار {d}',
  'Payslip is {d} lower than the estimate':
      'كشف الراتب أقل من التقدير بمقدار {d}',
  'Extra items this period': 'بنود إضافية لهذه الفترة',
  'Add allowances or deductions that are not in the settings. Use a minus sign for deductions.':
      'أضف بدلات أو خصومات غير موجودة في الإعدادات. استخدم علامة الناقص للخصم.',
  'Name': 'الاسم',
  'Amount': 'المبلغ',
  'Remove': 'حذف',
  'Saved.': 'تم الحفظ.',
  'How this period is calculated': 'كيف تُحسب هذه الفترة',
  'No overtime or leave in this pay period.':
      'لا يوجد عمل إضافي أو إجازات في هذه الفترة.',
  'Hourly rate = monthly salary ÷ days in the month the work was done ÷ 8: NT\$ {a} in a 30-day month, NT\$ {b} in a 31-day month.': 'الأجر بالساعة = الراتب الشهري ÷ عدد أيام الشهر الذي تم فيه العمل ÷ 8: NT\$ {a} في شهر من 30 يومًا، وNT\$ {b} في شهر من 31 يومًا.',
  'Rules used': 'القواعد المستخدمة',
  'Weekday overtime: first 2h ×1.34, next 2h ×1.67, beyond 4h ×2.67.': 'العمل الإضافي في أيام الأسبوع: أول ساعتين ×1.34، الساعتان التاليتان ×1.67، بعد 4 ساعات ×2.67.',
  'Rest-day work: first 2h ×1.34, hours 3 to 8 ×1.67, beyond 8h ×2.67.': 'العمل في يوم الراحة: أول ساعتين ×1.34، من الساعة 3 إلى 8 ×1.67، بعد 8 ساعات ×2.67.',
  'Holiday work: one extra day’s wage plus overtime beyond 8h.':
      'العمل في العطلة: أجر يوم إضافي بالإضافة إلى العمل الإضافي بعد 8 ساعات.',
  'Personal leave deducts salary ÷ 30; sick leave deducts half a day (check against your slip).': 'تخصم الإجازة الشخصية الراتب ÷ 30؛ وتخصم الإجازة المرضية نصف يوم (راجع كشف راتبك).',
  'Leave is counted by the hour: 1 hour = salary ÷ 30 ÷ 8 (sick leave half of that, annual leave no deduction).': 'تُحسب الإجازات بالساعة: الساعة = الراتب ÷ 30 ÷ 8 (نصفها للإجازة المرضية، ولا خصم للإجازة السنوية).',
  'Each pay period runs from the 26th to the 25th. Income tax is not included, so totals are estimates.': 'تمتد كل فترة رواتب من يوم 26 إلى يوم 25. ضريبة الدخل غير مشمولة، لذا المبالغ تقديرية.',
  'Take-home per month': 'صافي الراتب الشهري',
  'Overtime and holiday pay per month': 'العمل الإضافي والعطل شهريًا',
  'Total take-home': 'إجمالي الصافي',
  'Average per month': 'المتوسط الشهري',
  'Total extra pay': 'إجمالي الأجور الإضافية',
  'Total bonus': 'إجمالي المكافآت',
  'Previous year': 'السنة السابقة',
  'Next year': 'السنة التالية',
  'Language': 'اللغة',
  'Auto (device language)': 'تلقائي (لغة الجهاز)',
  'Auto (phone language)': 'تلقائي (لغة الهاتف)',
  'Monthly salary incl. meal (NT\$)': 'الراتب الشهري شامل الوجبات (NT\$)',
  'Insurance per month (NT\$)': 'التأمين الشهري (NT\$)',
  'Annual leave per year (days)': 'الإجازة السنوية في السنة (أيام)',
  'Allowance per month (NT\$)': 'البدلات الشهرية (NT\$)',
  'Income tax withheld per month (NT\$)': 'ضريبة الدخل المخصومة شهريًا (NT\$)',
  'Other fixed deduction per month (NT\$)': 'خصم ثابت آخر شهريًا (NT\$)',
  'The app does not calculate tax. Enter the amount shown on your payslip.':
      'التطبيق لا يحسب الضريبة. أدخل المبلغ من كشف راتبك.',
  'Your data is saved on this device. Cloud sync can be connected in a later step.':
      'يتم حفظ بياناتك على هذا الجهاز. يمكن ربط المزامنة السحابية لاحقًا.',
  'Appearance': 'المظهر',
  'Accent color': 'لون التمييز',
  'Auto': 'تلقائي',
  'Light': 'فاتح',
  'Dark': 'داكن',
  'Backup': 'نسخة احتياطية',
  'Save a copy of your days, bonuses and settings, or restore it on a new phone.':
      'احفظ نسخة من أيامك ومكافآتك وإعداداتك، أو استعدها على هاتف جديد.',
  'Download backup (.json)': 'تنزيل النسخة الاحتياطية (.json)',
  'Restore from backup': 'استعادة من نسخة احتياطية',
  'Replace all current data with this backup?':
      'استبدال جميع البيانات الحالية بهذه النسخة؟',
  'Backup restored.': 'تمت استعادة النسخة.',
  'This file is not a valid backup.': 'هذا الملف ليس نسخة احتياطية صالحة.',
  'Export to Excel': 'تصدير إلى Excel',
  'One sheet per month plus a Summary sheet.':
      'ورقة لكل شهر بالإضافة إلى ورقة ملخص.',
  'Download Excel (.xlsx)': 'تنزيل Excel (.xlsx)',
  'Excel library did not load. Check your connection.':
      'تعذر تحميل مكتبة Excel. تحقق من اتصالك.',
  'Download cancelled.': 'تم إلغاء التنزيل.',
  'Download failed on this browser.': 'فشل التنزيل في هذا المتصفح.',
  'Settings saved': 'تم حفظ الإعدادات',
  'Data': 'البيانات',
  'Reset all data': 'إعادة ضبط كل البيانات',
  'This removes all saved salary data from this device.':
      'سيؤدي هذا إلى حذف جميع بيانات الراتب المحفوظة من هذا الجهاز.',
  'All data reset.': 'تمت إعادة ضبط جميع البيانات.',
  'Pay': 'راتب',
  'Date': 'التاريخ',
  'Weekday': 'اليوم',
  'Type': 'النوع',
  'Hourly rate': 'الأجر بالساعة',
  'Amount added': 'المبلغ المضاف',
  'Amount deducted': 'المبلغ المخصوم',
  'Calculation': 'الحساب',
  'Month totals': 'إجماليات الشهر',
  'Annual leave used (h)': 'الإجازة السنوية المستخدمة (س)',
  'Sick leave (h)': 'إجازة مرضية (س)',
  'Personal leave (h)': 'إجازة شخصية (س)',
  'Welcome back': 'مرحبًا بعودتك',
  'Log in to open your salary calendar.': 'سجّل الدخول لفتح تقويم راتبك.',
  'Create your account': 'أنشئ حسابك',
  'Set your login once. It is used to recover your password.':
      'حدد بيانات دخولك مرة واحدة. تُستخدم لاستعادة كلمة المرور.',
  'Reset your password': 'إعادة تعيين كلمة المرور',
  'Enter the email address you signed up with.':
      'أدخل عنوان البريد الإلكتروني الذي استخدمته عند التسجيل.',
  'Email address': 'البريد الإلكتروني',
  'Password': 'كلمة المرور',
  'Confirm password': 'تأكيد كلمة المرور',
  'New password': 'كلمة مرور جديدة',
  'Confirm new password': 'تأكيد كلمة المرور الجديدة',
  'Show': 'إظهار',
  'Hide': 'إخفاء',
  'Keep me signed in on this phone': 'ابقَ متصلاً على هذا الهاتف',
  'Leave this off on a shared or public device.':
      'لا تفعّل هذا الخيار على جهاز مشترك أو عام.',
  'Forgot password?': 'هل نسيت كلمة المرور؟',
  'Already have an account?': 'لديك حساب بالفعل؟',
  'Create account': 'إنشاء حساب',
  'Log in': 'تسجيل الدخول',
  'Sign up': 'إنشاء حساب',
  'Send reset link': 'إرسال رابط إعادة التعيين',
  'Back to log in': 'العودة إلى تسجيل الدخول',
  'Password needs at least 6 characters.': 'يجب ألا تقل كلمة المرور عن 6 أحرف.',
  'Passwords do not match.': 'كلمتا المرور غير متطابقتين.',
  'Enter your name.': 'أدخل اسمك.',
  'Enter a valid email address.': 'أدخل بريدًا إلكترونيًا صحيحًا.',
  'Wrong email or password.': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  'Please confirm your email first. Check your inbox.':
      'يرجى تأكيد بريدك الإلكتروني أولاً. تحقق من صندوق الوارد.',
  'Too many attempts. Wait a few minutes and try again.':
      'محاولات كثيرة جداً. انتظر بضع دقائق ثم حاول مرة أخرى.',
  'No internet connection. Try again when you are online.':
      'لا يوجد اتصال بالإنترنت. حاول مرة أخرى عند الاتصال.',
  'Account created. Check your email to confirm it, then log in.':
      'تم إنشاء الحساب. تأكد من بريدك الإلكتروني، ثم سجّل الدخول.',
  'If this email has an account, a reset link has been sent. Open it on this phone.': 'إذا كان لهذا البريد حساب، فقد تم إرسال رابط إعادة تعيين. افتحه على هذا الهاتف.',
  'Something went wrong. Try again.': 'حدث خطأ. حاول مرة أخرى.',
  'Try again': 'حاول مرة أخرى',
  'Your salary data is still loading or could not be read. Try again in a moment.':
      'بيانات راتبك لا تزال تُحمّل أو تعذّر قراءتها. حاول مرة أخرى بعد قليل.',
  'Choose a new password': 'اختر كلمة مرور جديدة',
  'Pick a new password for your account.': 'اختر كلمة مرور جديدة لحسابك.',
  'Save password': 'حفظ كلمة المرور',
  'Password changed.': 'تم تغيير كلمة المرور.',
  'Loading your data. Please wait.': 'جارٍ تحميل بياناتك. يرجى الانتظار.',
  'Offline. Showing the copy saved on this phone.':
      'لا يوجد اتصال. يتم عرض النسخة المحفوظة على هذا الهاتف.',
  'No internet. Connect to load your salary data.':
      'لا يوجد إنترنت. اتصل بالشبكة لتحميل بيانات راتبك.',
  'No internet. Your change is kept on this phone and will upload when you are back online.': 'لا يوجد إنترنت. تم الاحتفاظ بتعديلك على هذا الهاتف وسيُرفع عند عودة الاتصال.',
  'No internet. Change not saved yet.': 'لا يوجد إنترنت. لم يُحفظ التعديل بعد.',
  'Saved online': 'تم الحفظ عبر الإنترنت',
  'Not saved. Check your internet connection.':
      'لم يُحفظ. تحقق من اتصالك بالإنترنت.',
  'No internet. Changes are kept until you are back online.':
      'لا يوجد إنترنت. تُحفظ التغييرات حتى عودة الاتصال.',
  'Your salary data was also changed on another phone.':
      'تم تغيير بيانات راتبك أيضًا على هاتف آخر.',
  "OK = keep THIS phone's data and replace the cloud copy.\n\nCancel = use the cloud copy and discard this phone's unsaved changes.": 'موافق = الاحتفاظ ببيانات هذا الهاتف واستبدال نسخة السحابة.\n\nإلغاء = استخدام نسخة السحابة وتجاهل التغييرات غير المحفوظة على هذا الهاتف.',
  'Keep this phone': 'الاحتفاظ بهذا الهاتف',
  'Use cloud copy': 'استخدام نسخة السحابة',
  'Conflict not resolved. Your local changes are safe on this phone.':
      'لم يُحلّ التعارض. تغييراتك المحلية محفوظة على هذا الهاتف.',
  'Changes could not be saved on this device. Check browser storage settings.':
      'تعذّر حفظ التغييرات على هذا الجهاز. تحقّق من إعدادات تخزين المتصفح.',
  'Cloud sync could not start. Your data stays on this device; reload to try again.': 'تعذّر بدء المزامنة السحابية. بياناتك تبقى على هذا الجهاز؛ أعد التحميل للمحاولة مرة أخرى.',
  'Annual overview': 'نظرة سنوية',
  'Some changes are not saved online yet. Log out anyway? They will be lost.': 'بعض التغييرات لم تُحفظ على الإنترنت بعد. هل تريد تسجيل الخروج على أي حال؟ ستُفقد.',
  'Cancel': 'إلغاء',
  'Account': 'الحساب',
  'Signed in as': 'مسجّل الدخول باسم',
  'Change password': 'تغيير كلمة المرور',
  'Current password': 'كلمة المرور الحالية',
  'Current password is wrong.': 'كلمة المرور الحالية غير صحيحة.',
  'Please log in again.': 'يرجى تسجيل الدخول مرة أخرى.',
  'This phone stays signed in and keeps a copy of your data for offline use.': 'يبقى هذا الهاتف مسجّل الدخول ويحتفظ بنسخة من بياناتك للاستخدام بدون إنترنت.',
  'You will be signed out when you close the app.':
      'سيتم تسجيل خروجك عند إغلاق التطبيق.',
  'Cloud sync is not available in this build.':
      'مزامنة السحابة غير متاحة في هذا الإصدار.',
  'Your data is saved on this device and synced with your account when you are signed in.':
      'تُحفظ بياناتك على هذا الجهاز وتُزامن مع حسابك عند تسجيل الدخول.',
  'Your salary data is saved to your account, so it is safe if you change phones.':
      'تُحفظ بيانات راتبك في حسابك، لذلك تبقى آمنة إذا غيّرت هاتفك.',
  'Enter the email you signed up with. We will send a reset link.':
      'أدخل البريد الإلكتروني الذي سجّلت به. سنرسل رابط إعادة تعيين.',
  'Insurance is LI 1,145 + NHI 710 + pension 1,374 from your slip. Your data is saved online in your account and syncs across your devices.': 'التأمين = LI 1,145 + NHI 710 + معاش 1,374 من كشف راتبك. تُحفظ بياناتك عبر الإنترنت في حسابك وتُزامن بين أجهزتك.',
  'Collapse': 'طيّ',
  'Expand': 'توسيع',
};

const _zh = <String, String>{
  'Salary': '薪資',
  'Overview': '總覽',
  'Calendar': '行事曆',
  'Breakdown': '明細',
  'Year': '年度',
  'Settings': '設定',
  'Log out': '登出',
  'Theme': '主題',
  'Previous period': '上一個期間',
  'Next period': '下一個期間',
  'Today': '今天',
  'Estimated take-home': '預估實領薪資',
  'Approximate': '概估',
  'Includes extra pay': '含加班與加給',
  'Base pay only': '僅底薪',
  'Pay mix': '薪資組成',
  'Last 6 pay periods': '最近 6 個計薪期間',
  'Annual leave': '特休',
  'Performance bonus this period': '本期績效獎金',
  'Base (incl. meal)': '底薪（含伙食）',
  'Overtime + holiday': '加班＋假日',
  'Leave deduction': '請假扣款',
  'Insurance': '保險',
  'Performance bonus': '績效獎金',
  'Quick add': '快速新增',
  'Day type': '日別',
  'Hours': '小時',
  'Add': '新增',
  'Nothing logged in this period yet': '本期尚無紀錄',
  'Tap below to add overtime, leave or a holiday.': '點下方按鈕新增加班、請假或假日。',
  'Open calendar': '開啟行事曆',
  'vs previous period: {d}': '與上期相比：{d}',
  'vs previous period': '與上期相比',
  'Leave is counted in hours: 8 = a full day.': '請假以小時計算：8 = 整天。',
  '{a} of {q} used, {l} left. Sick: {s}, personal: {p}.':
      '已用 {a} / {q}，剩餘 {l}。病假：{s}，事假：{p}。',
  '{d}d': '{d} 天',
  '{h}h': '{h} 小時',
  'Normal work': '正常上班',
  'Weekday overtime': '平日加班',
  'Saturday / rest-day work': '週六／休息日出勤',
  'Work on national holiday': '國定假日出勤',
  'Annual leave (特休)': '特休',
  'Sick leave (病假)': '病假',
  'Personal leave (事假)': '事假',
  'National holiday (paid)': '國定假日（給薪）',
  'Day off': '休息日',
  'Saved {k}': '{k} 已儲存',
  'Bonus updated': '獎金已更新',
  'Select a day': '請選擇日期',
  'Tap a day to mark overtime, rest-day work, leave or a holiday.':
      '點選日期以標記加班、休息日出勤、請假或假日。',
  'Save day': '儲存',
  'Clear': '清除',
  'Close': '關閉',
  'Leave (optional)': '請假（可選）',
  'No leave': '不請假',
  'Leave can be added to a normal day or a weekday overtime day.':
      '請假可加在一般上班日或平日加班日。',
  'Full day': '整天',
  'Hours (8 = full day)': '小時（8 = 整天）',
  'Day cleared': '已清除',
  'Pay period (26th to 25th)': '計薪期間（26 日至 25 日）',
  'Summary': '總表',
  'Allowance': '津貼',
  'Income tax': '所得稅',
  'Other deduction': '其他扣款',
  'Overtime': '加班費',
  'Holiday work': '假日出勤',
  'Check against your payslip': '對照薪資單',
  'Amount you actually received (NT\$)': '實際收到的金額（NT\$）',
  'Matches the estimate': '與預估相符',
  'Payslip is {d} higher than the estimate': '實領比預估多 {d}',
  'Payslip is {d} lower than the estimate': '實領比預估少 {d}',
  'Extra items this period': '本期其他項目',
  'Add allowances or deductions that are not in the settings. Use a minus sign for deductions.':
      '新增設定中沒有的津貼或扣款，扣款請輸入負數。',
  'Name': '名稱',
  'Amount': '金額',
  'Remove': '移除',
  'Saved.': '已儲存。',
  'How this period is calculated': '本期計算方式',
  'No overtime or leave in this pay period.': '本期沒有加班或請假。',
  'Hourly rate = monthly salary ÷ days in the month the work was done ÷ 8: NT\$ {a} in a 30-day month, NT\$ {b} in a 31-day month.':
      '時薪 = 月薪 ÷ 工作當月天數 ÷ 8：30 天的月份為 NT\$ {a}，31 天的月份為 NT\$ {b}。',
  'Rules used': '計算規則',
  'Weekday overtime: first 2h ×1.34, next 2h ×1.67, beyond 4h ×2.67.':
      '平日加班：前 2 小時 ×1.34，接著 2 小時 ×1.67，超過 4 小時 ×2.67。',
  'Rest-day work: first 2h ×1.34, hours 3 to 8 ×1.67, beyond 8h ×2.67.':
      '休息日出勤：前 2 小時 ×1.34，第 3 至 8 小時 ×1.67，超過 8 小時 ×2.67。',
  'Holiday work: one extra day’s wage plus overtime beyond 8h.':
      '假日出勤：加發一日工資，超過 8 小時另計加班費。',
  'Personal leave deducts salary ÷ 30; sick leave deducts half a day (check against your slip).':
      '事假扣月薪 ÷ 30；病假扣半日薪（請對照薪資單）。',
  'Leave is counted by the hour: 1 hour = salary ÷ 30 ÷ 8 (sick leave half of that, annual leave no deduction).':
      '請假以小時計算：1 小時 = 月薪 ÷ 30 ÷ 8（病假扣一半，特休不扣）。',
  'Each pay period runs from the 26th to the 25th. Income tax is not included, so totals are estimates.':
      '每個計薪期間為 26 日至次月 25 日。未含所得稅，金額僅為估算。',
  'Take-home per month': '每月實領',
  'Overtime and holiday pay per month': '每月加班與假日加給',
  'Total take-home': '實領合計',
  'Average per month': '每月平均',
  'Total extra pay': '加班與加給合計',
  'Total bonus': '獎金合計',
  'Previous year': '上一年',
  'Next year': '下一年',
  'Language': '語言',
  'Auto (device language)': '自動（裝置語言）',
  'Auto (phone language)': '自動（手機語言）',
  'Monthly salary incl. meal (NT\$)': '月薪（含伙食，NT\$）',
  'Insurance per month (NT\$)': '每月保險費（NT\$）',
  'Annual leave per year (days)': '每年特休（天）',
  'Allowance per month (NT\$)': '每月津貼（NT\$）',
  'Income tax withheld per month (NT\$)': '每月預扣所得稅（NT\$）',
  'Other fixed deduction per month (NT\$)': '其他每月固定扣款（NT\$）',
  'The app does not calculate tax. Enter the amount shown on your payslip.':
      'App 不會計算稅額，請填入薪資單上的金額。',
  'Your data is saved on this device. Cloud sync can be connected in a later step.':
      '資料會儲存在此裝置。之後可再加入雲端同步。',
  'Appearance': '外觀',
  'Accent color': '主題色',
  'Auto': '自動',
  'Light': '淺色',
  'Dark': '深色',
  'Backup': '備份',
  'Save a copy of your days, bonuses and settings, or restore it on a new phone.':
      '儲存你的日期、獎金與設定備份，或在新手機還原。',
  'Download backup (.json)': '下載備份 (.json)',
  'Restore from backup': '從備份還原',
  'Replace all current data with this backup?': '要用此備份取代目前所有資料嗎？',
  'Backup restored.': '已還原備份。',
  'This file is not a valid backup.': '這不是有效的備份檔。',
  'Export to Excel': '匯出到 Excel',
  'One sheet per month plus a Summary sheet.': '每月一個工作表，另加一個總表。',
  'Download Excel (.xlsx)': '下載 Excel (.xlsx)',
  'Excel library did not load. Check your connection.':
      '無法載入 Excel 元件，請檢查網路連線。',
  'Download cancelled.': '已取消下載。',
  'Download failed on this browser.': '此瀏覽器無法下載。',
  'Settings saved': '設定已儲存',
  'Data': '資料',
  'Reset all data': '重設所有資料',
  'This removes all saved salary data from this device.': '這會移除此裝置上所有已儲存的薪資資料。',
  'All data reset.': '所有資料已重設。',
  'Pay': '薪資',
  'Date': '日期',
  'Weekday': '星期',
  'Type': '類型',
  'Hourly rate': '時薪',
  'Amount added': '加項',
  'Amount deducted': '扣項',
  'Calculation': '計算',
  'Month totals': '本月合計',
  'Annual leave used (h)': '已用特休（小時）',
  'Sick leave (h)': '病假（小時）',
  'Personal leave (h)': '事假（小時）',
  'Welcome back': '歡迎回來',
  'Log in to open your salary calendar.': '登入以開啟你的薪資日曆。',
  'Create your account': '建立你的帳號',
  'Set your login once. It is used to recover your password.':
      '設定一次登入資訊，用於找回密碼。',
  'Reset your password': '重設密碼',
  'Enter the email address you signed up with.': '請輸入註冊時使用的電子郵件。',
  'Email address': '電子郵件',
  'Password': '密碼',
  'Confirm password': '確認密碼',
  'New password': '新密碼',
  'Confirm new password': '確認新密碼',
  'Show': '顯示',
  'Hide': '隱藏',
  'Keep me signed in on this phone': '在這支手機上保持登入',
  'Leave this off on a shared or public device.': '在共用或公用裝置上請不要勾選。',
  'Forgot password?': '忘記密碼？',
  'Already have an account?': '已有帳號？',
  'Create account': '建立帳號',
  'Log in': '登入',
  'Sign up': '註冊',
  'Send reset link': '寄送重設連結',
  'Back to log in': '返回登入',
  'Password needs at least 6 characters.': '密碼至少需要 6 個字元。',
  'Passwords do not match.': '密碼不相符。',
  'Enter your name.': '請輸入姓名。',
  'Enter a valid email address.': '請輸入有效的電子郵件。',
  'Wrong email or password.': '電子郵件或密碼錯誤。',
  'Please confirm your email first. Check your inbox.': '請先確認你的電子郵件，並檢查收件匣。',
  'Too many attempts. Wait a few minutes and try again.': '嘗試次數過多，請等幾分鐘後再試。',
  'No internet connection. Try again when you are online.': '沒有網路連線，連線後請再試一次。',
  'Account created. Check your email to confirm it, then log in.':
      '帳號已建立。請先確認電子郵件，再登入。',
  'If this email has an account, a reset link has been sent. Open it on this phone.':
      '若此電子郵件有帳號，已寄出重設連結。請在這支手機上開啟。',
  'Something went wrong. Try again.': '發生錯誤，請再試一次。',
  'Try again': '再試一次',
  'Your salary data is still loading or could not be read. Try again in a moment.':
      '薪資資料仍在載入或無法讀取。請稍後再試。',
  'Choose a new password': '設定新密碼',
  'Pick a new password for your account.': '請為你的帳號設定新密碼。',
  'Save password': '儲存密碼',
  'Password changed.': '密碼已變更。',
  'Loading your data. Please wait.': '正在載入你的資料，請稍候。',
  'Offline. Showing the copy saved on this phone.': '目前離線，顯示儲存在這支手機上的資料。',
  'No internet. Connect to load your salary data.': '沒有網路。請連線以載入薪資資料。',
  'No internet. Your change is kept on this phone and will upload when you are back online.':
      '沒有網路。你的變更已保存在這支手機上，恢復連線後會自動上傳。',
  'No internet. Change not saved yet.': '沒有網路。變更尚未儲存。',
  'Saved online': '已儲存到線上',
  'Not saved. Check your internet connection.': '未儲存。請檢查網路連線。',
  'No internet. Changes are kept until you are back online.':
      '沒有網路。變更會保留到連線恢復為止。',
  'Your salary data was also changed on another phone.': '你的薪資資料也在另一支手機上被變更。',
  "OK = keep THIS phone's data and replace the cloud copy.\n\nCancel = use the cloud copy and discard this phone's unsaved changes.":
      '確定 = 保留這支手機的資料並取代雲端副本。\n\n取消 = 使用雲端副本並捨棄這支手機尚未上傳的變更。',
  'Keep this phone': '保留這支手機',
  'Use cloud copy': '使用雲端副本',
  'Conflict not resolved. Your local changes are safe on this phone.':
      '未解決衝突。本機變更仍安全儲存在這支手機上。',
  'Changes could not be saved on this device. Check browser storage settings.':
      '無法將變更儲存到此裝置。請檢查瀏覽器的儲存設定。',
  'Cloud sync could not start. Your data stays on this device; reload to try again.':
      '無法啟動雲端同步。資料仍保留在此裝置上；重新載入以重試。',
  'Annual overview': '年度總覽',
  'Some changes are not saved online yet. Log out anyway? They will be lost.':
      '部分變更尚未儲存到線上。仍要登出嗎？這些變更將會遺失。',
  'Cancel': '取消',
  'Account': '帳號',
  'Signed in as': '登入帳號',
  'Change password': '變更密碼',
  'Current password': '目前的密碼',
  'Current password is wrong.': '目前的密碼不正確。',
  'Please log in again.': '請重新登入。',
  'This phone stays signed in and keeps a copy of your data for offline use.':
      '這支手機會保持登入，並保留一份資料副本供離線使用。',
  'You will be signed out when you close the app.': '關閉 App 後會自動登出。',
  'Cloud sync is not available in this build.': '此版本不提供雲端同步。',
  'Your data is saved on this device and synced with your account when you are signed in.':
      '資料會儲存在此裝置，並在登入時與你的帳號同步。',
  'Your salary data is saved to your account, so it is safe if you change phones.':
      '你的薪資資料會儲存在帳號中，因此更換手機也不會遺失。',
  'Enter the email you signed up with. We will send a reset link.':
      '請輸入註冊時使用的電子郵件。我們會寄出重設連結。',
  'Insurance is LI 1,145 + NHI 710 + pension 1,374 from your slip. Your data is saved online in your account and syncs across your devices.':
      '保險為薪水單上的 LI 1,145 + NHI 710 + 退休金 1,374。你的資料會儲存在線上帳號並在裝置間同步。',
  'Collapse': '收起',
  'Expand': '展開',
};
