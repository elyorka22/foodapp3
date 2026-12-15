import 'package:control_mobile/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('control primary color stays the ops blue', () {
    expect(AppColors.primary.toARGB32(), 0xFF1B4F72);
  });
}
