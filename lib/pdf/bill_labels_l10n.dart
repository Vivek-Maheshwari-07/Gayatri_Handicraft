import '../core/money.dart';
import '../l10n/app_localizations.dart';
import 'bill_pdf.dart';

/// The bill's words in the app's current language.
BillLabels billLabelsFrom(AppLocalizations t) {
  return BillLabels(
    billTitle: t.billDocBill,
    slipTitle: t.billDocSlip,
    billNo: t.billNoShort,
    karigar: t.billKarigar,
    phone: t.billPhone,
    dateGiven: t.lotIssueDate,
    dueDate: t.lotDueDate,
    rawMaterial: t.rawMaterial,
    date: t.billColDate,
    item: t.billColItem,
    given: t.given,
    rate: t.billColRate,
    good: t.good,
    repair: t.repair,
    waste: t.waste,
    pending: t.pending,
    amount: t.billColAmount,
    reason: t.billColReason,
    bill: t.billColBill,
    itemsSection: t.billItemsGiven,
    receivedSection: t.billReceived,
    moneySection: t.billMoney,
    payment: t.ledgerPayment,
    penalty: t.ledgerPenalty,
    bonus: t.ledgerBonus,
    upi: t.modeUpi,
    previousBalance: t.billPrevious,
    earned: t.statEarned,
    adjustments: t.billAdjust,
    paid: t.statPaid,
    balanceNow: t.billBalanceNow,
    notes: t.lotNotes,
    total: t.billTotal,
    balanceText: (paise) {
      if (paise > 0) return t.balanceToPay(Money.format(paise));
      if (paise < 0) return t.balanceAdvance(Money.format(-paise));
      return t.balanceSettled;
    },
    forBillText: t.ledgerForBill,
    preparedText: t.billPrepared,
    paperMobile: t.billPaperMobile,
    paperNo: t.billPaperNo,
    paperDate: t.billPaperDate,
    paperName: t.billPaperName,
    paperSr: t.billPaperSr,
    paperItemDetails: t.billPaperItemDetails,
    paperQty: t.billPaperQty,
    paperRate: t.billPaperRate,
    paperAmount: t.billPaperAmount,
    paperReceiverSign: t.billPaperReceiverSign,
    paperForShop: t.billPaperForShop,
  );
}
