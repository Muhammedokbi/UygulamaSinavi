import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Oyun bölümü. Oyun eklenince bu sayfanın yerini alacak.
class GameTab extends StatelessWidget {
  const GameTab({super.key});
  @override
  Widget build(BuildContext context) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Center(
                child: Icon(Icons.sports_esports_rounded, color: MFColors.bright, size: 170),
              ),
            ),
            FutureBadge(text: 'Hazırlanıyor'),
            SizedBox(height: 14),
            Text('Oyun', style: MFText.display),
            SizedBox(height: 8),
            Text('Set aralarında oynanacak oyun burada açılacak.', style: MFText.muted),
          ]),
        ),
      );
}
