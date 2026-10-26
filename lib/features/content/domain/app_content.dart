import 'package:intl/intl.dart';

class AppContent {
  const AppContent({
    required this.entries,
    this.version = 'fallback',
    this.locale = 'tr-TR',
  });

  final Map<String, String> entries;
  final String version;
  final String locale;

  factory AppContent.fromRemote({
    required Map<String, dynamic> entries,
    required String version,
    String locale = 'tr-TR',
  }) {
    final validated = <String, String>{};
    for (final entry in entries.entries) {
      final value = entry.value;
      if (!RegExp(r'^[a-z][a-zA-Z0-9_.-]{1,119}$').hasMatch(entry.key) ||
          value is! String ||
          value.trim().isEmpty ||
          value.length > 500) {
        continue;
      }
      final braces =
          RegExp('[{}]').allMatches(value).map((match) => match[0]).join();
      if (braces.replaceAll('{}', '').isNotEmpty) continue;
      validated[entry.key] = value.trim();
    }
    return AppContent(entries: validated, version: version, locale: locale);
  }

  String text(String key) => entries[key] ?? fallback.entries[key] ?? key;

  String format(String key, Map<String, Object> values) {
    var result = text(key);
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value.toString());
    }
    return result;
  }

  String plural(String key, num count) {
    final selected = Intl.plural(
      count,
      one: text('$key.one'),
      other: text('$key.other'),
      locale: locale,
    );
    return selected.replaceAll('{count}', number(count));
  }

  /// A distance in the content locale: "941 m", "4,3 km", "10 km".
  String distance(int meters) => meters < 1000
      ? '${number(meters)} m'
      : '${number(meters / 1000, decimalDigits: meters < 10000 ? 1 : 0)} km';

  String number(num value, {int decimalDigits = 0}) {
    final formatter = NumberFormat.decimalPattern(locale)
      ..minimumFractionDigits = decimalDigits
      ..maximumFractionDigits = decimalDigits;
    return formatter.format(value);
  }

  static const fallback = AppContent(
    entries: {
      'routes.mode.driving': 'Araç',
      'routes.mode.walking': 'Yürüyüş',
      'routes.mode.summary': '{distance} · yaklaşık {duration}',
      'routes.mode.minutes': '{minutes} dk',
      'routes.mode.hours': '{hours} sa {minutes} dk',
      'forceUpdate.title': 'Güncelleme gerekiyor',
      'forceUpdate.message':
          "Wanderlust'un bu sürümü artık desteklenmiyor. Devam etmek için uygulamanın en son sürümünü yükle.",
      'forceUpdate.action': 'Uygulamayı güncelle',
      'forceUpdate.storeHint': "Yeni sürümü App Store'dan yükleyebilirsin.",
      'onboarding.page1.title': 'Dünyayı keşfet,\nanılarını biriktir',
      'onboarding.page1.subtitle': 'Yeni yerler, yeni hikâyeler, daha sen.',
      'onboarding.page2.title': 'Keşfetmeye değer\nyerleri bul',
      'onboarding.page2.subtitle': 'Binlerce noktayı tek haritada keşfet.',
      'onboarding.page3.title': 'Rotanı planla,\nhikâyeni oluştur',
      'onboarding.page3.subtitle': 'Favorilerini kaydet, gezdiklerini hatırla.',
      'onboarding.continue': 'Devam et',
      'onboarding.start': 'Keşfetmeye başla',
      'onboarding.login': 'Zaten hesabım var',
      'auth.login.title': 'Tekrar hoşgeldin',
      'auth.login.subtitle': 'Keşfetmek her zaman güzel.',
      'auth.register.title': 'Yolculuğun burada başlıyor',
      'auth.register.subtitle': 'Keşfet, planla, anılarını biriktir.',
      'auth.avatar.add': 'Profil fotoğrafı ekle (isteğe bağlı)',
      'auth.avatar.change': 'Profil fotoğrafını değiştir',
      'auth.name.label': 'Ad soyad',
      'auth.email.label': 'E-posta adresi',
      'auth.password.label': 'Şifre',
      'auth.password.createLabel': 'Şifre oluştur',
      'auth.password.confirmLabel': 'Şifreyi tekrar gir',
      'auth.forgotPassword': 'Şifremi unuttum?',
      'auth.forgot.title': 'Şifreni yenile',
      'auth.forgot.subtitle':
          'E-posta adresine 6 haneli doğrulama kodu gönderelim.',
      'auth.forgot.sendCode': 'Kodu gönder',
      'auth.forgot.error':
          'Kod gönderilemedi. Bağlantını kontrol edip tekrar dene.',
      'auth.reset.title': 'Yeni şifre oluştur',
      'auth.reset.subtitle': 'E-postana gönderilen kodu ve yeni şifreni gir.',
      'auth.reset.code': 'Doğrulama kodu',
      'auth.reset.newPassword': 'Yeni şifre',
      'auth.reset.action': 'Şifreyi yenile',
      'auth.reset.resend': 'Kodu tekrar gönder',
      'auth.reset.success': 'Şifren yenilendi. Şimdi giriş yapabilirsin.',
      'auth.reset.error': 'Kod geçersiz veya süresi dolmuş.',
      'auth.reset.codeValidation': '6 haneli kodu girin.',
      'auth.reset.passwordValidation':
          'En az 8 karakter, büyük/küçük harf ve rakam kullanın.',
      'auth.validation.passwordMismatch': 'Şifreler eşleşmiyor.',
      'auth.reset.devCode': 'Geliştirme kodu: {code}',
      'auth.verifyRegistration.title': 'E-postanı doğrula',
      'auth.verifyRegistration.subtitle':
          '{email} adresine gönderdiğimiz 6 haneli kodu gir. Hesabın kod doğrulandıktan sonra oluşturulacak.',
      'auth.verifyRegistration.code': 'Doğrulama kodu',
      'auth.verifyRegistration.codeValidation': '6 haneli kodu girin.',
      'auth.verifyRegistration.action': 'Doğrula ve hesabı oluştur',
      'auth.verifyRegistration.resend': 'Kodu tekrar gönder',
      'auth.verifyRegistration.sent': 'Yeni doğrulama kodu gönderildi.',
      'auth.verifyRegistration.devCode': 'Geliştirme kodu: {code}',
      'auth.verifyRegistration.error':
          'Kod geçersiz veya süresi dolmuş. Yeni bir kod isteyebilirsin.',
      'auth.verifyRegistration.deliveryError':
          'Doğrulama e-postası şu anda gönderilemiyor. Lütfen daha sonra tekrar dene.',
      'auth.register.emailExists':
          'Bu e-posta adresiyle daha önce hesap oluşturulmuş.',
      'auth.register.rateLimit':
          'Çok fazla kod istendi. Lütfen bir süre sonra tekrar dene.',
      'auth.login.action': 'Giriş yap',
      'auth.register.action': 'Hesap oluştur',
      'auth.switchToLogin': 'Zaten hesabın var mı? Giriş yap',
      'auth.marketingConsent':
          'Seyahat ipuçları ve ilham veren hikâyeleri almak istiyorum.',
      'routes.title': 'Akıllı Rotalar',
      'routes.subtitle': 'Bulunduğun yere göre gününü planla.',
      'routes.recommendations.title': 'Sana özel rota önerileri',
      'routes.recommendations.subtitle':
          'Yakınlık, tahmini ziyaret süresi ve tema uyumuna göre oluşturuldu.',
      'routes.generatedSubtitle': '{start} çevresinde {description}',
      'routes.start.label': 'BAŞLANGIÇ NOKTASI',
      'routes.currentLocation': 'Konumum',
      'routes.choosePlace': 'Yer Seç',
      'routes.chooseMap': 'Haritadan Seç',
      'navigation.explore': 'Keşfet',
      'navigation.routes': 'Rotalar',
      'navigation.collection': 'Koleksiyonum',
      'navigation.profile': 'Profil',
      'common.cancel': 'Vazgeç',
      'error.generic': 'İşlem tamamlanamadı. Lütfen tekrar deneyin.',
      'error.networkUnavailable':
          'Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin.',
      'error.sessionExpired': 'Oturumun sona erdi. Lütfen tekrar giriş yap.',
      'error.notFound': 'Aradığın içerik bulunamadı.',
      'error.server':
          'Sunucuda bir sorun oluştu. Lütfen daha sonra tekrar dene.',
      'map.searchHint': 'Yer ara... Örn: Eyfel Kulesi',
      'search.title': 'Yer Ara',
      'search.hint': 'Yer, şehir veya kategori ara',
      'search.back': 'Haritaya dön',
      'search.loadError': 'Yerler yüklenemedi',
      'search.emptyTitle': 'Eşleşen yer bulunamadı',
      'search.emptyMessage':
          'Farklı bir isim, şehir veya kategoriyle tekrar deneyebilirsin.',
      'map.welcome': 'Hoşgeldin, {name}',
      'map.clearSearch': 'Aramayı temizle',
      'map.filters': 'Filtreler',
      'map.all': 'Tümü',
      'map.favorites': 'Favoriler',
      'map.visited': 'Gezdiklerim',
      'map.nearby': 'Yakınımdakiler',
      'map.nearbyTitle': 'Yakınımdakiler',
      'map.nearbySubtitle':
          '{count} yer, sana en yakından uzağa doğru sıralandı.',
      'map.nearbyEmpty': 'Seçili filtrelere uyan yer bulunamadı.',
      'auth.country.label': 'Yaşadığın ülke',
      'auth.validation.country': 'Yaşadığın ülkeyi seç.',
      'country.searchHint': 'Ülke ara',
      'profile.countryUpdated': 'Ülken güncellendi.',
      'profile.countryUpdateError': 'Ülke güncellenemedi. Tekrar dene.',
      'smartPlan.button': 'Akıllı plan oluştur',
      'smartPlan.title': 'Akıllı gezi planı',
      'smartPlan.subtitle':
          'Nereye gidiyorsun? Zevkine uyan yerleri seçip günlere bölelim.',
      'smartPlan.destination': 'Nereye?',
      'smartPlan.destinationHint': 'Örn. Fethiye, Kapadokya, Roma',
      'smartPlan.days': 'Kaç gün?',
      'smartPlan.pace': 'Tempo',
      'smartPlan.pace.relaxed': 'Sakin · günde 3 yer',
      'smartPlan.pace.balanced': 'Dengeli · günde 4 yer',
      'smartPlan.pace.packed': 'Yoğun · günde 6 yer',
      'smartPlan.startDate': 'Başlangıç tarihi (isteğe bağlı)',
      'smartPlan.noDate': 'Tarih seçilmedi',
      'smartPlan.dateTaken':
          '{date} zaten gezi planında var. Başka bir başlangıç tarihi seç ya da tarihi boş bırak.',
      'smartPlan.generate': 'Planı oluştur',
      'smartPlan.previewTitle': '{destination} için {days} günlük plan',
      'smartPlan.previewSubtitle':
          'Gezdiğin yerler çıkarıldı, sevdiğin kategoriler öne alındı.',
      'smartPlan.dayTitle': '{day}. Gün · {distance}',
      'smartPlan.dayName': '{destination} · {day}. Gün',
      'smartPlan.apply': 'Planıma ekle',
      'smartPlan.edit': 'Değiştir',
      'smartPlan.applied': '{destination} planı gezi planına eklendi.',
      'smartPlan.lighter':
          'Bu bölgede {count} uygun yer bulundu, plan buna göre hafifletildi.',
      'passport.turkeyTitle': 'Türkiye haritam',
      'passport.turkeyProgress': '{count} / 81 il gezildi',
      'passport.turkeyEmpty':
          'Türkiye\'de gezdiğin yerleri işaretledikçe iller burada boyanacak.',
      'passport.provinceVisited': '{province} · {count} yer gezdin',
      'passport.provinceNotVisited': '{province} · henüz gezmedin',
      'recommend.chip': 'Sana özel',
      'recommend.title': 'Sana özel öneriler',
      'recommend.subtitle': 'Gezdiğin ve favorilediğin yerlere göre seçildi.',
      'recommend.groupReason': '{love}, şunlar da ilgini çekebilir.',
      'recommend.near': '{place} yakınında · {distance}',
      'recommend.emptyMessage':
          'Birkaç yeri gezdim olarak işaretle ya da favorilerine ekle; zevkine göre öneriler burada belirsin.',
      'recommend.love.ancient': 'Antik kentleri ve tarihi yerleri seviyorsun',
      'recommend.love.beach': 'Deniz ve plajları seviyorsun',
      'recommend.love.nature': 'Doğayı seviyorsun',
      'recommend.love.mosque': 'Tarihi ibadethaneleri seviyorsun',
      'recommend.love.castle': 'Kaleleri ve sarayları seviyorsun',
      'recommend.love.waterfall': 'Şelaleleri ve gölleri seviyorsun',
      'recommend.love.museum': 'Müzeleri seviyorsun',
      'recommend.love.city': 'Tarihi şehirleri seviyorsun',
      'recommend.love.surf': 'Sörfü seviyorsun',
      'recommend.love.paragliding': 'Yamaç paraşütünü seviyorsun',
      'recommend.love.balloon': 'Balon turlarını seviyorsun',
      'recommend.love.safari': 'Safari ve off-road maceralarını seviyorsun',
      'recommend.love.rafting': 'Raftingi seviyorsun',
      'recommend.love.diving': 'Dalışı seviyorsun',
      'recommend.love.boat': 'Tekne turlarını seviyorsun',
      'recommend.love.trekking': 'Doğa yürüyüşlerini seviyorsun',
      'recommend.love.adventure': 'Macerayı seviyorsun',
      'map.findLocation': 'Konumumu bul',
      'map.reset': 'Haritayı sıfırla',
      'map.reload': 'Yerleri tekrar yükle',
      'map.unsupported': 'Harita yalnızca Android ve iOS’ta kullanılabilir.',
      'map.clearAll': 'Tümünü temizle',
      'map.category': 'Kategori',
      'map.favoritesOnly': 'Sadece favoriler',
      'map.visitedOnly': 'Ziyaret ettiklerim',
      'map.showResults': 'Sonuçları Göster',
      'map.locationServicesDisabled': 'Konum servisleri kapalı.',
      'map.openSettings': 'Ayarları aç',
      'map.permissionPermanentlyDenied': 'Konum izni kalıcı olarak kapatılmış.',
      'map.openAppSettings': 'Uygulama ayarları',
      'map.permissionDenied': 'Konum izni verilmedi.',
      'map.locationUnavailable': 'Konumuna şu anda ulaşılamadı.',
      'map.myAccount': 'Hesabım',
      'map.openProfile': 'Profil sayfasını aç',
      'collection.title': 'Koleksiyonum',
      'collection.subtitle': 'Keşfettiğin yerler, bir ömür seninle.',
      'collection.favorites': 'Favoriler',
      'collection.visited': 'Ziyaret Edilenler',
      'collection.loadError': 'Koleksiyon yüklenemedi',
      'collection.loadErrorMessage': 'Bağlantını kontrol edip tekrar dene.',
      'collection.emptyVisited': 'Henüz ziyaret eklemedin',
      'collection.emptyFavorites': 'Favorilerin burada birikecek',
      'collection.emptyMessage':
          'Haritadaki yerleri açarak durumunu tek dokunuşla güncelleyebilirsin.',
      'collection.lists': 'Listelerim',
      'lists.new': 'Yeni liste',
      'lists.createTitle': 'Yeni liste oluştur',
      'lists.editTitle': 'Listeyi düzenle',
      'lists.nameLabel': 'Liste adı',
      'lists.namePlaceholder': 'Örn. Ege yaz tatili',
      'lists.emojiLabel': 'Simge',
      'lists.save': 'Kaydet',
      'lists.cancel': 'Vazgeç',
      'lists.edit': 'Düzenle',
      'lists.delete': 'Listeyi sil',
      'lists.deleteConfirmTitle': 'Liste silinsin mi?',
      'lists.deleteConfirm':
          '“{name}” listesi silinecek. İçindeki yerler haritada kalmaya devam eder.',
      'lists.placeCount': '{count} yer',
      'lists.empty': 'Henüz listen yok',
      'lists.emptyMessage':
          '“Ege yaz tatili”, “Kış rotaları” gibi listeler oluşturup yerleri istediğin gibi grupla.',
      'lists.emptyList': 'Bu liste henüz boş',
      'lists.emptyListMessage':
          'Haritada bir yeri açıp “Listeye ekle” ile buraya ekleyebilirsin.',
      'lists.removePlace': 'Listeden çıkar',
      'lists.pickerTitle': 'Listelerine ekle',
      'lists.pickerSubtitle': '{name} hangi listelerde olsun?',
      'lists.added': '{name}, “{list}” listesine eklendi.',
      'lists.removed': '{name}, “{list}” listesinden çıkarıldı.',
      'lists.created': '“{name}” listesi oluşturuldu.',
      'lists.deleted': '“{name}” listesi silindi.',
      'lists.showOnMap': 'Haritada göster',
      'place.addToList': 'Listeye ekle',
      'place.inLists': '{count} listede',
      'profile.title': 'Profil',
      'profile.subtitle': 'Hikayelerin burada birikir.',
      'profile.passport': 'SEYAHAT PASAPORTUM',
      'profile.defaultName': 'Gezgin',
      'profile.level': 'Gezgin Kaşif · Seviye {level}',
      'profile.country': 'Ülke',
      'profile.city': 'Şehir',
      'profile.place': 'Yer',
      'profile.achievements': 'Başarılar',
      'profile.achievement.firstRoute': 'İlk Rota',
      'profile.achievement.historyExplorer': 'Tarih Kaşifi',
      'profile.achievement.fiveCountries': '5 Ülke',
      'passport.title': 'Seyahat Pasaportum',
      'passport.subtitle': 'Keşfettiğin yerler, seni sen yapar.',
      'passport.rank': 'Gezgin Kaşif',
      'passport.level': 'Seviye {level}',
      'passport.xp': '{current} / {target} XP',
      'passport.worldProgress': 'Dünya keşif ilerlemesi',
      'passport.worldProgressMessage':
          'Dünyayı keşfetme yolculuğunda harika gidiyorsun.',
      'passport.visitedCountriesSemantics':
          'Ziyaret edilen {count} ülkeyi gösteren dünya haritası',
      'passport.stamps': 'Pasaport Damgalarım',
      'passport.achievements': 'Başarılarım',
      'passport.emptyStamps':
          'İlk pasaport damgan için haritada ziyaret ettiğin bir yeri işaretle.',
      'passport.achievement.firstPlace': 'İlk Keşif',
      'passport.achievement.firstPlaceDetail': 'İlk yerini ziyaret et',
      'passport.achievement.firstRouteDetail': 'Planına bir durak ekle',
      'passport.achievement.historyDetail': 'Tarihi bir yer ziyaret et',
      'passport.achievement.countriesDetail': '5 ülke ziyaret et',
      'passport.achievement.fivePlaces': 'Keşif Tutkunu',
      'passport.achievement.fivePlacesDetail': '5 yer ziyaret et',
      'passport.achievement.tenPlaces': 'Deneyimli Gezgin',
      'passport.achievement.tenPlacesDetail': '10 yer ziyaret et',
      'passport.achievement.masterPlanner': 'Plan Ustası',
      'passport.achievement.masterPlannerDetail': '5 durağı planına ekle',
      'passport.achievement.natureExplorer': 'Doğa Kaşifi',
      'passport.achievement.natureExplorerDetail':
          'Bir doğa noktası ziyaret et',
      'passport.achievement.seaExplorer': 'Mavi Yolcu',
      'passport.achievement.seaExplorerDetail': 'Bir deniz deneyimi yaşa',
      'passport.achievement.adventurer': 'Macera Peşinde',
      'passport.achievement.adventurerDetail': 'Bir macera noktası ziyaret et',
      'passport.achievement.cityHopper': 'Şehir Gezgini',
      'passport.achievement.cityHopperDetail': '5 farklı şehir ziyaret et',
      'achievement.unlocked': 'YENİ BAŞARI AÇILDI',
      'achievement.share': 'Başarını Paylaş',
      'achievement.shareText':
          'Wanderlust’ta {achievement} başarısını kazandım!',
      'achievement.storyFooter':
          'Daha fazlasını keşfet · wanderlusttravelguide.com',
      'profile.accountInfo': 'Hesap Bilgileri',
      'profile.enabled': 'Açık',
      'profile.disabled': 'Kapalı',
      'profile.privacy': 'Gizlilik ve Güvenlik',
      'profile.privacyDescription':
          'Hesabın ve seyahat verilerin güvenli bağlantı üzerinden saklanır.',
      'profile.privacyPolicy': 'Gizlilik Politikası',
      'profile.termsOfUse': 'Kullanım Koşulları',
      'profile.support': 'Destek',
      'profile.linkOpenError': 'Bağlantı açılamadı. Lütfen tekrar dene.',
      'profile.deleteAccount': 'Hesabımı Sil',
      'profile.deleteAccountTitle': 'Hesabın kalıcı olarak silinsin mi?',
      'profile.deleteAccountMessage':
          'Favorilerin, gezdiğin yerler, gezi planın ve profilin geri alınamaz biçimde silinecek.',
      'profile.mapPreferences': 'Harita Tercihleri',
      'profile.languageRegion': 'Dil ve Bölge',
      'profile.languageValue': 'Türkçe',
      'profile.languageDescription':
          'Şu anda desteklenen uygulama dili Türkçe.',
      'language.turkish': 'Türkçe',
      'language.english': 'İngilizce',
      'profile.theme': 'Tema',
      'profile.themeValue': 'Koyu Tema',
      'profile.theme.system': 'Sistem ayarı',
      'profile.theme.light': 'Açık tema',
      'profile.theme.dark': 'Koyu tema',
      'profile.logout': 'Çıkış Yap',
      'profile.comingSoon': 'Bu ayar yakında kullanılabilir olacak.',
      'profile.photoPickerError':
          'Fotoğraf seçici açılamadı. Uygulamayı tamamen kapatıp yeniden açın.',
      'profile.photoTooLarge': 'Fotoğraf en fazla 5 MB olabilir.',
      'profile.photoUpdated': 'Profil fotoğrafı güncellendi.',
      'profile.photoUploadError': 'Fotoğraf yüklenemedi: {error}',
      'profile.email': 'E-posta',
      'profile.logoutTitle': 'Çıkış yapılsın mı?',
      'profile.logoutMessage': 'Bu cihazdaki oturumun kapatılacak.',
      'profile.changePhoto': 'Profil fotoğrafını değiştir',
      'place.visited': 'Ziyaret edildi',
      'place.favorite': 'Favori',
      'place.experience': 'Özel deneyim',
      'place.travelerTip': 'Gezgin ipucu',
      'place.markVisited': 'Ziyaret Ettim',
      'place.addToRoute': 'Plana Ekle',
      'place.removeFromRoute': 'Plandan Çıkar',
      'place.addedToPlan': '{name}, {day} planına eklendi.',
      'place.choosePlanDaySubtitle':
          '{name} için bir gezi günü seç ya da yeni bir gün ekle.',
      'place.removedFromRoute': '{name} gezi planından çıkarıldı.',
      'place.share': '{name}, {city} — Wanderlust ile keşfet!',
      'routes.loadError': 'Rotalar oluşturulamadı',
      'routes.myPlan.title': 'Gezi Planım',
      'routes.myPlan.subtitle':
          'Tarihlerini seç, duraklarını sırala ve günlük rotanı navigasyonda aç.',
      'routes.myPlan.empty': 'Henüz planına eklenmiş bir yer yok.',
      'routes.myPlan.emptyDay': 'Bu güne henüz bir durak eklenmedi.',
      'routes.myPlan.remove': 'Plandan çıkar',
      'routes.myPlan.addDay': 'Tarihli gün ekle',
      'routes.myPlan.dayName': '{day}. Gün',
      'routes.myPlan.selectDate': 'Gezi tarihi seç',
      'routes.myPlan.plannedFor': '{date} için planlandı',
      'routes.myPlan.dateNotSet': 'Tarih seçilmedi',
      'routes.myPlan.dateAlreadyUsed': 'Bu tarih planında zaten bulunuyor.',
      'routes.myPlan.addPlace': 'Bu güne yer ekle',
      'routes.myPlan.deleteDay': 'Günü sil',
      'routes.myPlan.moveToDay': 'Başka güne taşı',
      'routes.myPlan.navigateDay': 'Günün rotasını aç',
      'routes.share.button': 'Planımı paylaş',
      'routes.share.title': 'Planını paylaş',
      'routes.share.description':
          'Bağlantıyı açan herkes planını uygulama olmadan da web\'de haritayla görebilir. Planında yaptığın değişiklikler bağlantıya otomatik yansır.',
      'routes.share.message': 'Gezi planıma göz at: {url}',
      'routes.share.action': 'Bağlantıyı paylaş',
      'routes.share.copy': 'Bağlantıyı kopyala',
      'routes.share.copied': 'Bağlantı kopyalandı.',
      'routes.share.revoke': 'Paylaşımı durdur',
      'routes.share.revoked':
          'Paylaşım durduruldu. Eski bağlantı artık açılmayacak.',
      'routes.share.retry': 'Tekrar dene',
      'routes.shared.screenTitle': 'Paylaşılan plan',
      'routes.shared.title': '{name} bir gezi planı paylaştı',
      'routes.shared.titleAnonymous': 'Paylaşılan gezi planı',
      'routes.shared.summary': '{days} gün · {stops} durak',
      'routes.shared.emptyTitle': 'Bu plan şimdilik boş',
      'routes.shared.emptyMessage':
          'Henüz durak eklenmemiş. Daha sonra tekrar bak.',
      'routes.shared.notFoundTitle': 'Bu bağlantı artık geçerli değil',
      'routes.shared.notFoundMessage':
          'Plan paylaşımdan kaldırılmış olabilir. Plan sahibinden yeni bir bağlantı iste.',
      'packing.title': 'Akıllı Bavul',
      'packing.subtitle':
          'Gezi planındaki duraklara göre hazırlanan kişisel kontrol listen.',
      'packing.cardSubtitle': 'Rota kategorilerine özel hazırlık önerileri',
      'packing.cardProgress': '{done}/{total} eşya hazır',
      'packing.routeCategories': 'Rota kategorileri',
      'packing.progress': 'Hazırlık durumu',
      'packing.progressValue': '%{percent} ({done}/{total})',
      'packing.addItem': 'Özel eşya ekle',
      'packing.addHint': 'Ör: Güneş gözlüğü',
      'packing.add': 'Ekle',
      'packing.reset': 'Sıfırla',
      'packing.clearCompleted': 'Hazır olanları temizle',
      'packing.loadError': 'Bavul listesi yüklenemedi',
      'packing.tag.personal': 'Kişisel',
      'packing.item.base-documents': 'Kimlik / Pasaport & Ehliyet',
      'packing.tag.base-documents': 'Temel Belge',
      'packing.item.base-powerbank': 'Taşınabilir Şarj Cihazı',
      'packing.tag.base-powerbank': 'Elektronik',
      'packing.item.base-health': 'Kişisel İlaç & İlk Yardım',
      'packing.tag.base-health': 'Sağlık',
      'packing.item.trip-sunscreen': 'Güneş Kremi',
      'packing.tag.trip-sunscreen': 'Bakım',
      'packing.item.trip-swimwear': 'Mayo & Hızlı Kuruyan Havlu',
      'packing.tag.trip-swimwear': 'Giyim',
      'packing.item.trip-water': 'Matara & Su',
      'packing.tag.trip-water': 'Ekipman',
      'packing.item.trip-raincoat': 'İnce Yağmurluk',
      'packing.tag.trip-raincoat': 'Giyim',
      'packing.item.trip-walking-shoes': 'Rahat Yürüyüş Ayakkabısı',
      'packing.tag.trip-walking-shoes': 'Giyim',
      'packing.item.trip-sport-clothes': 'Hareket Rahatlığı Sağlayan Kıyafet',
      'packing.tag.trip-sport-clothes': 'Giyim',
      'routes.tab.routes': 'Rota Önerileri',
      'routes.tab.plan': 'Gezi Planım',
      'routes.emptyTitle': 'Bu bölgede rota bulunamadı',
      'routes.emptyMessage': 'Başka bir başlangıç noktası seçmeyi deneyin.',
      'routes.noStartTitle': 'Başlangıç noktası seçilmedi',
      'routes.noStartMessage':
          'Konumunu kullanabilir, bir yer seçebilir veya haritadan işaretleyebilirsin.',
      'routes.locationServicesDisabled': 'Konum servisleri kapalı.',
      'routes.permissionDenied': 'Konum izni verilmedi.',
      'routes.currentLocationName': 'Bulunduğum Konum',
      'routes.mapPicker.noSelection':
          'Başlangıç için haritada bir noktaya dokun.',
      'routes.smartInfo':
          'Akıllı öneri motoru en yakın durakları, gezi sürelerini ve yol mesafesini dengeleyerek günübirlik rotalar hazırlar.',
      'routes.stopCount': '{count} durak',
      'routes.stopCount.one': '{count} durak',
      'routes.stopCount.other': '{count} durak',
      'routes.hours': '{hours} saat',
      'routes.visitHours': '{hours} saat gezi',
      'routes.distanceKm': '{distance} km',
      'routes.approxDistanceKm': '~{distance} km',
      'routes.flow': 'Rota akışı',
      'routes.startSubtitle': 'Rotanın başlangıç noktası',
      'routes.openMap': 'Rotayı Haritada Aç',
      'routes.preview.title': 'Günün Rotası',
      'routes.preview.description':
          'Duraklar ziyaret sırasına göre haritada gösteriliyor.',
      'routes.preview.openFullscreen': 'Haritayı Tam Ekran Aç',
      'routes.addAllToPlan': 'Tüm Durakları Planıma Ekle',
      'routes.choosePlanDay': 'Hangi güne ekleyelim?',
      'routes.choosePlanDaySubtitle':
          'Rotadaki tüm durakların ekleneceği gezi gününü seç.',
      'routes.addedAllToPlan': '{count} durak gezi planına eklendi.',
      'routes.addedAllToPlan.one': '{count} durak gezi planına eklendi.',
      'routes.addedAllToPlan.other': '{count} durak gezi planına eklendi.',
      'routes.mapOpenError': 'Harita uygulaması açılamadı.',
      'routes.picker.title': 'Başlangıç yeri seç',
      'routes.picker.searchHint': 'Yer veya şehir ara',
      'routes.mapPicker.title': 'Başlangıç Noktasını Seç',
      'routes.mapPicker.instruction':
          'Başlangıç yapmak istediğin noktaya dokun.',
      'routes.mapPicker.selectedName': 'Haritada Seçilen Nokta',
      'routes.mapPicker.usePoint': 'Bu Noktayı Kullan',
      'routes.mapPicker.markerTitle': 'Başlangıç Noktası',
      'routes.mapPicker.markerSubtitle': 'Akıllı rotalar buradan başlayacak',
      'routes.mapPicker.unsupported': 'Harita bu platformda kullanılamıyor.',
      'routes.defaultStartName': 'Fethiye Merkez',
      'routes.template.nearby.title': 'Yakın Çevre Öne Çıkanlar',
      'routes.template.nearby.description':
          'En yakın ve farklı türdeki popüler keşif noktaları',
      'routes.template.history.title': 'Tarih & Antik Kent Rotası',
      'routes.template.history.description':
          'Yakındaki tarihi uygarlıklar, müzeler ve kalıntılar',
      'routes.template.sea.title': 'Deniz & Plaj Kaçamağı',
      'routes.template.sea.description':
          'Yakındaki koylar, plajlar ve mavi yolculuk durakları',
      'routes.template.nature.title': 'Doğa & Şelale Rotası',
      'routes.template.nature.description':
          'Dağlar, göller, yürüyüşler ve doğa manzaraları',
      'routes.template.culture.title': 'Kale & Kültür Gezisi',
      'routes.template.culture.description':
          'Kaleler, saraylar, ibadet yapıları ve şehir kültürü',
      'routes.template.adventure.title': 'Macera Rotası',
      'routes.template.adventure.description':
          'Adrenalin, spor ve sıra dışı deneyim durakları',
      'auth.validation.name': 'En az 2 karakter girin.',
      'auth.validation.email': 'Geçerli bir e-posta girin.',
      'auth.validation.passwordRequired': 'Şifrenizi girin.',
      'auth.validation.passwordLength': 'Şifre en az 8 karakter olmalı.',
      'auth.validation.passwordUppercase': 'En az bir büyük harf kullanın.',
      'auth.validation.passwordLowercase': 'En az bir küçük harf kullanın.',
      'auth.validation.passwordNumber': 'En az bir rakam kullanın.',
      'auth.passwordResetSoon':
          'Şifre yenileme bağlantısı yakında e-postana gönderilebilecek.',
      'auth.photoPickerError':
          'Fotoğraf seçici açılamadı. Uygulamayı tamamen kapatıp yeniden açın.',
      'auth.photoTooLarge': 'Profil fotoğrafı en fazla 5 MB olabilir.',
      'auth.passwordStrong': 'Güçlü şifre',
      'auth.passwordHint': 'En az 8 karakter, büyük-küçük harf ve rakam',
      'category.ancient': 'Tarihi',
      'category.beach': 'Deniz & Plaj',
      'category.nature': 'Doğal',
      'category.mosque': 'Dini',
      'category.castle': 'Kale & Saray',
      'category.waterfall': 'Su & Göl',
      'category.museum': 'Müze',
      'category.city': 'Tarihi Şehir',
      'category.surf': 'Sörf & Kitesurf',
      'category.paragliding': 'Yamaç Paraşütü',
      'category.balloon': 'Balon Seyri',
      'category.safari': 'Jeep & ATV Safari',
      'category.rafting': 'Rafting & Kano',
      'category.diving': 'Dalış & Su Altı',
      'category.boat': 'Tekne & Mavi Tur',
      'category.trekking': 'Trekking & Yürüyüş',
      'category.adventure': 'Diğer Macera',
    },
  );
}
