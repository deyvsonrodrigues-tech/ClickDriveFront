/// Formatação de datas e horas em português, sem dependências externas.
class Formatos {
  Formatos._();

  static const _dias = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
  static const _meses = [
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
  ];

  static String _dois(int n) => n.toString().padLeft(2, '0');

  /// 26/11
  static String diaMes(DateTime d) => '${_dois(d.day)}/${_dois(d.month)}';

  /// 26/11/2026
  static String data(DateTime d) => '${diaMes(d)}/${d.year}';

  /// 14:00
  static String hora(DateTime d) => '${_dois(d.hour)}:${_dois(d.minute)}';

  /// Qui, 26 de nov
  static String diaSemana(DateTime d) =>
      '${_dias[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';

  /// Qui, 26/11 · 14:00
  static String diaHora(DateTime d) =>
      '${_dias[d.weekday - 1]}, ${diaMes(d)} · ${hora(d)}';
}
