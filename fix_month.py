import sys

with open('lib/pages/dashboard_page.dart', 'r', encoding='utf-8') as f:
    dash = f.read()

old_func = """  String _getMonthName(int month) {
    const months = [
      'Ýanwar / Янв', 'Fewral / Фев', 'Mart / Мар', 'Aprel / Апр', 'Maý / Май', 'Iýun / Июн',
      'Iýul / Июл', 'Awgust / Авг', 'Sentýabr / Сен', 'Oktýabr / Окт', 'Noýabr / Ноя', 'Dekabr / Дек'
    ];
    return months[month - 1];
  }"""

new_func = """  String _getMonthName(int month, String lang) {
    if (lang == 'ru') {
      const months = ['Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн', 'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'];
      return months[month - 1];
    } else if (lang == 'tr') {
      const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
      return months[month - 1];
    }
    const months = ['Ýanwar', 'Fewral', 'Mart', 'Aprel', 'Maý', 'Iýun', 'Iýul', 'Awgust', 'Sentýabr', 'Oktýabr', 'Noýabr', 'Dekabr'];
    return months[month - 1];
  }"""

dash = dash.replace(old_func, new_func)
dash = dash.replace("_getMonthName(DateTime.now().month)", "_getMonthName(DateTime.now().month, lang)")

with open('lib/pages/dashboard_page.dart', 'w', encoding='utf-8') as f:
    f.write(dash)
