// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gayatri Handicraft';

  @override
  String get navHome => 'Home';

  @override
  String get navKarigar => 'Karigars';

  @override
  String get navHelpers => 'Helpers';

  @override
  String get navMore => 'More';

  @override
  String get overviewTitle => 'Overview';

  @override
  String get statActiveKarigars => 'Active karigars';

  @override
  String get statToPay => 'To pay karigars';

  @override
  String get statAdvance => 'Advance with karigars';

  @override
  String get karigarTitle => 'Karigars';

  @override
  String get searchHint => 'Search by name, phone or area';

  @override
  String get filterActive => 'Active';

  @override
  String get filterInactive => 'Inactive';

  @override
  String get filterAll => 'All';

  @override
  String get addKarigar => 'Add karigar';

  @override
  String get editKarigar => 'Edit karigar';

  @override
  String get emptyKarigar => 'No karigars yet. Tap Add karigar to start.';

  @override
  String get noMatches => 'No karigar matches your search.';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldPhone => 'Phone number';

  @override
  String get fieldArea => 'Village or area';

  @override
  String get fieldNotes => 'Notes';

  @override
  String get nameRequired => 'Please enter a name';

  @override
  String get phoneInvalid => 'Enter a valid phone number or leave it empty';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get call => 'Call';

  @override
  String get statusActive => 'Active';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get markInactive => 'Mark inactive';

  @override
  String get markActive => 'Mark active';

  @override
  String balanceToPay(String amount) {
    return 'To pay $amount';
  }

  @override
  String balanceAdvance(String amount) {
    return 'Advance $amount';
  }

  @override
  String get balanceSettled => 'Settled';

  @override
  String get deleteKarigarTitle => 'Delete karigar?';

  @override
  String deleteKarigarBody(String name) {
    return '$name will be removed. This cannot be undone.';
  }

  @override
  String get cannotDeleteHasRecords =>
      'This karigar has lots or payments, so it cannot be deleted. Mark the karigar inactive instead.';

  @override
  String get karigarSaved => 'Karigar saved';

  @override
  String get khataTitle => 'Khata';

  @override
  String get viewKhata => 'Khata';

  @override
  String get khataEmpty => 'Nothing in the khata yet.';

  @override
  String get statEarned => 'Earned';

  @override
  String get statPaid => 'Paid';

  @override
  String get statAdjust => 'Penalty / bonus';

  @override
  String ledgerEarned(String billNo, int count) {
    return 'Bill $billNo: $count good pieces received';
  }

  @override
  String get ledgerPayment => 'Payment';

  @override
  String get ledgerPenalty => 'Penalty';

  @override
  String get ledgerBonus => 'Bonus';

  @override
  String ledgerForBill(String billNo) {
    return 'for bill $billNo';
  }

  @override
  String get addPayment => 'Add payment';

  @override
  String get editPayment => 'Edit payment';

  @override
  String get paymentAmount => 'Amount';

  @override
  String get paymentDate => 'Date paid';

  @override
  String get paymentMode => 'Paid by';

  @override
  String get modeCash => 'Cash';

  @override
  String get modeUpi => 'UPI';

  @override
  String get forBill => 'For bill (optional)';

  @override
  String get noBill => 'Not for a particular bill';

  @override
  String get paymentNotes => 'Notes';

  @override
  String get paymentSaved => 'Payment saved';

  @override
  String get deletePaymentTitle => 'Delete payment?';

  @override
  String get deletePaymentBody =>
      'This payment will be removed from the khata.';

  @override
  String afterToPay(String amount) {
    return 'After this you will owe $amount';
  }

  @override
  String afterAdvance(String amount) {
    return 'After this an advance of $amount is outstanding';
  }

  @override
  String get afterSettled => 'After this the account is settled';

  @override
  String get adjustmentTitle => 'Penalty or bonus';

  @override
  String get editAdjustment => 'Edit penalty or bonus';

  @override
  String get kindPenalty => 'Penalty';

  @override
  String get kindBonus => 'Bonus';

  @override
  String get adjustmentHelpPenalty =>
      'A penalty is deducted from what you owe.';

  @override
  String get adjustmentHelpBonus => 'A bonus is added to what you owe.';

  @override
  String get adjustmentReason => 'Reason';

  @override
  String get adjustmentReasonRequired => 'Write the reason';

  @override
  String get adjustmentDate => 'Date';

  @override
  String get adjustmentSaved => 'Saved';

  @override
  String get deleteAdjustmentTitle => 'Delete this entry?';

  @override
  String get deleteAdjustmentBody => 'It will be removed from the khata.';

  @override
  String lotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lots',
      one: '1 lot',
      zero: 'No lots yet',
    );
    return '$_temp0';
  }

  @override
  String get lotsTitle => 'Lots';

  @override
  String get newLot => 'New lot';

  @override
  String get editLot => 'Edit lot';

  @override
  String get noLotsYet =>
      'No lots yet. Tap New lot when you give raw material.';

  @override
  String get lotBillNo => 'Bill no.';

  @override
  String get lotIssueDate => 'Date given';

  @override
  String get lotDueDate => 'Due date';

  @override
  String get lotDueDateNone => 'No due date';

  @override
  String get lotRawMaterial => 'Raw material amount (shown on bill)';

  @override
  String get lotNotes => 'Notes';

  @override
  String get itemsTitle => 'Items';

  @override
  String get addItem => 'Add item';

  @override
  String get removeItem => 'Remove item';

  @override
  String itemNumber(int number) {
    return 'Item $number';
  }

  @override
  String get itemCategory => 'Type';

  @override
  String get categoryPurse => 'Purse';

  @override
  String get categoryKurti => 'Kurti';

  @override
  String get categoryCoatSuit => 'Coat suit';

  @override
  String get categoryOther => 'Other';

  @override
  String get itemName => 'Item name';

  @override
  String get itemVariety => 'Variety';

  @override
  String get itemSize => 'Size';

  @override
  String get itemQty => 'Quantity (pieces)';

  @override
  String get itemRate => 'Rate per piece';

  @override
  String get required => 'Required';

  @override
  String get qtyInvalid => 'Enter a whole number above 0';

  @override
  String get rateInvalid => 'Enter a valid rate';

  @override
  String get amountInvalid => 'Enter a valid amount';

  @override
  String get billNoRequired => 'Enter a bill number';

  @override
  String get billNoUsedTitle => 'Bill number already used';

  @override
  String billNoUsedBody(String billNo) {
    return 'Bill no. $billNo is already used for another lot of this karigar. Use it anyway?';
  }

  @override
  String get useAnyway => 'Use anyway';

  @override
  String get changeIt => 'Change it';

  @override
  String get lotSaved => 'Lot saved';

  @override
  String get deleteLotTitle => 'Delete lot?';

  @override
  String deleteLotBody(String billNo) {
    return 'Bill $billNo with all its items and received pieces will be removed. This cannot be undone.';
  }

  @override
  String lotBillTitle(String billNo) {
    return 'Bill $billNo';
  }

  @override
  String get lotLate => 'Late';

  @override
  String get lotDone => 'Done';

  @override
  String lotPiecesGiven(int count) {
    return '$count given';
  }

  @override
  String lotPiecesPending(int count) {
    return '$count pending';
  }

  @override
  String lotDueOn(String date) {
    return 'Due $date';
  }

  @override
  String lotGivenOn(String date) {
    return 'Given $date';
  }

  @override
  String get rawMaterial => 'Raw material';

  @override
  String get orderValue => 'Order value';

  @override
  String get earnedSoFar => 'Earned so far';

  @override
  String get given => 'Given';

  @override
  String get good => 'Good';

  @override
  String get repair => 'Repair';

  @override
  String get waste => 'Waste';

  @override
  String get pending => 'Pending';

  @override
  String get lotErrRemovedItem =>
      'This item already has received pieces, so it cannot be removed.';

  @override
  String get lotErrQty =>
      'Quantity cannot be less than the pieces already received.';

  @override
  String get receiptsTitle => 'Received pieces';

  @override
  String get receivePieces => 'Receive pieces';

  @override
  String get editReceipt => 'Edit receipt';

  @override
  String get noReceiptsYet => 'Nothing received yet.';

  @override
  String get receiptDate => 'Date received';

  @override
  String get receiptNotes => 'Notes';

  @override
  String pendingNow(int count) {
    return 'Pending now: $count';
  }

  @override
  String get receiptHelp =>
      'Good pieces are paid. Repair pieces go back to the karigar and stay pending. Waste pieces are not paid.';

  @override
  String get defectReason => 'Reason for repair or waste';

  @override
  String get reasonRequired =>
      'Write the reason for the repair or waste pieces';

  @override
  String get reasonStitching => 'Stitching';

  @override
  String get reasonWrongSize => 'Wrong size';

  @override
  String get reasonStain => 'Stain or mark';

  @override
  String get reasonZipChain => 'Zip or chain';

  @override
  String get reasonCutting => 'Cutting mistake';

  @override
  String get piecesInvalid => 'Enter a whole number';

  @override
  String piecesTooMany(int count) {
    return 'Good + repair + waste cannot be more than pending ($count)';
  }

  @override
  String get enterAtLeastOnePiece => 'Enter at least one piece';

  @override
  String get receiptSaved => 'Receipt saved';

  @override
  String receiptEarns(String amount) {
    return 'This receipt earns $amount';
  }

  @override
  String receivedOn(String date) {
    return 'Received $date';
  }

  @override
  String get deleteReceiptTitle => 'Delete receipt?';

  @override
  String get deleteReceiptBody =>
      'This receipt will be removed and the pieces become pending again.';

  @override
  String get receiptErrTooMany =>
      'More pieces were received than were given. Please check the numbers.';

  @override
  String get receiptErrWrongLot =>
      'One of the items does not belong to this lot.';

  @override
  String get allReceived => 'Everything is received. Nothing is pending.';

  @override
  String get helpersTitle => 'Helpers';

  @override
  String get moreTitle => 'More';

  @override
  String get shopName => 'Gayatri Handicraft';

  @override
  String get shopPhone => '6352077465';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGujarati => 'ગુજરાતી';

  @override
  String get billDocBill => 'BILL';

  @override
  String get billDocSlip => 'DAILY SLIP';

  @override
  String get billNoShort => 'Bill no.';

  @override
  String get billKarigar => 'Karigar';

  @override
  String get billPhone => 'Phone';

  @override
  String get billItemsGiven => 'Items given';

  @override
  String get billColItem => 'Item';

  @override
  String get billColRate => 'Rate';

  @override
  String get billColAmount => 'Amount';

  @override
  String get billColDate => 'Date';

  @override
  String get billColReason => 'Reason';

  @override
  String get billColBill => 'Bill';

  @override
  String get billReceived => 'Pieces received';

  @override
  String get billMoney => 'Payments, penalty and bonus';

  @override
  String get billPrevious => 'Previous balance';

  @override
  String get billAdjust => 'Bonus − penalty';

  @override
  String get billBalanceNow => 'Balance now';

  @override
  String get billTotal => 'Total';

  @override
  String billPrepared(String date) {
    return 'Prepared on $date';
  }

  @override
  String get billPageTitle => 'Bill';

  @override
  String get slipPageTitle => 'Day slip';

  @override
  String get viewBillPdf => 'Bill PDF';

  @override
  String get daySlip => 'Day slip';

  @override
  String get slipPickDate => 'Choose the day for the slip';

  @override
  String get billCreateFailed => 'Could not create the PDF. Please try again.';

  @override
  String get shopDetails => 'Shop details';

  @override
  String get shopGujaratiName => 'Shop name in Gujarati';

  @override
  String get shopTagline => 'Tagline (printed under name)';

  @override
  String get shopPhone2 => 'Second phone number';

  @override
  String get shopEmail => 'E-mail';

  @override
  String get emailInvalid => 'Enter a valid e-mail or leave it empty';

  @override
  String get shopAddress => 'Address (printed on bills)';

  @override
  String get shopAddressHint => 'Shop address';

  @override
  String get shopSaved => 'Shop details saved';

  @override
  String get billPaperMobile => 'Mo.';

  @override
  String get billPaperNo => 'No.';

  @override
  String get billPaperDate => 'Date :';

  @override
  String get billPaperName => 'Name';

  @override
  String get billPaperSr => 'Sr.';

  @override
  String get billPaperItemDetails => 'Item details';

  @override
  String get billPaperQty => 'Qty';

  @override
  String get billPaperRate => 'Rate';

  @override
  String get billPaperAmount => 'Amount ₹';

  @override
  String get billPaperReceiverSign => 'Receiver\'s signature';

  @override
  String billPaperForShop(String shop) {
    return 'For $shop';
  }

  @override
  String get addHelper => 'Add helper';

  @override
  String get editHelper => 'Edit helper';

  @override
  String get emptyHelpers =>
      'No helpers yet. Tap Add helper to add a shop or godown worker.';

  @override
  String get helperRate => 'Rate per hour';

  @override
  String get helperSaved => 'Helper saved';

  @override
  String helperPerHour(String rate) {
    return '$rate per hour';
  }

  @override
  String helperHours(String hours) {
    return '$hours hours';
  }

  @override
  String get deleteHelperTitle => 'Delete helper?';

  @override
  String get deleteHelperBody =>
      'This helper will be removed. This cannot be undone.';

  @override
  String get cannotDeleteHelper =>
      'This helper has hours or payments, so it cannot be deleted. Mark the helper inactive instead.';

  @override
  String get helperHistory => 'Hours and payments';

  @override
  String get helperHistoryEmpty => 'No hours or payments yet.';

  @override
  String get addHours => 'Add hours';

  @override
  String get editHours => 'Edit hours';

  @override
  String get hoursWorked => 'Hours worked';

  @override
  String get hoursOvertime => 'Overtime hours';

  @override
  String get hoursRate => 'Rate per hour (this day)';

  @override
  String get hoursDay => 'Day';

  @override
  String get hoursInvalid => 'Enter hours like 8 or 8.5';

  @override
  String get hoursNeeded => 'Enter hours worked or overtime';

  @override
  String get hoursTooMany => 'A day cannot have more than 24 hours';

  @override
  String hoursEarns(String amount) {
    return 'This day earns $amount';
  }

  @override
  String get hoursDayExists =>
      'This day already has hours. Saving will change them.';

  @override
  String get hoursSaved => 'Hours saved';

  @override
  String get deleteHoursTitle => 'Delete these hours?';

  @override
  String get deleteHoursBody => 'The day will be removed from the account.';

  @override
  String helperWorkedLine(String hours) {
    return 'Worked $hours h';
  }

  @override
  String helperWorkedOvertime(String hours, String overtime) {
    return 'Worked $hours h + $overtime h overtime';
  }

  @override
  String helperAtRate(String rate) {
    return 'at $rate per hour';
  }

  @override
  String get helperSlip => 'Slip';

  @override
  String get helperSlipTitle => 'Helper slip';

  @override
  String get slipPickRange => 'Choose the dates for the slip';

  @override
  String get helperPaymentSaved => 'Payment saved';

  @override
  String get slipHelperDoc => 'HELPER SLIP';

  @override
  String get slipPeriod => 'Period';

  @override
  String get slipDays => 'Days worked';

  @override
  String get slipColHours => 'Hours';

  @override
  String get slipColOvertime => 'Overtime';

  @override
  String get slipColTotalHours => 'Total hours';

  @override
  String get slipPayments => 'Payments and advances';

  @override
  String get statHelpersToPay => 'To pay helpers';

  @override
  String get statOpenLots => 'Open lots';

  @override
  String get statPendingPieces => 'Pieces pending';

  @override
  String get statReceivedToday => 'Received today';

  @override
  String get overviewLate => 'Late lots';

  @override
  String get overviewNoLate => 'No late lots. Everything is on time.';

  @override
  String overviewLateMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more late lots',
      one: '+1 more late lot',
    );
    return '$_temp0';
  }

  @override
  String overviewLateLine(String bill, String date, int count) {
    return 'Bill $bill • due $date • $count pending';
  }

  @override
  String get overviewOwed => 'Owed to karigars';

  @override
  String get overviewOwedNone => 'Nobody is owed anything.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsSubtitle => 'Pieces, work and payments for any dates';

  @override
  String get reportToday => 'Today';

  @override
  String get reportLast7 => 'Last 7 days';

  @override
  String get reportThisMonth => 'This month';

  @override
  String get reportLastMonth => 'Last month';

  @override
  String get reportCustom => 'Choose dates';

  @override
  String get reportPickRange => 'Choose the dates for the report';

  @override
  String get reportPieces => 'Pieces received';

  @override
  String get reportGood => 'Good';

  @override
  String get reportRepair => 'Repair';

  @override
  String get reportWaste => 'Waste';

  @override
  String get reportKarigarWork => 'Karigar work';

  @override
  String get reportKarigarWorkHelp =>
      'Good pieces x rate, plus bonus, minus penalty';

  @override
  String get reportPaidKarigars => 'Paid to karigars';

  @override
  String get reportHelperHours => 'Helper hours';

  @override
  String get reportHelperEarned => 'Helper wages';

  @override
  String get reportHelperPaid => 'Paid to helpers';

  @override
  String get reportWorkCost => 'Cost of work';

  @override
  String get reportPaidOut => 'Paid out';

  @override
  String get reportKarigarsHeader => 'Karigars';

  @override
  String get reportHelpersHeader => 'Helpers';

  @override
  String get reportNothing => 'Nothing happened in these dates.';

  @override
  String reportPieceLine(int good, int repair, int waste) {
    return '$good good • $repair repair • $waste waste';
  }

  @override
  String reportPaidLine(String amount) {
    return 'Paid $amount';
  }

  @override
  String get backupTitle => 'Backup and restore';

  @override
  String get backupNever => 'No backup made yet';

  @override
  String backupLastOn(String date) {
    return 'Last backup: $date';
  }

  @override
  String get backupHelp =>
      'A backup file holds all your data. Keep a copy outside this phone, for example on Google Drive.';

  @override
  String get backupShare => 'Back up and share';

  @override
  String get backupShareHint =>
      'Send the file to Google Drive, WhatsApp or e-mail.';

  @override
  String get backupSave => 'Save to phone';

  @override
  String get backupSaved => 'Backup file saved';

  @override
  String get backupShared => 'Backup file ready';

  @override
  String get backupFailed => 'Could not make the backup. Please try again.';

  @override
  String get backupReminderTitle => 'Back up your data';

  @override
  String get backupReminderNever => 'You have not made a backup yet.';

  @override
  String backupReminderOld(int days) {
    return 'Last backup was $days days ago.';
  }

  @override
  String get restoreTitle => 'Restore';

  @override
  String get restoreHelp =>
      'Replaces everything in the app with a backup file. Make a backup first if the current data matters.';

  @override
  String get restorePick => 'Choose backup file';

  @override
  String get restoreConfirmTitle => 'Replace all data?';

  @override
  String restoreConfirmBody(
    String date,
    int karigars,
    int helpers,
    int lots,
    int payments,
  ) {
    return 'Backup made on $date. Karigars: $karigars, helpers: $helpers, lots: $lots, payments: $payments. Everything in the app now will be replaced. This cannot be undone.';
  }

  @override
  String get restoreUnknownDate => 'an unknown date';

  @override
  String get restoreAction => 'Replace data';

  @override
  String get restoreDone => 'Data restored';

  @override
  String get restoreFailed => 'Could not restore. Nothing was changed.';

  @override
  String get restoreBadFile => 'This is not a readable backup file.';

  @override
  String get restoreNotOurs => 'This file is not a Gayatri Handicraft backup.';

  @override
  String get restoreTooNew =>
      'This backup was made by a newer version of the app. Update the app first.';

  @override
  String get onlineBackupTitle => 'Online backup';

  @override
  String get onlineBackupNotSetUp => 'Not set up yet';

  @override
  String onlineBackupLastOn(String date) {
    return 'Last online backup: $date';
  }

  @override
  String get onlineBackupHelp =>
      'Needs internet. Saves a copy in your own private Supabase storage.';

  @override
  String get onlineBackupUrl => 'Project URL';

  @override
  String get onlineBackupAnonKey => 'Anon / publishable key';

  @override
  String get onlineBackupEmail => 'E-mail';

  @override
  String get onlineBackupPassword => 'Password';

  @override
  String get onlineBackupPasswordHint => 'Only needed when signing in';

  @override
  String get onlineBackupSignIn => 'Sign in & test';

  @override
  String get onlineBackupSignedInAs => 'Signed in';

  @override
  String get onlineBackupSignOut => 'Sign out';

  @override
  String get onlineBackupNow => 'Back up now';

  @override
  String get onlineBackupDone => 'Online backup saved';

  @override
  String get onlineBackupSignedInOk => 'Signed in to Supabase';

  @override
  String get onlineBackupSignedOutOk => 'Signed out';

  @override
  String get onlineBackupCopies => 'Online copies';

  @override
  String get onlineBackupRefresh => 'Refresh';

  @override
  String get onlineBackupNoCopies => 'No online copies yet.';

  @override
  String get onlineBackupRestore => 'Restore from online';

  @override
  String get onlineBackupChooseCopy => 'Tap a copy below to restore it.';

  @override
  String get onlineBackupInvalidConfig =>
      'Enter a valid https:// URL, key and e-mail.';

  @override
  String get onlineBackupPasswordRequired => 'Enter the password to sign in.';

  @override
  String get onlineBackupErrNoInternet =>
      'No internet connection or server unreachable.';

  @override
  String get onlineBackupErrWrongPassword => 'Wrong e-mail or password.';

  @override
  String get onlineBackupErrInvalidKey =>
      'The key was not accepted. Copy the anon / publishable key again.';

  @override
  String get onlineBackupErrSessionExpired =>
      'Session expired. Please sign in again.';

  @override
  String get onlineBackupErrNotConfigured =>
      'Enter Project URL, key and e-mail first.';

  @override
  String get onlineBackupErrBucket =>
      'Storage bucket not found or access denied.';

  @override
  String get onlineBackupErrTooLarge => 'Backup file is too large to upload.';

  @override
  String get onlineBackupErrServer => 'Supabase server error. Try again later.';

  @override
  String get onlineBackupErrUnknown =>
      'Online backup failed. Please try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get shopNameLabel => 'Shop name';

  @override
  String get shopNameRequired => 'Enter the shop name';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesBody =>
      'You have unsaved changes. Leave without saving?';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';
}
