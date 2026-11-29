import 'package:flutter/material.dart';
import 'package:yevmiye_takip/database/database_helper.dart';

class LocalizationProvider with ChangeNotifier {
  String _currentLanguage = 'tr'; // Varsayılan dil Türkçe

  String get currentLanguage => _currentLanguage;

  LocalizationProvider() {
    initialized = _loadLanguage();
  }

  late final Future<void> initialized;

  Future<void> reloadLanguage() async {
    final lang = await DatabaseHelper.instance.getSetting('language');
    if (lang != null && lang.isNotEmpty && lang != _currentLanguage) {
      _currentLanguage = lang;
      notifyListeners();
    }
  }

  Future<void> _loadLanguage() => reloadLanguage();

  Future<void> setLanguage(String languageCode) async {
    if (_currentLanguage != languageCode) {
      _currentLanguage = languageCode;
      await DatabaseHelper.instance.setSetting('language', languageCode);
      notifyListeners();
    }
  }

  String translate(String key) {
    return _localizedStrings[_currentLanguage]?[key] ?? key;
  }

  String formatArabicNumbers(String input) {
    if (_currentLanguage != 'ar') return input;
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String result = input;
    for (int i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], arabic[i]);
    }
    return result;
  }

  bool get usesTwelveHourClock =>
      _currentLanguage == 'en' || _currentLanguage == 'ar';

  String formatAlarmTime(int hour, int minute) {
    final shownHour = usesTwelveHourClock ? ((hour + 11) % 12) + 1 : hour;
    final time =
        '${shownHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    if (!usesTwelveHourClock) return formatArabicNumbers(time);
    final period = translate(hour < 12 ? 'am_format' : 'pm_format');
    return '${formatArabicNumbers(time)} $period';
  }

  String formatRemainingTime(Duration remaining) {
    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;
    final parts = <String>[];
    if (days > 0) {
      parts.add('$days ${translate(days == 1 ? 'day_one' : 'day_many')}');
    }
    if (hours > 0) {
      parts.add('$hours ${translate(hours == 1 ? 'hour_one' : 'hours')}');
    }
    if (minutes > 0) {
      parts.add(
          '$minutes ${translate(minutes == 1 ? 'minute_one' : 'minutes')}');
    }
    if (parts.isEmpty) return translate('less_than_minute');
    return formatArabicNumbers(
      '${translate('time_left')}${parts.join(' ')} ${translate('left')}',
    );
  }

  // --- ÇEVİRİ SÖZLÜĞÜ ---
  final Map<String, Map<String, String>> _localizedStrings = {
    'tr': {
      'app_title': 'Yevmiye Takip',
      'workers': 'İşçiler',
      'daily_tracking': 'Günlük Takip',
      'reports': 'Raporlar',
      'settings': 'Ayarlar',
      'appearance': 'Görünüm',
      'dark_mode': 'Gece modu',
      'dark_mode_desc': 'Uygulamanın koyu renklerini kullan',
      'local_data_note': 'Kayıtların bu cihazda tutulur.',
      'alarms': 'Alarmlar',
      'add_worker': 'Yeni İşçi Ekle',
      'search': 'İşçi ara...',
      'no_workers': 'Henüz işçi eklenmedi.',
      'name': 'İsim Soyisim',
      'phone': 'Telefon Numarası',
      'daily_wage': 'Günlük Ücret (₺)',
      'save': 'Kaydet',
      'cancel': 'İptal',
      'edit': 'Düzenle',
      'delete': 'Sil',
      'full_day': 'Tam Gün ✓',
      'half_day': 'Yarım Gün ½',
      'absent': 'Gelmedi ✗',
      'today': 'Bugün',
      'previous_day': 'Önceki gün',
      'next_day': 'Sonraki gün',
      'mark_all_complete': 'Tümünü Tam Gün İşaretle',
      'undo': 'Geri Al',
      'total_workers': 'Çalışan İşçi:',
      'total_amount': 'Toplam Tutar:',
      'start_date': 'Başlangıç Tarihi',
      'end_date': 'Bitiş Tarihi',
      'create_pdf': 'PDF Oluştur',
      'create_excel': 'Excel Oluştur',
      'language': 'Dil Seçimi',
      'turkish': 'Türkçe',
      'english': 'English',
      'arabic': 'العربية',
      'alarm_add': 'Alarm Ekle',
      'alarm_permission_required':
          'Alarm için bildirim, tam zamanlı alarm ve tam ekran izinlerini açın.',
      'alarm_ringing': 'YEVMİYE ZAMANI',
      'alarm_mobile_only':
          'Alarmlar mobil uygulamada çalışır; web sürümü alarm çalmaz.',
      'repeat': 'Tekrar',
      'ringtone': 'Alarm Sesi',
      'vibrate': 'Titreşim',
      'label': 'Etiket',
      'default_sound': 'Varsayılan Ses',
      'time_left': 'Alarm çalmasına ',
      'hours': 'saat ',
      'hour_one': 'saat',
      'minutes': 'dakika ',
      'minute_one': 'dakika',
      'day_one': 'gün',
      'day_many': 'gün',
      'less_than_minute': '1 dakikadan az ',
      'left': 'kaldı.',
      'mon': 'Pzt',
      'tue': 'Sal',
      'wed': 'Çar',
      'thu': 'Per',
      'fri': 'Cum',
      'sat': 'Cmt',
      'sun': 'Paz',
      'total': 'Toplam',
      'day': 'Gün',
      'no_workers_found': 'Arama kriterine uygun işçi bulunamadı.',
      'add_first_worker': 'İlk İşçiyi Ekle',
      'wage_added_success': '{name} için bugün tam gün yevmiye yazıldı.',
      'close': 'Kapat',
      'daily_wage_detail': 'Günlük Ücret: {wage} ₺',
      'active_worker': 'Aktif Çalışan',
      'passive_worker': 'Pasif Çalışan',
      'edit_worker': 'İşçi Düzenle',
      'name_hint': 'Örn: Ahmet Yılmaz',
      'name_error': 'Lütfen işçi adını girin',
      'phone_hint': 'Örn: 05551234567',
      'wage_hint': 'Örn: 1500',
      'wage_error1': 'Lütfen günlük ücret girin',
      'wage_error2': 'Lütfen geçerli bir ücret girin',
      'is_active_question': 'Çalışan Aktif mi?',
      'is_active_desc': 'Pasif yapılırsa günlük takip listesinde görünmez.',
      'update': 'Güncelle',
      'delete_worker': 'İşçiyi Sil',
      'worker_updated': 'İşçi bilgileri güncellendi.',
      'worker_added': 'Yeni işçi başarıyla eklendi.',
      'delete_worker_confirm':
          '{name} adlı işçiyi silmek istediğinize emin misiniz? Bu işçiye ait tüm geçmiş yevmiye ve avans kayıtları da silinecektir!',
      'worker_deleted': 'İşçi başarıyla silindi.',
      'yes_delete': 'Evet, Sil',
      'return_today': 'Bugüne Dön',
      'no_active_workers_to_track': 'Takip edilecek aktif çalışan bulunmuyor.',
      'worker_count': 'Çalışan Sayısı',
      'person': 'Kişi',
      'total_daily_wage': 'Toplam Günlük Yevmiye',
      'wages_undone': 'Yevmiyeler geri alındı.',
      'complete_remaining': 'Kalanları Tamamla',
      'remaining_completed_success': 'Kalan işçiler Tam Gün olarak yazıldı.',
      'no_alarms': 'Henüz alarm kurulmadı',
      'add_new_alarm_desc': 'Yevmiye saati için yeni bir alarm ekleyin',
      'alarm_deleted': 'Alarm silindi',
      'alarm_edit': 'Alarm Düzenle',
      'delete_alarm': 'ALARMI SİL',
      'not_recorded': 'Yazılmadı',
      'earnings': 'Kazanç:',
      'total_work': 'Toplam Çalışma:',
      'reset_wages': 'Yevmiye Sıfırla',
      'reset_past_wages_title': 'Geçmiş yevmiyeler sıfırlansın mı?',
      'reset_past_wages_message':
          'Bugünden önceki tüm yevmiye kayıtları silinecek. İşçiler ve bugünün kayıtları korunacak. Bu işlem geri alınamaz.',
      'reset_past_wages_action': 'Geçmişi Sıfırla',
      'past_wages_reset':
          'Geçmiş yevmiyeler sıfırlandı. Bugünkü kayıtlar korundu.',
      'past_wages_reset_error': 'Kayıtlar sıfırlanamadı. Tekrar deneyin.',
      'wage_label': 'Günlük Ücret',
      'wage_button': 'Yevmiye',
      'enter_label': 'Etiket girin',
      'selected': 'Seçili',
      'apply': 'Uygula',
      'local_ringtone': 'Yerel Zil Sesi',
      'preloaded': 'Ön Yüklü',
      'my_ringtones': 'Benim Zil Seslerim',
      'no_custom_music': 'Henüz eklenmiş özel bir müzik yok.',
      'system_sounds': 'Alarmlar (Sistem Sesleri)',
      'ringtones_title': 'Zil Sesleri',
      'file_error': 'Dosya seçilirken hata oluştu.',
      'from_music_app': 'Müzik Uygulamasından',
      'from_music_app_desc': 'Telefondaki müziklerden seç',
      'from_file_manager': 'Dosya Yöneticisinden',
      'from_file_manager_desc': 'Dosyalar uygulamasından seç',
      'alarm_notification_title': '⏰ YEVMİYE ALARM! ⏰',
      'alarm_notification_body': 'Yevmiyeleri yazmayı unutma!',
      'stop_alarm': 'Durdur',
      'snooze_alarm': '10 Dk Ertele',
      'am_format': 'ÖÖ',
      'pm_format': 'ÖS',
    },
    'en': {
      'app_title': 'Wage Tracker',
      'workers': 'Workers',
      'daily_tracking': 'Daily Tracking',
      'reports': 'Reports',
      'settings': 'Settings',
      'appearance': 'Appearance',
      'dark_mode': 'Dark mode',
      'dark_mode_desc': 'Use the dark colour palette',
      'local_data_note': 'Your records stay on this device.',
      'alarms': 'Alarms',
      'add_worker': 'Add New Worker',
      'search': 'Search workers...',
      'no_workers': 'No workers added yet.',
      'name': 'Full Name',
      'phone': 'Phone Number',
      'daily_wage': 'Daily Wage',
      'save': 'Save',
      'cancel': 'Cancel',
      'edit': 'Edit',
      'delete': 'Delete',
      'full_day': 'Full Day ✓',
      'half_day': 'Half Day ½',
      'absent': 'Absent ✗',
      'today': 'Today',
      'previous_day': 'Previous day',
      'next_day': 'Next day',
      'mark_all_complete': 'Mark All as Full Day',
      'undo': 'Undo',
      'total_workers': 'Working:',
      'total_amount': 'Total Amount:',
      'start_date': 'Start Date',
      'end_date': 'End Date',
      'create_pdf': 'Create PDF',
      'create_excel': 'Create Excel',
      'language': 'Language',
      'turkish': 'Türkçe',
      'english': 'English',
      'arabic': 'العربية',
      'alarm_add': 'Add Alarm',
      'alarm_permission_required':
          'Allow notifications, exact alarms, and full-screen alarms to continue.',
      'alarm_ringing': 'WAGE REMINDER',
      'alarm_mobile_only':
          'Alarms run in the mobile app; the web version cannot ring.',
      'repeat': 'Repeat',
      'ringtone': 'Ringtone',
      'vibrate': 'Vibrate',
      'label': 'Label',
      'default_sound': 'Default Sound',
      'time_left': 'Alarm in ',
      'hours': 'hours ',
      'hour_one': 'hour',
      'minutes': 'minutes ',
      'minute_one': 'minute',
      'day_one': 'day',
      'day_many': 'days',
      'less_than_minute': 'less than 1 minute ',
      'left': '',
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
      'no_workers_found': 'No workers found matching search criteria.',
      'add_first_worker': 'Add First Worker',
      'wage_added_success': 'Full day wage added for {name} today.',
      'close': 'Close',
      'daily_wage_detail': 'Daily Wage: {wage} ₺',
      'active_worker': 'Active Worker',
      'passive_worker': 'Passive Worker',
      'edit_worker': 'Edit Worker',
      'name_hint': 'e.g. John Doe',
      'name_error': 'Please enter worker name',
      'phone_hint': 'e.g. 5551234567',
      'wage_hint': 'e.g. 1500',
      'wage_error1': 'Please enter daily wage',
      'wage_error2': 'Please enter a valid wage',
      'is_active_question': 'Is worker active?',
      'is_active_desc': 'If passive, won\'t show up in daily tracking list.',
      'update': 'Update',
      'delete_worker': 'Delete Worker',
      'worker_updated': 'Worker information updated.',
      'worker_added': 'New worker added successfully.',
      'delete_worker_confirm':
          'Are you sure you want to delete {name}? All past wage records will also be deleted!',
      'worker_deleted': 'Worker deleted successfully.',
      'yes_delete': 'Yes, Delete',
      'return_today': 'Return to Today',
      'no_active_workers_to_track': 'No active workers to track.',
      'worker_count': 'Worker Count',
      'person': 'Person',
      'total_daily_wage': 'Total Daily Wage',
      'wages_undone': 'Wages undone.',
      'complete_remaining': 'Complete Remaining',
      'remaining_completed_success': 'Remaining workers marked as Full Day.',
      'no_alarms': 'No alarms set yet',
      'add_new_alarm_desc': 'Add a new alarm for wage time',
      'alarm_deleted': 'Alarm deleted',
      'alarm_edit': 'Edit Alarm',
      'delete_alarm': 'DELETE ALARM',
      'not_recorded': 'Not recorded',
      'earnings': 'Earnings:',
      'total_work': 'Total Work:',
      'reset_wages': 'Reset wages',
      'reset_past_wages_title': 'Reset past wages?',
      'reset_past_wages_message':
          'All wage records before today will be deleted. Workers and today’s records will be kept. This cannot be undone.',
      'reset_past_wages_action': 'Reset history',
      'past_wages_reset':
          'Past wage records were reset. Today’s records were kept.',
      'past_wages_reset_error': 'Could not reset records. Please try again.',
      'wage_label': 'Daily Wage',
      'wage_button': 'Wage',
      'enter_label': 'Enter label',
      'selected': 'Selected',
      'apply': 'Apply',
      'local_ringtone': 'Local Ringtone',
      'preloaded': 'Preloaded',
      'my_ringtones': 'My Ringtones',
      'no_custom_music': 'No custom music added yet.',
      'system_sounds': 'Alarms (System Sounds)',
      'ringtones_title': 'Ringtones',
      'file_error': 'Error while selecting file.',
      'total': 'Total',
      'day': 'Day',
      'from_music_app': 'From Music App',
      'from_music_app_desc': 'Select from music on device',
      'from_file_manager': 'From File Manager',
      'from_file_manager_desc': 'Select from files app',
      'alarm_notification_title': '⏰ WAGE ALARM! ⏰',
      'alarm_notification_body': 'Do not forget to record wages!',
      'stop_alarm': 'Stop',
      'snooze_alarm': 'Snooze 10m',
      'am_format': 'AM',
      'pm_format': 'PM',
    },
    'ar': {
      'app_title': 'تتبع اليومية',
      'workers': 'العمال',
      'daily_tracking': 'التتبع اليومي',
      'reports': 'التقارير',
      'settings': 'الإعدادات',
      'appearance': 'المظهر',
      'dark_mode': 'الوضع الليلي',
      'dark_mode_desc': 'استخدم ألوان التطبيق الداكنة',
      'local_data_note': 'تُحفظ سجلاتك على هذا الجهاز.',
      'alarms': 'المنبهات',
      'add_worker': 'إضافة عامل جديد',
      'search': 'البحث عن عمال...',
      'no_workers': 'لم يتم إضافة عمال بعد.',
      'name': 'الاسم الكامل',
      'phone': 'رقم الهاتف',
      'daily_wage': 'الأجر اليومي',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'edit': 'تعديل',
      'delete': 'حذف',
      'full_day': 'يوم كامل ✓',
      'half_day': 'نصف يوم ½',
      'absent': 'غائب ✗',
      'today': 'اليوم',
      'previous_day': 'اليوم السابق',
      'next_day': 'اليوم التالي',
      'mark_all_complete': 'تحديد الكل كعمل كامل',
      'undo': 'تراجع',
      'total_workers': 'العمال:',
      'total_amount': 'المبلغ الإجمالي:',
      'start_date': 'تاريخ البدء',
      'end_date': 'تاريخ الانتهاء',
      'create_pdf': 'إنشاء PDF',
      'create_excel': 'إنشاء Excel',
      'language': 'اللغة',
      'turkish': 'Türkçe',
      'english': 'English',
      'arabic': 'العربية',
      'alarm_add': 'إضافة منبه',
      'alarm_permission_required':
          'اسمح بالإشعارات والمنبهات الدقيقة وظهور المنبه بملء الشاشة.',
      'alarm_ringing': 'حان وقت الأجور',
      'alarm_mobile_only':
          'تعمل المنبهات في تطبيق الهاتف؛ نسخة الويب لا تصدر صوتًا.',
      'repeat': 'تكرار',
      'ringtone': 'نغمة الرنين',
      'vibrate': 'اهتزاز',
      'label': 'تسمية',
      'default_sound': 'الصوت الافتراضي',
      'time_left': 'يرن المنبه بعد ',
      'hours': 'ساعات ',
      'hour_one': 'ساعة',
      'minutes': 'دقائق ',
      'minute_one': 'دقيقة',
      'day_one': 'يوم',
      'day_many': 'أيام',
      'less_than_minute': 'أقل من دقيقة ',
      'left': '',
      'mon': 'إثن',
      'tue': 'ثلا',
      'wed': 'أرب',
      'thu': 'خمي',
      'fri': 'جمع',
      'sat': 'سبت',
      'sun': 'أحد',
      'no_workers_found': 'لم يتم العثور على عمال يطابقون معايير البحث.',
      'add_first_worker': 'إضافة العامل الأول',
      'wage_added_success': 'تم إضافة أجرة يوم كامل لـ {name} اليوم.',
      'close': 'إغلاق',
      'daily_wage_detail': 'الأجر اليومي: {wage} ₺',
      'active_worker': 'عامل نشط',
      'passive_worker': 'عامل غير نشط',
      'edit_worker': 'تعديل العامل',
      'name_hint': 'مثال: أحمد',
      'name_error': 'يرجى إدخال اسم العامل',
      'phone_hint': 'مثال: 05551234567',
      'wage_hint': 'مثال: ١٥٠٠',
      'wage_error1': 'يرجى إدخال الأجر اليومي',
      'wage_error2': 'يرجى إدخال أجر صحيح',
      'is_active_question': 'هل العامل نشط؟',
      'is_active_desc': 'إذا كان غير نشط، فلن يظهر في قائمة التتبع اليومي.',
      'update': 'تحديث',
      'delete_worker': 'حذف العامل',
      'worker_updated': 'تم تحديث معلومات العامل.',
      'worker_added': 'تم إضافة عامل جديد بنجاح.',
      'delete_worker_confirm':
          'هل أنت متأكد أنك تريد حذف {name}؟ سيتم حذف جميع السجلات السابقة!',
      'worker_deleted': 'تم حذف العامل بنجاح.',
      'yes_delete': 'نعم، احذف',
      'return_today': 'العودة لليوم',
      'no_active_workers_to_track': 'لا يوجد عمال نشطين لتتبعهم.',
      'worker_count': 'عدد العمال',
      'person': 'شخص',
      'total_daily_wage': 'إجمالي الأجر اليومي',
      'wages_undone': 'تم التراجع عن الأجور.',
      'complete_remaining': 'إكمال المتبقي',
      'remaining_completed_success': 'تم تحديد العمال المتبقين كيوم كامل.',
      'no_alarms': 'لم يتم ضبط أي منبهات بعد',
      'add_new_alarm_desc': 'إضافة منبه جديد لوقت الأجرة',
      'alarm_deleted': 'تم حذف المنبه',
      'alarm_edit': 'تعديل المنبه',
      'delete_alarm': 'حذف المنبه',
      'not_recorded': 'لم يُسجل',
      'earnings': 'الأرباح:',
      'total_work': 'إجمالي العمل:',
      'reset_wages': 'تصفير الأجور',
      'reset_past_wages_title': 'هل تريد تصفير الأجور السابقة؟',
      'reset_past_wages_message':
          'سيتم حذف سجلات الأجور السابقة لليوم. ستبقى بيانات العمال وسجلات اليوم محفوظة. لا يمكن التراجع عن هذا الإجراء.',
      'reset_past_wages_action': 'تصفير السجلات',
      'past_wages_reset': 'تم تصفير السجلات السابقة مع الحفاظ على سجلات اليوم.',
      'past_wages_reset_error': 'تعذر تصفير السجلات. حاول مرة أخرى.',
      'wage_label': 'الأجر اليومي',
      'wage_button': 'يومية',
      'enter_label': 'أدخل التسمية',
      'selected': 'محدد',
      'apply': 'تطبيق',
      'local_ringtone': 'نغمة محلية',
      'preloaded': 'مثبتة مسبقاً',
      'my_ringtones': 'نغماتي',
      'no_custom_music': 'لم تتم إضافة موسيقى مخصصة بعد.',
      'system_sounds': 'المنبهات (أصوات النظام)',
      'ringtones_title': 'النغمات',
      'file_error': 'حدث خطأ أثناء اختيار الملف.',
      'total': 'الإجمالي',
      'day': 'يوم',
      'from_music_app': 'من تطبيق الموسيقى',
      'from_music_app_desc': 'اختر من الأغاني الموجودة على الهاتف',
      'from_file_manager': 'من مدير الملفات',
      'from_file_manager_desc': 'اختر من تطبيق الملفات',
      'alarm_notification_title': '⏰ تنبيه اليومية! ⏰',
      'alarm_notification_body': 'لا تنس تسجيل اليوميات!',
      'stop_alarm': 'إيقاف',
      'snooze_alarm': 'غفوة ١٠ دقائق',
      'am_format': 'ص',
      'pm_format': 'م',
    },
  };
}
