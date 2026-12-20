
import 'package:material_ui/material_ui.dart';

import '../services/activity_data_service.dart';

const Color activityForest = Color(0xFF123C32);
const Color activityEmerald = Color(0xFF16845B);
const Color activityGold = Color(0xFFD9AD59);
const Color activityCream = Color(0xFFFFF8E9);

const List<String> activityPrayerNames = [
  'FAJR',
  'ZUHR',
  'ASR',
  'MAGHRIB',
  'ISHA',
];

String activityDateLabel(DateTime date) {
  const months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

Widget activityStat(String title, String value) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: activityEmerald,
              fontWeight: FontWeight.bold,
              fontSize: 25,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}


// ============================================================
// 1. PROGRESS SCREEN
// ============================================================

class ProgressScreen extends StatefulWidget {
  final String profileCode;

  const ProgressScreen({
    super.key,
    required this.profileCode,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _service = ActivityDataService();

  ProgressPeriod _period = ProgressPeriod.weekly;
  late Future<ProgressSnapshot> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = _service.loadProgress(
      profileCode: widget.profileCode,
      period: _period,
    );
  }

  void _changePeriod(ProgressPeriod period) {
    setState(() {
      _period = period;
      _load();
    });
  }

  Widget _summaryCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: activityEmerald,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreBar(ProgressBar bar) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          SizedBox(
            width: 57,
            child: Text(
              bar.label,
              style: const TextStyle(
                color: activityForest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (bar.score / 100).clamp(0.0, 1.0),
                minHeight: 11,
                backgroundColor: Colors.black12,
                valueColor: const AlwaysStoppedAnimation(
                  activityEmerald,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 35,
            child: Text(
              '${bar.score}',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: activityForest,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressContent(ProgressSnapshot data) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Your Salah Progress',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: activityForest,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Track your consistency and daily prayer performance.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),

        Wrap(
          spacing: 7,
          children: [
            for (final period in ProgressPeriod.values)
              ChoiceChip(
                label: Text(period.name.toUpperCase()),
                selected: _period == period,
                onSelected: (_) => _changePeriod(period),
                selectedColor: activityEmerald.withValues(alpha: 0.18),
              ),
          ],
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [activityForest, activityEmerald],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TOTAL EARNED POINTS',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${data.totalEarnedPoints}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${data.totalCompletedPrayers} prayers completed in this period',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            _summaryCard(
              'Average daily score',
              '${data.averageDailyScore}/100',
            ),
            const SizedBox(width: 10),
            _summaryCard(
              'Fully completed days',
              '${data.fullyCompletedDays}',
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _summaryCard(
              'Tracked days',
              '${data.trackedDays}',
            ),
            const SizedBox(width: 10),
            _summaryCard(
              'Period days',
              '${data.periodDays}',
            ),
          ],
        ),

        const SizedBox(height: 24),

        const Text(
          'Prayer-wise Completion',
          style: TextStyle(
            color: activityForest,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),

        const SizedBox(height: 15),

        for (final prayer in activityPrayerNames)
          _scoreBar(
            ProgressBar(
              label: prayer,
              score: data.periodDays <= 0
                  ? 0
                  : ((data.prayerCounts[prayer] ?? 0) *
                          ActivityDataService.prayerPoints[prayer]! *
                          100 /
                          (data.periodDays *
                              ActivityDataService.prayerPoints[prayer]!))
                      .round()
                      .clamp(0, 100),
            ),
          ),

        const SizedBox(height: 15),

        const Text(
          'Performance Overview',
          style: TextStyle(
            color: activityForest,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),

        const SizedBox(height: 15),

        for (final bar in data.chartBars) _scoreBar(bar),

        const SizedBox(height: 20),

        const Text(
          'All-Time Statistics',
          style: TextStyle(
            color: activityForest,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _summaryCard(
              'Total completed prayers',
              '${data.allTimeCompletedPrayers}',
            ),
            const SizedBox(width: 10),
            _summaryCard(
              'Overall Salah score',
              '${data.allTimeScore}',
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _summaryCard(
              'Calendar days',
              '${data.allTimeDays}',
            ),
            const SizedBox(width: 10),
            _summaryCard(
              'Roza days',
              '${data.rozaDays}',
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _summaryCard(
              'Taraveeh nights',
              '${data.taraveehNights}',
            ),
            const SizedBox(width: 10),
            _summaryCard(
              'Fully completed days',
              '${data.fullyCompletedDays}',
            ),
          ],
        ),

        const SizedBox(height: 20),

        const Text(
          'Roza and Taraveeh records are tracked separately '
          'and never add to Salah points.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: activityCream,
      appBar: AppBar(
        title: const Text('Progress'),
        backgroundColor: activityForest,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => setState(_load),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<ProgressSnapshot>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: activityEmerald,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load progress.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('No progress available.'));
          }

          return _progressContent(snapshot.data!);
        },
      ),
    );
  }
}


// ============================================================
// 2. MONTHLY CALENDAR
// ============================================================

class CalendarScreen extends StatefulWidget {
  final String profileCode;

  const CalendarScreen({
    super.key,
    required this.profileCode,
  });

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _service = ActivityDataService();

  late DateTime _month;
  late Future<CalendarMonthSnapshot> _future;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _load();
  }

  void _load() {
    _future = _service.loadCalendarMonth(
      profileCode: widget.profileCode,
      month: _month,
    );
  }

  void _changeMonth(int amount) {
    setState(() {
      _month = DateTime(_month.year, _month.month + amount, 1);
      _load();
    });
  }

  Future<void> _showDayDetails(
    DateTime date,
    CalendarDaySummary? summary,
  ) async {
    final data = summary ?? CalendarDaySummary();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(activityDateLabel(date)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Salah score: ${data.score}/100',
                  style: const TextStyle(
                    color: activityEmerald,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                for (final prayer in activityPrayerNames)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(prayer),
                        Icon(
                          data.prayers[prayer] == true
                              ? Icons.check_circle
                              : Icons.cancel_outlined,
                          color: data.prayers[prayer] == true
                              ? activityEmerald
                              : Colors.black38,
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 22),
                Text(
                  'Roza: ${data.roza ? "Completed" : "Not marked"}',
                ),
                const SizedBox(height: 5),
                Text(
                  'Taraveeh: ${data.taraveeh ? "Completed" : "Not marked"}',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Calendar records are read-only. Change today’s '
                  'Salah attendance from the Home dashboard.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _dayCell(
    DateTime date,
    CalendarDaySummary? summary,
  ) {
    final today = DateTime.now();
    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    final isFuture = DateTime(
      date.year,
      date.month,
      date.day,
    ).isAfter(DateTime(today.year, today.month, today.day));

    final score = summary?.score ?? 0;

    final background = isFuture
        ? Colors.grey.shade100
        : score >= 100
            ? activityEmerald
            : score > 0
                ? activityEmerald.withValues(alpha: 0.18)
                : Colors.white;

    final textColor = score >= 100 && !isFuture
        ? Colors.white
        : activityForest;

    return InkWell(
      onTap: () => _showDayDetails(date, summary),
      borderRadius: BorderRadius.circular(11),
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isToday ? activityGold : Colors.black12,
            width: isToday ? 2 : 0.7,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              isFuture ? '—' : '$score',
              style: TextStyle(
                color: textColor,
                fontSize: 10,
              ),
            ),
            if (summary?.roza == true ||
                summary?.taraveeh == true)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (summary?.roza == true)
                    const Text(
                      'R',
                      style: TextStyle(
                        color: Colors.teal,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  if (summary?.taraveeh == true)
                    const Text(
                      ' T',
                      style: TextStyle(
                        color: Colors.deepPurple,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _calendarContent(CalendarMonthSnapshot data) {
    final firstWeekday = DateTime(
      _month.year,
      _month.month,
      1,
    ).weekday - 1;

    final daysInMonth = DateTime(
      _month.year,
      _month.month + 1,
      0,
    ).day;

    final totalCells = ((firstWeekday + daysInMonth + 6) ~/ 7) * 7;

    const weekdays = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
    ];

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    return ListView(
      padding: const EdgeInsets.all(17),
      children: [
        Text(
          '${months[_month.month - 1]} ${_month.year}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: activityForest,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            for (final day in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 10),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: totalCells,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 6,
            mainAxisSpacing: 7,
            childAspectRatio: 0.82,
          ),
          itemBuilder: (context, index) {
            final day = index - firstWeekday + 1;

            if (day < 1 || day > daysInMonth) {
              return const SizedBox.shrink();
            }

            final date = DateTime(_month.year, _month.month, day);
            final key = _service.dateKey(date);

            return _dayCell(date, data.days[key]);
          },
        ),

        const SizedBox(height: 22),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Calendar Guide',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: activityForest,
                ),
              ),
              SizedBox(height: 12),
              Text('Green: 100-point Salah day'),
              Text('Light green: Partial Salah completion'),
              Text('Grey: Future date'),
              Text('R: Roza completed'),
              Text('T: Taraveeh completed'),
              SizedBox(height: 9),
              Text(
                'Tap a date to view its attendance. Historical '
                'records are read-only.',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: activityCream,
      appBar: AppBar(
        backgroundColor: activityForest,
        foregroundColor: Colors.white,
        title: const Text('Prayer Calendar'),
        actions: [
          IconButton(
            onPressed: () => _changeMonth(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            onPressed: () => _changeMonth(1),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      body: FutureBuilder<CalendarMonthSnapshot>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: activityEmerald,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Calendar could not load:\n${snapshot.error}'),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('No calendar records.'));
          }

          return _calendarContent(snapshot.data!);
        },
      ),
    );
  }
}


// ============================================================
// 3. RAMADAN SCREEN
// ============================================================

class RamadanScreen extends StatefulWidget {
  final String profileCode;

  const RamadanScreen({
    super.key,
    required this.profileCode,
  });

  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  final _service = ActivityDataService();

  late Future<RamadanSnapshot> _future;

  DateTime? _startDate;
  int? _days;

  String? _selectedActivity;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = _service.loadRamadan(
      profileCode: widget.profileCode,
    );
  }

  Future<void> _refresh() async {
    setState(_load);
    await _future;
  }

  Future<void> _chooseStartDate(
    RamadanSnapshot snapshot,
  ) async {
    final now = DateTime.now();
    final initial = _startDate ??
        snapshot.startDate ??
        now.add(const Duration(days: 60));

    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 4, 12, 31),
      helpText: 'Confirm the first day of Ramadan',
    );

    if (selected == null || !mounted) return;

    final start = DateTime(
      selected.year,
      selected.month,
      selected.day,
    );

    final length = _days ?? snapshot.days;

    setState(() {
      _saving = true;
      _startDate = start;
      _days = length;
    });

    try {
      await _service.saveRamadanCalendar(
        profileCode: widget.profileCode,
        countryCode: snapshot.countryCode,
        startDate: start,
        days: length,
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
        _load();
      });

      await _future;
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _message('Could not save Ramadan date: $error');
    }
  }

  Future<void> _saveLength(
    RamadanSnapshot snapshot,
    DateTime start,
    int length,
  ) async {
    setState(() {
      _saving = true;
      _days = length;
    });

    try {
      await _service.saveRamadanCalendar(
        profileCode: widget.profileCode,
        countryCode: snapshot.countryCode,
        startDate: start,
        days: length,
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
        _load();
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _message('Could not save calendar length: $error');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _toggleDate({
    required RamadanSnapshot snapshot,
    required DateTime start,
    required int length,
    required DateTime date,
    required String type,
  }) async {
    if (_saving) return;

    final todayNow = DateTime.now();
    final today = DateTime(
      todayNow.year,
      todayNow.month,
      todayNow.day,
    );

    if (date.isAfter(today)) {
      _message('Future Ramadan dates are locked.');
      return;
    }

    final key = '${_service.dateKey(date)}_$type';
    final current = snapshot.attendance[key] == true;

    setState(() => _saving = true);

    try {
      await _service.setRamadanAttendance(
        profileCode: widget.profileCode,
        date: date,
        activityType: type,
        completed: !current,
        ramadanStart: start,
        days: length,
      );

      if (!mounted) return;

      setState(() {
        _saving = false;
        _load();
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _message('Attendance could not be saved: $error');
    }
  }

  int _completedCount(
    RamadanSnapshot snapshot,
    DateTime start,
    int length,
    String type,
  ) {
    int count = 0;

    for (int i = 0; i < length; i++) {
      final date = start.add(Duration(days: i));
      final key = '${_service.dateKey(date)}_$type';

      if (snapshot.attendance[key] == true) count++;
    }

    return count;
  }

  Widget _activityCard({
    required String title,
    required String subtitle,
    required int completed,
    required int total,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.13),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: activityForest,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: activityEmerald,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                value: total == 0 ? 0 : completed / total,
                minHeight: 8,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: Colors.black12,
                valueColor: AlwaysStoppedAnimation(color),
              ),
              const SizedBox(height: 9),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$completed of $total completed',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ramadanGrid(
    RamadanSnapshot snapshot,
    DateTime start,
    int length,
    String type,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final completed = _completedCount(
      snapshot,
      start,
      length,
      type,
    );

    final accent = type == 'ROZA'
        ? const Color(0xFF0B8067)
        : const Color(0xFF6652A8);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          type == 'ROZA' ? 'Roza Attendance' : 'Taraveeh Attendance',
          style: const TextStyle(
            color: activityForest,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          '$completed of $length ${type == 'ROZA' ? 'fasts' : 'nights'} completed',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 15),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: length,
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 7,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            final date = start.add(Duration(days: index));
            final key = '${_service.dateKey(date)}_$type';
            final marked = snapshot.attendance[key] == true;
            final isFuture = date.isAfter(today);

            return InkWell(
              onTap: isFuture || _saving
                  ? null
                  : () => _toggleDate(
                        snapshot: snapshot,
                        start: start,
                        length: length,
                        date: date,
                        type: type,
                      ),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: isFuture
                      ? Colors.grey.shade100
                      : marked
                          ? accent
                          : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: marked ? accent : Colors.black12,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: marked ? Colors.white : activityForest,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (marked)
                        const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 13,
                        ),
                      if (isFuture)
                        const Icon(
                          Icons.lock_outline,
                          color: Colors.black38,
                          size: 10,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Text(
          'Tap past or current days to mark or undo attendance. '
          'Future days remain locked.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black54,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _ramadanContent(RamadanSnapshot snapshot) {
    final start = _startDate ?? snapshot.startDate;
    final length = _days ?? snapshot.days;

    if (start == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.nightlight_round,
                size: 68,
                color: activityGold,
              ),
              const SizedBox(height: 17),
              const Text(
                'Set Your First Ramadan Day',
                style: TextStyle(
                  color: activityForest,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Choose the confirmed first fasting date according '
                'to your local moon-sighting announcement.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: _saving
                    ? null
                    : () => _chooseStartDate(snapshot),
                icon: const Icon(Icons.calendar_month),
                label: const Text('Choose First Day'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: activityEmerald,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedActivity != null) {
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() => _selectedActivity = null);
                },
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  _selectedActivity == 'ROZA'
                      ? 'Roza Calendar'
                      : 'Taraveeh Calendar',
                  style: const TextStyle(
                    color: activityForest,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ramadanGrid(snapshot, start, length, _selectedActivity!),
        ],
      );
    }

    final roza = _completedCount(snapshot, start, length, 'ROZA');
    final taraveeh =
        _completedCount(snapshot, start, length, 'TARAWEEH');

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [activityForest, activityEmerald],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR RAMADAN JOURNEY',
                style: TextStyle(
                  color: Colors.white70,
                  letterSpacing: 1,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Ramadan ${start.year}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 27,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${activityDateLabel(start)}  ·  $length days',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () => _chooseStartDate(snapshot),
                icon: const Icon(Icons.edit_calendar),
                label: const Text('Confirm First Ramadan Day'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: activityGold),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 17),

        const Text(
          'Confirm Ramadan length',
          style: TextStyle(
            color: activityForest,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 9),

        Wrap(
          spacing: 10,
          children: [
            ChoiceChip(
              label: const Text('29 Days'),
              selected: length == 29,
              onSelected: _saving
                  ? null
                  : (_) => _saveLength(snapshot, start, 29),
            ),
            ChoiceChip(
              label: const Text('30 Days'),
              selected: length == 30,
              onSelected: _saving
                  ? null
                  : (_) => _saveLength(snapshot, start, 30),
            ),
          ],
        ),

        const SizedBox(height: 20),

        _activityCard(
          title: 'Roza',
          subtitle: 'Record your daily fasting',
          completed: roza,
          total: length,
          icon: Icons.water_drop,
          color: const Color(0xFF0B8067),
          onTap: () => setState(() => _selectedActivity = 'ROZA'),
        ),

        _activityCard(
          title: 'Taraveeh',
          subtitle: 'Record your nightly worship',
          completed: taraveeh,
          total: length,
          icon: Icons.nightlight_round,
          color: const Color(0xFF6652A8),
          onTap: () => setState(() => _selectedActivity = 'TARAWEEH'),
        ),

        const SizedBox(height: 10),

        const Text(
          'Roza and Taraveeh are independent records and do not '
          'increase or decrease Salah points. The first day shown '
          'must be confirmed against the local moon-sighting announcement.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black54,
            fontSize: 11,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: activityCream,
      appBar: AppBar(
        backgroundColor: activityForest,
        foregroundColor: Colors.white,
        title: const Text('Ramadan'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<RamadanSnapshot>(
        future: _future,
        builder: (context, snapshot) {
          if (_saving ||
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: activityEmerald,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Ramadan data could not load.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: Text('Ramadan data is unavailable.'),
            );
          }

          return _ramadanContent(snapshot.data!);
        },
      ),
    );
  }
}
