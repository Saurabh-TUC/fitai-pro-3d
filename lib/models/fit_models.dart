class Exercise {
  final String id;
  final String name;
  final String anim;
  final String equip; // 'b' = Barbell, 'd' = Dumbbell, '' = Bodyweight
  final String muscles;
  final String primaryCode;
  final String secondaryCode;
  final String tip;

  const Exercise({
    required this.id,
    required this.name,
    required this.anim,
    required this.equip,
    required this.muscles,
    required this.primaryCode,
    required this.secondaryCode,
    required this.tip,
  });

  String get equipLabel =>
      equip == 'b' ? 'Barbell' : equip == 'd' ? 'Dumbbell' : 'Bodyweight';
}

class PlanExercise {
  final String exerciseId;
  final int sets;
  final String reps;

  const PlanExercise(this.exerciseId, this.sets, this.reps);
}

class PlanDay {
  final String title;
  final List<PlanExercise> items;

  const PlanDay(this.title, this.items);
}

class WorkoutPlan {
  final String key;
  final String name;
  final String icon;
  final int restSec;
  final String tag;
  final List<PlanDay> days;

  const WorkoutPlan({
    required this.key,
    required this.name,
    required this.icon,
    required this.restSec,
    required this.tag,
    required this.days,
  });
}

class WorkoutLog {
  final String id;
  final String date;
  final String title;
  final String planName;
  final int durationMin;
  final int sets;
  final int volumeKg;

  WorkoutLog({
    required this.id,
    required this.date,
    required this.title,
    required this.planName,
    required this.durationMin,
    required this.sets,
    required this.volumeKg,
  });
}

class PersonalRecord {
  double weightKg;
  int reps;
  String date;

  PersonalRecord({
    required this.weightKg,
    required this.reps,
    required this.date,
  });
}

class WeightEntry {
  final String date;
  final double kg;

  WeightEntry(this.date, this.kg);
}

class BodyMeasurement {
  final String date;
  final double? armCm;
  final double? waistCm;

  BodyMeasurement(this.date, {this.armCm, this.waistCm});
}

class MemberProfile {
  final String id;
  String name;
  String avatarInitials;
  String roleTag;
  String gender; // 'm' or 'f'
  int age;
  double heightCm;
  double currentWeightKg;
  double targetWeightKg;
  int skinToneIndex; // 0..3 for 3D Human Model
  String activePlanKey;
  int streakDays;
  Map<String, Set<int>> challenge30Done;
  List<WorkoutLog> logs;
  Map<String, PersonalRecord> prs;
  List<WeightEntry> weights;
  List<BodyMeasurement> measurements;

  MemberProfile({
    required this.id,
    required this.name,
    required this.avatarInitials,
    required this.roleTag,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.skinToneIndex,
    required this.activePlanKey,
    required this.streakDays,
    required this.challenge30Done,
    required this.logs,
    required this.prs,
    required this.weights,
    required this.measurements,
  });

  int get totalVolumeKg => logs.fold(0, (sum, l) => sum + l.volumeKg);

  double get bmi {
    final m = heightCm / 100.0;
    return currentWeightKg / (m * m);
  }

  int get dailyCalories {
    final bmr = 10 * currentWeightKg +
        6.25 * heightCm -
        5 * age +
        (gender == 'f' ? -161 : 5);
    final adj = targetWeightKg < currentWeightKg
        ? -450
        : (targetWeightKg > currentWeightKg ? 250 : 0);
    final raw = ((bmr * 1.55 + adj) / 10).round() * 10;
    final floor = gender == 'f' ? 1200 : 1500;
    return raw < floor ? floor : raw;
  }

  int get dailyProteinGrams => (currentWeightKg * 1.8).round();
  double get dailyWaterLiters =>
      double.parse((currentWeightKg * 0.035).toStringAsFixed(1));
}

class ActiveSet {
  double weightKg;
  int reps;
  bool done;

  ActiveSet({required this.weightKg, required this.reps, this.done = false});
}

class ActiveExerciseSession {
  final String exerciseId;
  final String targetReps;
  final List<ActiveSet> sets;

  ActiveExerciseSession({
    required this.exerciseId,
    required this.targetReps,
    required this.sets,
  });
}
