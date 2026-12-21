import 'fake_backend.dart';

Map<String, Object?> goalJson(
  String id,
  String title, {
  String type = 'financial',
  String status = 'active',
  String mode = 'amount',
  String? target = '10000000.00',
  String? current = '2500000.00',
  String currency = 'UZS',
  String? walletId = 'w-save',
  int percent = 25,
  String? targetDate = '2027-06-30',
  Map<String, Object?>? pace = const {'days_left': 191, 'overdue': false, 'on_track': true, 'required_per_month': '1171429.00'},
  List<Map<String, Object?>> milestones = const [],
  int milestonesDone = 0,
  String color = '#6366F1',
}) => {
  'id': id,
  'title': title,
  'description': null,
  'type': type,
  'status': status,
  'progress_mode': mode,
  'target_amount': mode == 'amount' ? target : null,
  'current_amount': current,
  'currency': mode == 'amount' ? currency : null,
  'wallet_id': mode == 'amount' ? walletId : null,
  'manual_progress': 0,
  'starts_on': '2026-12-01',
  'target_date': targetDate,
  'color': color,
  'icon': null,
  'progress': {
    'percent': percent,
    'mode': mode,
    'current': mode == 'amount' ? current : null,
    'target': mode == 'amount' ? target : null,
    'currency': mode == 'amount' ? currency : null,
    'target_reached': percent >= 100,
    'milestones': {'total': milestones.length, 'completed': milestonesDone},
    'tasks': {'total': 0, 'completed': 0},
    'pace': status == 'active' ? pace : null,
  },
  'milestones': milestones,
  'revision': 4,
};

Map<String, Object?> milestoneJson(String id, String title, {bool done = false}) => {
  'id': id,
  'goal_id': 'g',
  'title': title,
  'target_date': null,
  'is_completed': done,
  'sort_order': 0,
};

Map<String, Object?> walletsOk() => ok(
  [
    {
      'id': 'w-card',
      'name': 'Uzcard',
      'type': 'card',
      'currency': 'UZS',
      'balance': '14820000.00',
      'initial_balance': '0.00',
      'include_in_total': true,
      'is_archived': false,
    },
    {
      'id': 'w-save',
      'name': 'Jamg‘arma',
      'type': 'savings',
      'currency': 'UZS',
      'balance': '2500000.00',
      'initial_balance': '0.00',
      'include_in_total': true,
      'is_archived': false,
    },
    {
      'id': 'w-usd',
      'name': 'Dollar',
      'type': 'cash',
      'currency': 'USD',
      'balance': '500.00',
      'initial_balance': '0.00',
      'include_in_total': true,
      'is_archived': false,
    },
  ],
  {
    'totals': [
      {'currency': 'UZS', 'total': '17320000.00'},
    ],
  },
);
