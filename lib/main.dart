import 'dart:async';
import 'dart:math' as math;
// The app intentionally targets Flutter's stable Material library across SDK versions.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'data/demo_data.dart';
import 'models/fit_models.dart';
import 'widgets/three_human_stage.dart';

void main() => runApp(const FitAIApp());

class FitAIApp extends StatefulWidget {
  const FitAIApp({super.key});

  @override
  State<FitAIApp> createState() => _FitAIAppState();
}

class _FitAIAppState extends State<FitAIApp> {
  bool _lightMode = false;

  @override
  Widget build(BuildContext context) {
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF38BDF8),
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A),
    );
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.light,
      surface: const Color(0xFFF1F5FF),
    );
    return MaterialApp(
      title: 'FitAI Pro 3D',
      debugShowCheckedModeBanner: false,
      themeMode: _lightMode ? ThemeMode.light : ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: const Color(0xFF050811),
      ),
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFEEF4FF),
      ),
      home: FitHomeShell(
        lightMode: _lightMode,
        onToggleTheme: () => setState(() => _lightMode = !_lightMode),
      ),
    );
  }
}

class FitHomeShell extends StatefulWidget {
  final bool lightMode;
  final VoidCallback onToggleTheme;

  const FitHomeShell({
    super.key,
    required this.lightMode,
    required this.onToggleTheme,
  });

  @override
  State<FitHomeShell> createState() => _FitHomeShellState();
}

class _FitHomeShellState extends State<FitHomeShell> {
  final List<MemberProfile> _members = createDemoMembers();
  int _memberIdx = 0;
  int _tabIdx = 0;
  int _selectedDay = (DateTime.now().weekday - 1).clamp(0, 6);
  String _planView = '7';
  String _libQuery = '';
  String _historyQuery = '';

  List<ActiveExerciseSession>? _activeSession;
  String _activeTitle = '';
  int _activeExIdx = 0;
  int _elapsedSec = 0;
  int _restLeft = 0;
  int _restDefault = 60;
  Timer? _elapsedTimer;
  Timer? _restTimer;

  final _weightCtrl = TextEditingController();
  final _armCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();

