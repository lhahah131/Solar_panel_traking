import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') && !f.path.contains('constants.dart') && !f.path.contains('app_theme.dart') && !f.path.contains('main.dart'));

  for (var file in files) {
    String content = file.readAsStringSync();
    
    // Add imports if not present
    if (!content.contains('app_theme.dart') && content.contains('AppConstants')) {
      content = content.replaceFirst("import '../utils/constants.dart';", "import '../utils/constants.dart';\nimport '../theme/app_theme.dart';");
    }
    
    content = content.replaceAll('AppConstants.bgColor', 'Theme.of(context).scaffoldBackgroundColor');
    content = content.replaceAll('AppConstants.surfaceColor', 'Theme.of(context).colorScheme.surface');
    content = content.replaceAll('AppConstants.solarAmber', 'Theme.of(context).colorScheme.primary');
    content = content.replaceAll('AppConstants.solarOrange', 'Theme.of(context).colorScheme.primary');
    content = content.replaceAll('AppConstants.energyBlue', 'Theme.of(context).colorScheme.secondary');
    
    content = content.replaceAll('AppConstants.statusConnected', 'Theme.of(context).extension<AppThemeExtension>()!.statusConnected');
    content = content.replaceAll('AppConstants.statusConnecting', 'Theme.of(context).extension<AppThemeExtension>()!.statusConnecting');
    content = content.replaceAll('AppConstants.statusDisconnected', 'Theme.of(context).extension<AppThemeExtension>()!.statusDisconnected');
    content = content.replaceAll('AppConstants.statusSimulating', 'Theme.of(context).extension<AppThemeExtension>()!.statusSimulating');
    
    content = content.replaceAll('AppConstants.ldr1Color', 'Theme.of(context).extension<AppThemeExtension>()!.ldr1Color');
    content = content.replaceAll('AppConstants.ldr2Color', 'Theme.of(context).extension<AppThemeExtension>()!.ldr2Color');
    content = content.replaceAll('AppConstants.ldr3Color', 'Theme.of(context).extension<AppThemeExtension>()!.ldr3Color');
    content = content.replaceAll('AppConstants.ldr4Color', 'Theme.of(context).extension<AppThemeExtension>()!.ldr4Color');
    
    content = content.replaceAll('AppConstants.glassDecoration()', 'AppConstants.glassDecoration(context)');
    
    file.writeAsStringSync(content);
  }
}
