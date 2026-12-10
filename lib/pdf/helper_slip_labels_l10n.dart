import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'helper_slip_pdf.dart';

/// The helper slip's words in the app's current language.
HelperSlipLabels helperSlipLabelsFrom(AppLocalizations t) {
  return HelperSlipLabels(
    title: t.slipHelperDoc,
    helper: t.helperSlipTitle,
    phone: t.billPhone,
    period: t.slipPeriod,
    daysSection: t.slipDays,
    paymentsSection: t.slipPayments,
    date: t.billColDate,
    hours: t.slipColHours,
    overtime: t.slipColOvertime,
    totalHours: t.slipColTotalHours,
    rate: t.billColRate,
    amount: t.billColAmount,
    payment: t.ledgerPayment,
    upi: t.modeUpi,
    reason: t.fieldNotes,
    total: t.billTotal,
    previousBalance: t.billPrevious,
    earned: t.statEarned,
    paid: t.statPaid,
    balanceNow: t.billBalanceNow,
    balanceText: (paise) {
      if (paise > 0) return t.balanceToPay(Money.format(paise));
      if (paise < 0) return t.balanceAdvance(Money.format(-paise));
      return t.balanceSettled;
    },
    preparedText: t.billPrepared,
    paperMobile: t.billPaperMobile,
    paperName: t.billPaperName,
  );
}
