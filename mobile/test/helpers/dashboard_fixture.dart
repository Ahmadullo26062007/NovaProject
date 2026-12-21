/// A realistic GET /dashboard payload (docs/API.md §2.4).
Map<String, Object?> dashboardJson({
  String total = '20111000.00',
  List<Map<String, Object?>>? widgets,
  List<Map<String, Object?>>? tasks,
  List<Map<String, Object?>> insights = const [
    {'type': 'budget_exceeded', 'severity': 'critical', 'text': '«Oziq-ovqat» byudjeti oshib ketdi (104%).', 'data': {}},
  ],
}) {
  Map<String, Object?> task(String id, String title, String status, String priority) => {
    'id': id,
    'title': title,
    'status': status,
    'priority': priority,
    'all_day': true,
    'due_at': null,
  };
  return {
    'date': '2026-12-21',
    'greeting': {'part_of_day': 'afternoon', 'name': 'Demo'},
    'currency': 'UZS',
    'widgets':
        widgets ??
        [
          for (final (i, k) in ['balance', 'month_summary', 'today_tasks', 'upcoming_payments', 'goals', 'habits', 'insights'].indexed)
            {'key': k, 'visible': true, 'order': i + 1},
        ],
    'balance': {
      'total': total,
      'currency': 'UZS',
      'other_currencies': [
        {'currency': 'USD', 'total': '500.00'},
      ],
      'wallets_count': 3,
    },
    'month_summary': {
      'from': '2026-12-01',
      'to': '2026-12-21',
      'currency': 'UZS',
      'income': '9000000.00',
      'expense': '1181000.00',
      'net': '7819000.00',
      'previous_expense': '1574000.00',
      'expense_change_bp': -2496,
    },
    'today_tasks': {
      'total': 3,
      'completed': 1,
      'overdue_count': 2,
      'items':
          tasks ??
          [
            task('t1', 'Hisobotni topshirish', 'pending', 'high'),
            task('t2', 'Kitob o‘qish', 'pending', 'low'),
            task('t3', 'Sport', 'completed', 'medium'),
          ],
    },
    'upcoming_payments': [
      {
        'date': '2026-12-21',
        'kind': 'recurring',
        'id': 'r1',
        'type': 'expense',
        'title': 'Internet',
        'amount': '120000.00',
        'currency': 'UZS',
      },
      {'date': '2026-12-25', 'kind': 'debt', 'id': 'd1', 'type': 'income', 'title': 'Bobur', 'amount': '500000.00', 'currency': 'UZS'},
    ],
    'goals': [
      {
        'id': 'g1',
        'title': 'Noutbuk',
        'target_date': '2027-06-01',
        'color': null,
        'progress': {'percent': 33, 'current': '4000000.00', 'target': '12000000.00', 'currency': 'UZS'},
      },
    ],
    'habits': null,
    'insights': insights,
  };
}
