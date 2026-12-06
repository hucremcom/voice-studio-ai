import 'package:flutter/widgets.dart';

/// Legacy banner widget slot (banners permanently removed per monetization strategy).
class AdBanner extends StatelessWidget {
  final bool isPremium;
  const AdBanner({super.key, required this.isPremium});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
