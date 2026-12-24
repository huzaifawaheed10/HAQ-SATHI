/// A city people can choose from a list. It is stored by its English name, so
/// that a citizen and a lawyer who chose it in different languages match.
typedef City = ({String en, String ur});

/// The provincial capitals, Islamabad and other large cities, A to Z by the
/// English name. A city that is not here can be typed.
const cities = <City>[
  (en: 'Abbottabad', ur: 'ایبٹ آباد'),
  (en: 'Bahawalpur', ur: 'بہاولپور'),
  (en: 'Bannu', ur: 'بنوں'),
  (en: 'Charsadda', ur: 'چارسدہ'),
  (en: 'Dera Ismail Khan', ur: 'ڈیرہ اسماعیل خان'),
  (en: 'Faisalabad', ur: 'فیصل آباد'),
  (en: 'Gilgit', ur: 'گلگت'),
  (en: 'Gujranwala', ur: 'گوجرانوالہ'),
  (en: 'Hyderabad', ur: 'حیدرآباد'),
  (en: 'Islamabad', ur: 'اسلام آباد'),
  (en: 'Karachi', ur: 'کراچی'),
  (en: 'Kohat', ur: 'کوہاٹ'),
  (en: 'Lahore', ur: 'لاہور'),
  (en: 'Larkana', ur: 'لاڑکانہ'),
  (en: 'Mansehra', ur: 'مانسہرہ'),
  (en: 'Mardan', ur: 'مردان'),
  (en: 'Mingora', ur: 'مینگورہ'),
  (en: 'Mirpur', ur: 'میرپور'),
  (en: 'Multan', ur: 'ملتان'),
  (en: 'Muzaffarabad', ur: 'مظفرآباد'),
  (en: 'Nowshera', ur: 'نوشہرہ'),
  (en: 'Peshawar', ur: 'پشاور'),
  (en: 'Quetta', ur: 'کوئٹہ'),
  (en: 'Rawalpindi', ur: 'راولپنڈی'),
  (en: 'Sargodha', ur: 'سرگودھا'),
  (en: 'Sialkot', ur: 'سیالکوٹ'),
  (en: 'Sukkur', ur: 'سکھر'),
  (en: 'Swabi', ur: 'صوابی'),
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
