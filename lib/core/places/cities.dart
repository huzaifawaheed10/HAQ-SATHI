/// A city people can choose from a list. It is stored by its English name, so
/// that a citizen and a lawyer who chose it in different languages match.
/// [lat] and [lng] are its centre, from GeoNames (CC BY 4.0, see README.md).
typedef City = ({String en, String ur, double lat, double lng});

/// The provincial capitals, Islamabad and other large cities, A to Z by the
/// English name. A city that is not here can be typed.
const cities = <City>[
  (en: 'Abbottabad', ur: 'ایبٹ آباد', lat: 34.146, lng: 73.212),
  (en: 'Bahawalpur', ur: 'بہاولپور', lat: 29.398, lng: 71.675),
  (en: 'Bannu', ur: 'بنوں', lat: 32.985, lng: 70.604),
  (en: 'Charsadda', ur: 'چارسدہ', lat: 34.148, lng: 71.741),
  (en: 'Dera Ismail Khan', ur: 'ڈیرہ اسماعیل خان', lat: 31.831, lng: 70.902),
  (en: 'Faisalabad', ur: 'فیصل آباد', lat: 31.416, lng: 73.09),
  (en: 'Gilgit', ur: 'گلگت', lat: 35.919, lng: 74.312),
  (en: 'Gujranwala', ur: 'گوجرانوالہ', lat: 32.156, lng: 74.187),
  (en: 'Hyderabad', ur: 'حیدرآباد', lat: 25.397, lng: 68.377),
  (en: 'Islamabad', ur: 'اسلام آباد', lat: 33.721, lng: 73.043),
  (en: 'Karachi', ur: 'کراچی', lat: 24.861, lng: 67.01),
  (en: 'Kohat', ur: 'کوہاٹ', lat: 33.582, lng: 71.449),
  (en: 'Lahore', ur: 'لاہور', lat: 31.558, lng: 74.351),
  (en: 'Larkana', ur: 'لاڑکانہ', lat: 27.559, lng: 68.212),
  (en: 'Mansehra', ur: 'مانسہرہ', lat: 34.33, lng: 73.197),
  (en: 'Mardan', ur: 'مردان', lat: 34.198, lng: 72.05),
  (en: 'Mingora', ur: 'مینگورہ', lat: 34.78, lng: 72.363),
  // "New Mirpur City" in GeoNames.
  (en: 'Mirpur', ur: 'میرپور', lat: 33.148, lng: 73.752),
  (en: 'Multan', ur: 'ملتان', lat: 30.197, lng: 71.478),
  (en: 'Muzaffarabad', ur: 'مظفرآباد', lat: 34.37, lng: 73.471),
  (en: 'Nowshera', ur: 'نوشہرہ', lat: 34.016, lng: 71.981),
  (en: 'Peshawar', ur: 'پشاور', lat: 34.008, lng: 71.578),
  (en: 'Quetta', ur: 'کوئٹہ', lat: 30.184, lng: 67.001),
  (en: 'Rawalpindi', ur: 'راولپنڈی', lat: 33.597, lng: 73.048),
  (en: 'Sargodha', ur: 'سرگودھا', lat: 32.086, lng: 72.674),
  (en: 'Sialkot', ur: 'سیالکوٹ', lat: 32.493, lng: 74.531),
  (en: 'Sukkur', ur: 'سکھر', lat: 27.703, lng: 68.859),
  (en: 'Swabi', ur: 'صوابی', lat: 34.12, lng: 72.47),
];

/// The city of the list that [name] stands for, in English or in Urdu. Capital
/// letters and spaces do not count. Null for any other city.
City? cityNamed(String? name) {
  String key(String value) => value.replaceAll(RegExp(r'\s'), '').toLowerCase();
  final wanted = key(name ?? '');
  if (wanted.isEmpty) return null;
  for (final city in cities) {
    if (key(city.en) == wanted || key(city.ur) == wanted) return city;
  }
  return null;
}

/// [stored] as people read it: a city of the list in their language, any other
/// one as it was typed.
String cityLabel(String stored, {required bool urdu}) {
  final city = cityNamed(stored);
  if (city == null) return stored.trim();
  return urdu ? city.ur : city.en;
}

/// What to store for a [typed] city: the English name for one of the list, also
/// when it was typed in Urdu.
String cityToStore(String typed) => cityNamed(typed)?.en ?? typed.trim();
