import 'package:flutter_test/flutter_test.dart';
import 'package:fitai_pro/data/demo_data.dart';

void main() {
  test('demo exercise and workout plan data are available', () {
    expect(exercisesDb, isNotEmpty);
    expect(plansDb, isNotEmpty);
    expect(exercisesDb.values.every((exercise) => exercise.id.isNotEmpty), isTrue);
  });
}