  MemberProfile get _user => _members[_memberIdx];
  WorkoutPlan get _plan => plansDb[_user.activePlanKey]!;

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    _weightCtrl.dispose();
    _armCtrl.dispose();
    _waistCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w700)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF10B981),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _switchMember(int index) {
    setState(() {
      _memberIdx = index;
      _activeSession = null;
      _elapsedTimer?.cancel();
      _restTimer?.cancel();
      _restLeft = 0;
    });
    _toast('Switched profile to ${_user.name}');
  }

  void _startWorkout() {
    final day = _plan.days[_selectedDay];
    if (day.items.isEmpty) {
      _toast('Rest day! Pick a training day in Plans.');
      return;
    }
    _elapsedTimer?.cancel();
    _restTimer?.cancel();
    setState(() {
      _activeTitle = day.title;
      _activeExIdx = 0;
      _elapsedSec = 0;
      _restLeft = 0;
      _restDefault = _plan.restSec;
      _activeSession = day.items.map((item) {
        final ex = exercisesDb[item.exerciseId]!;
        final prW = _user.prs[item.exerciseId]?.weightKg ??
            (ex.equip == 'b' ? 40.0 : ex.equip == 'd' ? 12.0 : 0.0);
        final repNum = int.tryParse(item.reps.replaceAll('s', '')) ?? 10;
        return ActiveExerciseSession(
          exerciseId: item.exerciseId,
          targetReps: item.reps,
          sets: List.generate(
            item.sets,
            (_) => ActiveSet(weightKg: prW, reps: repNum),
          ),
        );
      }).toList();
      _tabIdx = 2;
    });
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeSession != null) {
        setState(() => _elapsedSec++);
      }
    });
  }

  void _startRest(int seconds) {
    _restTimer?.cancel();
    setState(() => _restLeft = seconds);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_restLeft <= 1) {
        t.cancel();
        setState(() => _restLeft = 0);
        _toast('Rest complete — next set ready!');
      } else {
        setState(() => _restLeft--);
      }
    });
  }

  void _finishWorkout() {
    if (_activeSession == null) return;
    int vol = 0;
    int doneSets = 0;
    for (final ex in _activeSession!) {
      for (final s in ex.sets) {
        if (s.done) {
          doneSets++;
          vol += (s.weightKg * s.reps).round();
        }
      }
    }
    final dur = math.max(1, (_elapsedSec / 60).round());
    final todayStr = DateTime.now().toIso8601String().substring(0, 10);
    setState(() {
      _user.logs.insert(
        0,
        WorkoutLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          date: todayStr,
          title: _activeTitle,
          planName: _plan.name,
          durationMin: dur,
          sets: doneSets,
          volumeKg: vol,
        ),
      );
      _user.streakDays++;
      _activeSession = null;
      _elapsedTimer?.cancel();
      _restTimer?.cancel();
      _restLeft = 0;
      _tabIdx = 3;
    });
    _toast('Workout saved for ${_user.name}! ($vol kg volume)');
  }

  void _openExerciseInspector(Exercise ex) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ex.name,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ThreeHumanStage(
                exercise: ex,
                gender: _user.gender,
                skinToneIndex: _user.skinToneIndex,
                height: 310,
              ),
              const SizedBox(height: 12),
              _glassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'COACHING CUE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF38BDF8),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(ex.tip, style: const TextStyle(fontSize: 13.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openMemberSwitcher() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Demo Profiles (4 Athletes)',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a member to switch workouts, 3D build, PRs & progress.',
              style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            ...List.generate(_members.length, (i) {
              final m = _members[i];
              final selected = i == _memberIdx;
              return ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                tileColor: selected
                    ? const Color(0xFF2563EB).withValues(alpha: 0.2)
                    : null,
                leading: CircleAvatar(
                  backgroundColor: selected
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFF1E293B),
                  child: Text(m.avatarInitials,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                title: Text(m.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${m.roleTag} • ${m.currentWeightKg} kg • ${plansDb[m.activePlanKey]!.name}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: selected
                    ? const Icon(Icons.check_circle, color: Color(0xFF10B981))
                    : const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(context);
                  _switchMember(i);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _glassCard({required Widget child, EdgeInsets? padding, Color? tint}) {
    final dark = !widget.lightMode;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint ??
            (dark
                ? const Color(0xFF0F172A).withValues(alpha: 0.78)
                : Colors.white.withValues(alpha: 0.88)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: dark
              ? Colors.white.withValues(alpha: 0.10)
              : const Color(0xFF0F172A).withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _kpiBox(String value, String label) {
    final dark = !widget.lightMode;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: dark
              ? Colors.white.withValues(alpha: 0.05)
              : const Color(0xFF0F172A).withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0xFF0F172A).withValues(alpha: 0.07),
          ),
        ),
        child: Column(
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeTab(),
      _buildPlansTab(),
      _buildWorkoutTab(),
      _buildProgressTab(),
      _buildProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: const LinearGradient(
                  colors: [Color(0xFF38BDF8), Color(0xFF2563EB), Color(0xFF7C3AED)],
                ),
              ),
              alignment: Alignment.center,
              child: const Text('F',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Colors.white)),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('FitAI Pro 3D',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                Text(_user.name,
                    style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: _openMemberSwitcher,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Text(_user.avatarInitials,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                          color: Color(0xFF38BDF8))),
                  const Icon(Icons.expand_more,
                      size: 16, color: Color(0xFF38BDF8)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text('${_user.streakDays}🔥',
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    color: Color(0xFFF59E0B))),
          ),
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.lightMode ? Icons.dark_mode : Icons.light_mode),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
          child: pages[_tabIdx],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIdx,
        onDestinationSelected: (i) => setState(() => _tabIdx = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_rounded), label: 'Plans'),
          NavigationDestination(icon: Icon(Icons.fitness_center_rounded), label: 'Workout'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Progress'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    final day = _plan.days[_selectedDay];
    final estMin = day.items.isEmpty
        ? 0
        : (day.items.fold<int>(0, (a, e) => a + e.sets * (40 + _plan.restSec)) /
                60)
            .round();
    final volK = (_user.totalVolumeKg / 1000).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _members.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final m = _members[i];
              final active = i == _memberIdx;
              return ChoiceChip(
                selected: active,
                avatar: CircleAvatar(
                  radius: 11,
                  backgroundColor:
                      active ? Colors.white : const Color(0xFF38BDF8),
                  child: Text(m.avatarInitials,
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: active
                              ? const Color(0xFF2563EB)
                              : Colors.black)),
                ),
                label: Text(m.name.split(' ').first),
                onSelected: (_) => _switchMember(i),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _glassCard(
          tint: const Color(0xFF2563EB).withValues(alpha: 0.24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('✨ ${_user.roleTag.toUpperCase()}',
                            style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF38BDF8),
                                letterSpacing: 0.7)),
                        const SizedBox(height: 6),
                        Text(day.title,
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w900)),
                        Text(
                          day.items.isEmpty
                              ? 'Active recovery & mobility day'
                              : '${day.items.length} exercises • ~$estMin min • ${_plan.name}',
                          style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: (_user.logs.length % 7) / 6.0,
                          strokeWidth: 6,
                          color: const Color(0xFF38BDF8),
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                        ),
                        Text('${((_user.logs.length % 7) / 6.0 * 100).round()}%',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: day.items.isEmpty
                      ? () => setState(() => _tabIdx = 1)
                      : _startWorkout,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: Icon(day.items.isEmpty
                      ? Icons.explore
                      : Icons.bolt_rounded),
                  label: Text(
                    day.items.isEmpty
                        ? 'Explore Training Days'
                        : 'Start Today\'s 3D Workout',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _kpiBox('${_user.logs.length}', 'Workouts'),
            const SizedBox(width: 8),
            _kpiBox('${_user.prs.length}', 'PRs Set'),
            const SizedBox(width: 8),
            _kpiBox('${volK}k', 'Volume kg'),
          ],
        ),
        const SizedBox(height: 12),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Active Program',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${_plan.icon} ${_plan.name}',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981))),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: plansDb.values.map((p) {
                    final on = p.key == _user.activePlanKey;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: on,
                        label: Text('${p.icon} ${p.name}'),
                        onSelected: (_) =>
                            setState(() => _user.activePlanKey = p.key),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Today\'s Preview',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('Tap for 3D Human Guide',
                      style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 10),
              if (day.items.isEmpty)
                const Text('Walk 20–30 minutes, stretch gently, and hydrate.')
              else
                ...day.items.map((item) => _exerciseTile(
                    exercisesDb[item.exerciseId]!,
                    subtitle: '${item.sets} sets × ${item.reps}')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _exerciseTile(Exercise ex, {required String subtitle}) {
    return InkWell(
      onTap: () => _openExerciseInspector(ex),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: widget.lightMode ? 0.6 : 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                ),
                border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.35)),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.accessibility_new_rounded,
                  color: Color(0xFF38BDF8)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ex.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14.5)),
                  Text('$subtitle • ${ex.equipLabel}',
                      style: TextStyle(
                          fontSize: 11.5,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant)),
                  const SizedBox(height: 3),
                  Text(ex.muscles,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF2E63))),
                ],
              ),
            ),
            const Icon(Icons.view_in_ar_rounded,
                size: 20, color: Color(0xFF38BDF8)),
          ],
        ),
      ),
    );
  }

  Widget _buildPlansTab() {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final day = _plan.days[_selectedDay];
    final done30 = _user.challenge30Done[_user.activePlanKey] ?? <int>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: plansDb.values.map((p) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: p.key == _user.activePlanKey,
                        label: Text('${p.icon} ${p.name}'),
                        onSelected: (_) =>
                            setState(() => _user.activePlanKey = p.key),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Text('${_plan.tag} Rest: ${_plan.restSec}s',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: '7', label: Text('7-Day')),
                  ButtonSegment(value: '30', label: Text('30-Day')),
                  ButtonSegment(value: 'lib', label: Text('3D Library')),
                ],
                selected: {_planView},
                onSelectionChanged: (s) => setState(() => _planView = s.first),
              ),
            ],
          ),
        ),
        if (_planView == '7') ...[
          Row(
            children: List.generate(7, (i) {
              final on = i == _selectedDay;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedDay = i),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: on
                          ? const Color(0xFF2563EB)
                          : Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Text(dayNames[i],
                            style: TextStyle(
                                fontSize: 11,
                                color: on ? Colors.white : null)),
                        Text('${i + 1}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: on ? Colors.white : null)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(day.title,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800)),
                    if (day.items.isNotEmpty)
                      FilledButton(
                        onPressed: _startWorkout,
                        child: const Text('Start'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (day.items.isEmpty)
                  const Text('Active recovery day. Stretch, walk, and hydrate.')
                else
                  ...day.items.map((it) => _exerciseTile(
                      exercisesDb[it.exerciseId]!,
                      subtitle: '${it.sets} sets × ${it.reps}')),
              ],
            ),
          ),
        ] else if (_planView == '30') ...[
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${_plan.name} — 30-Day Grid',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('${done30.length}/30',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF10B981))),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: 30,
                  itemBuilder: (_, idx) {
                    final d = idx + 1;
                    final checked = done30.contains(d);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          final set = _user.challenge30Done
                              .putIfAbsent(_user.activePlanKey, () => <int>{});
                          if (!set.remove(d)) set.add(d);
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: checked
                              ? const Color(0xFF10B981).withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: checked
                                ? const Color(0xFF10B981)
                                : Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(checked ? '✓' : '$d',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: checked
                                    ? const Color(0xFF10B981)
                                    : null)),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ] else ...[
          _glassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search 23 exercises or muscle group...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12))),
                  ),
                  onChanged: (v) => setState(() => _libQuery = v.toLowerCase()),
                ),
                const SizedBox(height: 10),
                ...exercisesDb.values
                    .where((e) =>
                        e.name.toLowerCase().contains(_libQuery) ||
                        e.muscles.toLowerCase().contains(_libQuery))
                    .map((e) => _exerciseTile(e, subtitle: e.equipLabel)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWorkoutTab() {
    if (_activeSession == null) {
      return _glassCard(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 18),
        child: Column(
          children: [
            const Text('🏋️', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 8),
            const Text('No Active Workout',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'Start ${_user.name}\'s session to log sets, track PRs, and follow the live 3D human model.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _startWorkout,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start Today\'s Session'),
            ),
          ],
        ),
      );
    }

    final session = _activeSession!;
    final cur = session[_activeExIdx];
    final ex = exercisesDb[cur.exerciseId]!;
    final totalSets = session.fold<int>(0, (a, e) => a + e.sets.length);
    final doneSets =
        session.fold<int>(0, (a, e) => a + e.sets.where((s) => s.done).length);
    final mins = _elapsedSec ~/ 60;
    final secs = (_elapsedSec % 60).toString().padLeft(2, '0');

    return Column(
      children: [
        _glassCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_activeTitle,
                            style: const TextStyle(
                                fontSize: 11.5, color: Color(0xFF38BDF8))),
                        Text(ex.name,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$mins:$secs',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF38BDF8))),
                      Text('$doneSets/$totalSets sets',
                          style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: doneSets / math.max(1, totalSets),
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _activeExIdx > 0
                          ? () => setState(() => _activeExIdx--)
                          : null,
                      child: const Text('← Prev'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('${_activeExIdx + 1}/${session.length}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _activeExIdx < session.length - 1
                          ? () => setState(() => _activeExIdx++)
                          : null,
                      child: const Text('Next →'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ThreeHumanStage(
          exercise: ex,
          gender: _user.gender,
          skinToneIndex: _user.skinToneIndex,
          height: 265,
        ),
        const SizedBox(height: 12),
        if (_restLeft > 0)
          _glassCard(
            tint: const Color(0xFF2563EB).withValues(alpha: 0.25),
            child: Column(
              children: [
                const Text('REST TIMER',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                Text('${_restLeft}s',
                    style: const TextStyle(
                        fontSize: 42, fontWeight: FontWeight.w900)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton(
                        onPressed: () => setState(
                            () => _restLeft = math.max(0, _restLeft - 15)),
                        child: const Text('-15s')),
                    const SizedBox(width: 8),
                    OutlinedButton(
                        onPressed: () => setState(() => _restLeft += 15),
                        child: const Text('+15s')),
                    const SizedBox(width: 8),
                    FilledButton(
                        onPressed: () {
                          _restTimer?.cancel();
                          setState(() => _restLeft = 0);
                        },
                        child: const Text('Skip')),
                  ],
                ),
              ],
            ),
          ),
        _glassCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('One-Tap Set Log',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  TextButton.icon(
                    onPressed: () {
                      final last = cur.sets.last;
                      setState(() => cur.sets.add(
                          ActiveSet(weightKg: last.weightKg, reps: last.reps)));
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Set'),
                  ),
                ],
              ),
              ...List.generate(cur.sets.length, (si) {
                final s = cur.sets[si];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                          width: 24,
                          child: Text('#${si + 1}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800))),
                      _stepper(
                        '${s.weightKg}kg',
                        onMinus: () => setState(() => s.weightKg =
                            math.max(0, s.weightKg - 2.5)),
                        onPlus: () => setState(() => s.weightKg += 2.5),
                      ),
                      const SizedBox(width: 8),
                      _stepper(
                        '${s.reps}r',
                        onMinus: () => setState(
                            () => s.reps = math.max(1, s.reps - 1)),
                        onPlus: () => setState(() => s.reps += 1),
                      ),
                      const Spacer(),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: s.done
                              ? const Color(0xFF10B981)
                              : Colors.white.withValues(alpha: 0.1),
                        ),
                        onPressed: () {
                          setState(() => s.done = !s.done);
                          if (s.done) {
                            final prev = _user.prs[ex.id];
                            if (s.weightKg > 0 &&
                                (prev == null ||
                                    s.weightKg > prev.weightKg ||
                                    (s.weightKg == prev.weightKg &&
                                        s.reps > prev.reps))) {
                              _user.prs[ex.id] = PersonalRecord(
                                weightKg: s.weightKg,
                                reps: s.reps,
                                date: DateTime.now()
                                    .toIso8601String()
                                    .substring(0, 10),
                              );
                              _toast('🏆 New PR on ${ex.name}!');
                            }
                            _startRest(_restDefault);
                          }
                        },
                        icon: Icon(s.done ? Icons.check : Icons.circle_outlined,
                            color: Colors.white, size: 18),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _elapsedTimer?.cancel();
                  _restTimer?.cancel();
                  setState(() {
                    _activeSession = null;
                    _restLeft = 0;
                  });
                },
                child: const Text('Quit'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981)),
                onPressed: _finishWorkout,
                child: const Text('Finish & Save'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stepper(String label,
      {required VoidCallback onMinus, required VoidCallback onPlus}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onMinus,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text('−', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          Text(label,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          InkWell(
            onTap: onPlus,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text('+', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressTab() {
    final filtered = _user.logs.where((l) =>
        l.title.toLowerCase().contains(_historyQuery) ||
        l.planName.toLowerCase().contains(_historyQuery));

    return Column(
      children: [
        Row(
          children: [
            _kpiBox('${_user.logs.length}', 'Sessions'),
            const SizedBox(width: 8),
            _kpiBox('${_user.streakDays}', 'Streak'),
            const SizedBox(width: 8),
            _kpiBox('${(_user.totalVolumeKg / 1000).toStringAsFixed(1)}k',
                'Total kg'),
          ],
        ),
        const SizedBox(height: 12),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_user.name} — Weight Trend (kg)',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              SizedBox(
                height: 120,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WeightChartPainter(_user.weights),
                ),
              ),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Personal Records (PRs)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (_user.prs.isEmpty)
                const Text('No PRs recorded yet.')
              else
                ..._user.prs.entries.map((e) {
                  final exName = exercisesDb[e.key]?.name ?? e.key;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(exName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(e.value.date,
                        style: const TextStyle(fontSize: 11)),
                    trailing: Chip(
                      label: Text('${e.value.weightKg} kg × ${e.value.reps}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                              color: Color(0xFF10B981))),
                    ),
                  );
                }),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Body Measurements (cm)',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _armCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          hintText: 'Arms cm', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _waistCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          hintText: 'Waist cm', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final arm = double.tryParse(_armCtrl.text);
                      final wst = double.tryParse(_waistCtrl.text);
                      if (arm == null && wst == null) return;
                      setState(() {
                        _user.measurements.insert(
                          0,
                          BodyMeasurement(
                            DateTime.now().toIso8601String().substring(0, 10),
                            armCm: arm,
                            waistCm: wst,
                          ),
                        );
                        _armCtrl.clear();
                        _waistCtrl.clear();
                      });
                      _toast('Measurement saved');
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._user.measurements.take(4).map(
                    (m) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(m.date, style: const TextStyle(fontSize: 12)),
                          Text(
                              'Arms ${m.armCm ?? '—'} cm • Waist ${m.waistCm ?? '—'} cm',
                              style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Workout History',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                    hintText: 'Search workout logs...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true),
                onChanged: (v) =>
                    setState(() => _historyQuery = v.toLowerCase()),
              ),
              const SizedBox(height: 8),
              ...filtered.map((l) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${l.date} • ${l.planName} • ${l.durationMin} min'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${l.volumeKg} kg',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${l.sets} sets',
                            style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    const skinColors = [
      Color(0xFFE0AC8A),
      Color(0xFFC6865C),
      Color(0xFF8D5534),
      Color(0xFF5C3621),
    ];

    return Column(
      children: [
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Switch Demo Person (4 Profiles)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.15,
                ),
                itemCount: _members.length,
                itemBuilder: (_, i) {
                  final m = _members[i];
                  final on = i == _memberIdx;
                  return GestureDetector(
                    onTap: () => _switchMember(i),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: on
                            ? const Color(0xFF2563EB).withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: on
                              ? const Color(0xFF38BDF8)
                              : Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: on
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF1E293B),
                            child: Text(m.avatarInitials,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: Colors.white)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(m.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5)),
                                Text('${m.currentWeightKg}kg • ${m.age}y',
                                    style: const TextStyle(fontSize: 11)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('3D Human Model Appearance',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'm', label: Text('Male')),
                      ButtonSegment(value: 'f', label: Text('Female')),
                    ],
                    selected: {_user.gender},
                    onSelectionChanged: (v) =>
                        setState(() => _user.gender = v.first),
                  ),
                  const Spacer(),
                  ...List.generate(skinColors.length, (idx) {
                    final active = _user.skinToneIndex == idx;
                    return GestureDetector(
                      onTap: () => setState(() => _user.skinToneIndex = idx),
                      child: Container(
                        margin: const EdgeInsets.only(left: 6),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: skinColors[idx],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active
                                ? const Color(0xFF38BDF8)
                                : Colors.white.withValues(alpha: 0.3),
                            width: active ? 2.5 : 1,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
        _glassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_user.name} — Daily Targets',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _kpiBox(_user.bmi.toStringAsFixed(1), 'BMI'),
                  const SizedBox(width: 8),
                  _kpiBox('${_user.targetWeightKg}', 'Target kg'),
                  const SizedBox(width: 8),
                  _kpiBox('${_user.dailyCalories}', 'kcal / day'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _kpiBox('${_user.dailyProteinGrams}g', 'Protein'),
                  const SizedBox(width: 8),
                  _kpiBox('${_user.dailyWaterLiters}L', 'Water'),
                  const SizedBox(width: 8),
                  _kpiBox('${_user.age}', 'Age yrs'),
                ],
              ),
            ],
          ),
        ),
        _glassCard(
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText:
                        'Log weight for ${_user.name.split(' ').first} (kg)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  final v = double.tryParse(_weightCtrl.text);
                  if (v == null || v < 25 || v > 250) {
                    _toast('Enter a valid weight (25–250 kg)');
                    return;
                  }
                  setState(() {
                    _user.currentWeightKg = v;
                    _user.weights.add(WeightEntry(
                      DateTime.now().toIso8601String().substring(0, 10),
                      v,
                    ));
                    _weightCtrl.clear();
                  });
                  _toast('Logged $v kg for ${_user.name}');
                },
                child: const Text('Log'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  final List<WeightEntry> entries;
  _WeightChartPainter(this.entries);

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.length < 2) return;
    final minV = entries.map((e) => e.kg).reduce(math.min) - 1;
    final maxV = entries.map((e) => e.kg).reduce(math.max) + 1;
    final span = math.max(1.0, maxV - minV);

    final linePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()..color = const Color(0xFFFF2E63);
    final path = Path();
    final pts = <Offset>[];

    for (int i = 0; i < entries.length; i++) {
      final x = 18 + (size.width - 36) * (i / (entries.length - 1));
      final y = size.height -
          22 -
          ((entries[i].kg - minV) / span) * (size.height - 36);
      pts.add(Offset(x, y));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);

    for (int i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], 4.5, dotPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: entries[i].kg.toStringAsFixed(1),
          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pts[i].dx - tp.width / 2, size.height - 14));
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) => true;
}
