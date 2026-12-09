import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';

/// "To pay ₹X", "Advance ₹X" or "Settled".
String balanceLabel(AppLocalizations t, int balancePaise) {
  if (balancePaise > 0) return t.balanceToPay(Money.format(balancePaise));
  if (balancePaise < 0) return t.balanceAdvance(Money.format(-balancePaise));
  return t.balanceSettled;
}

Color balanceColor(int balancePaise) {
  if (balancePaise > 0) return BalanceColors.toPay;
  if (balancePaise < 0) return BalanceColors.advance;
  return BalanceColors.settled;
}

/// Shows the balance with a matching colour.
class BalanceChip extends StatelessWidget {
  const BalanceChip({super.key, required this.balancePaise, this.large = false});

  final int balancePaise;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final label = balanceLabel(t, balancePaise);
    final color = balanceColor(balancePaise);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 14 : 10,
        vertical: large ? 8 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: large ? 16 : 13,
        ),
      ),
    );
  }
}
