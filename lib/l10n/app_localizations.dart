import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('gu'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gayatri Handicraft'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navKarigar.
  ///
  /// In en, this message translates to:
  /// **'Karigars'**
  String get navKarigar;

  /// No description provided for @navHelpers.
  ///
  /// In en, this message translates to:
  /// **'Helpers'**
  String get navHelpers;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTitle;

  /// No description provided for @statActiveKarigars.
  ///
  /// In en, this message translates to:
  /// **'Active karigars'**
  String get statActiveKarigars;

  /// No description provided for @statToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay karigars'**
  String get statToPay;

  /// No description provided for @statAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance with karigars'**
  String get statAdvance;

  /// No description provided for @karigarTitle.
  ///
  /// In en, this message translates to:
  /// **'Karigars'**
  String get karigarTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, phone or area'**
  String get searchHint;

  /// No description provided for @filterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get filterActive;

  /// No description provided for @filterInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get filterInactive;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @addKarigar.
  ///
  /// In en, this message translates to:
  /// **'Add karigar'**
  String get addKarigar;

  /// No description provided for @editKarigar.
  ///
  /// In en, this message translates to:
  /// **'Edit karigar'**
  String get editKarigar;

  /// No description provided for @emptyKarigar.
  ///
  /// In en, this message translates to:
  /// **'No karigars yet. Tap Add karigar to start.'**
  String get emptyKarigar;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No karigar matches your search.'**
  String get noMatches;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @fieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get fieldPhone;

  /// No description provided for @fieldArea.
  ///
  /// In en, this message translates to:
  /// **'Village or area'**
  String get fieldArea;

  /// No description provided for @fieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get fieldNotes;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get nameRequired;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number or leave it empty'**
  String get phoneInvalid;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get statusInactive;

  /// No description provided for @markInactive.
  ///
  /// In en, this message translates to:
  /// **'Mark inactive'**
  String get markInactive;

  /// No description provided for @markActive.
  ///
  /// In en, this message translates to:
  /// **'Mark active'**
  String get markActive;

  /// No description provided for @balanceToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay {amount}'**
  String balanceToPay(String amount);

  /// No description provided for @balanceAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String balanceAdvance(String amount);

  /// No description provided for @balanceSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get balanceSettled;

  /// No description provided for @deleteKarigarTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete karigar?'**
  String get deleteKarigarTitle;

  /// No description provided for @deleteKarigarBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed. This cannot be undone.'**
  String deleteKarigarBody(String name);

  /// No description provided for @cannotDeleteHasRecords.
  ///
  /// In en, this message translates to:
  /// **'This karigar has lots or payments, so it cannot be deleted. Mark the karigar inactive instead.'**
  String get cannotDeleteHasRecords;

  /// No description provided for @karigarSaved.
  ///
  /// In en, this message translates to:
  /// **'Karigar saved'**
  String get karigarSaved;

  /// No description provided for @khataTitle.
  ///
  /// In en, this message translates to:
  /// **'Khata'**
  String get khataTitle;

  /// No description provided for @viewKhata.
  ///
  /// In en, this message translates to:
  /// **'Khata'**
  String get viewKhata;

  /// No description provided for @khataEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the khata yet.'**
  String get khataEmpty;

  /// No description provided for @statEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get statEarned;

  /// No description provided for @statPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statPaid;

  /// No description provided for @statAdjust.
  ///
  /// In en, this message translates to:
  /// **'Penalty / bonus'**
  String get statAdjust;

  /// No description provided for @ledgerEarned.
  ///
  /// In en, this message translates to:
  /// **'Bill {billNo}: {count} good pieces received'**
  String ledgerEarned(String billNo, int count);

  /// No description provided for @ledgerPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get ledgerPayment;

  /// No description provided for @ledgerPenalty.
  ///
  /// In en, this message translates to:
  /// **'Penalty'**
  String get ledgerPenalty;

  /// No description provided for @ledgerBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get ledgerBonus;

  /// No description provided for @ledgerForBill.
  ///
  /// In en, this message translates to:
  /// **'for bill {billNo}'**
  String ledgerForBill(String billNo);

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get addPayment;

  /// No description provided for @editPayment.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get editPayment;

  /// No description provided for @paymentAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get paymentAmount;

  /// No description provided for @paymentDate.
  ///
  /// In en, this message translates to:
  /// **'Date paid'**
  String get paymentDate;

  /// No description provided for @paymentMode.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paymentMode;

  /// No description provided for @modeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get modeCash;

  /// No description provided for @modeUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get modeUpi;

  /// No description provided for @forBill.
  ///
  /// In en, this message translates to:
  /// **'For bill (optional)'**
  String get forBill;

  /// No description provided for @noBill.
  ///
  /// In en, this message translates to:
  /// **'Not for a particular bill'**
  String get noBill;

  /// No description provided for @paymentNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get paymentNotes;

  /// No description provided for @paymentSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment saved'**
  String get paymentSaved;

  /// No description provided for @deletePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete payment?'**
  String get deletePaymentTitle;

  /// No description provided for @deletePaymentBody.
  ///
  /// In en, this message translates to:
  /// **'This payment will be removed from the khata.'**
  String get deletePaymentBody;

  /// No description provided for @afterToPay.
  ///
  /// In en, this message translates to:
  /// **'After this you will owe {amount}'**
  String afterToPay(String amount);

  /// No description provided for @afterAdvance.
  ///
  /// In en, this message translates to:
  /// **'After this an advance of {amount} is outstanding'**
  String afterAdvance(String amount);

  /// No description provided for @afterSettled.
  ///
  /// In en, this message translates to:
  /// **'After this the account is settled'**
  String get afterSettled;

  /// No description provided for @adjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Penalty or bonus'**
  String get adjustmentTitle;

  /// No description provided for @editAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Edit penalty or bonus'**
  String get editAdjustment;

  /// No description provided for @kindPenalty.
  ///
  /// In en, this message translates to:
  /// **'Penalty'**
  String get kindPenalty;

  /// No description provided for @kindBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get kindBonus;

  /// No description provided for @adjustmentHelpPenalty.
  ///
  /// In en, this message translates to:
  /// **'A penalty is deducted from what you owe.'**
  String get adjustmentHelpPenalty;

  /// No description provided for @adjustmentHelpBonus.
  ///
  /// In en, this message translates to:
  /// **'A bonus is added to what you owe.'**
  String get adjustmentHelpBonus;

  /// No description provided for @adjustmentReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adjustmentReason;

  /// No description provided for @adjustmentReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the reason'**
  String get adjustmentReasonRequired;

  /// No description provided for @adjustmentDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get adjustmentDate;

  /// No description provided for @adjustmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get adjustmentSaved;

  /// No description provided for @deleteAdjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteAdjustmentTitle;

  /// No description provided for @deleteAdjustmentBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from the khata.'**
  String get deleteAdjustmentBody;

  /// No description provided for @lotsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No lots yet} =1{1 lot} other{{count} lots}}'**
  String lotsCount(int count);

  /// No description provided for @lotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lots'**
  String get lotsTitle;

  /// No description provided for @newLot.
  ///
  /// In en, this message translates to:
  /// **'New lot'**
  String get newLot;

  /// No description provided for @editLot.
  ///
  /// In en, this message translates to:
  /// **'Edit lot'**
  String get editLot;

  /// No description provided for @noLotsYet.
  ///
  /// In en, this message translates to:
  /// **'No lots yet. Tap New lot when you give raw material.'**
  String get noLotsYet;

  /// No description provided for @lotBillNo.
  ///
  /// In en, this message translates to:
  /// **'Bill no.'**
  String get lotBillNo;

  /// No description provided for @lotIssueDate.
  ///
  /// In en, this message translates to:
  /// **'Date given'**
  String get lotIssueDate;

  /// No description provided for @lotDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get lotDueDate;

  /// No description provided for @lotDueDateNone.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get lotDueDateNone;

  /// No description provided for @lotRawMaterial.
  ///
  /// In en, this message translates to:
  /// **'Raw material amount (shown on bill)'**
  String get lotRawMaterial;

  /// No description provided for @lotNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get lotNotes;

  /// No description provided for @itemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsTitle;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItem;

  /// No description provided for @itemNumber.
  ///
  /// In en, this message translates to:
  /// **'Item {number}'**
  String itemNumber(int number);

  /// No description provided for @itemCategory.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get itemCategory;

  /// No description provided for @categoryPurse.
  ///
  /// In en, this message translates to:
  /// **'Purse'**
  String get categoryPurse;

  /// No description provided for @categoryKurti.
  ///
  /// In en, this message translates to:
  /// **'Kurti'**
  String get categoryKurti;

  /// No description provided for @categoryCoatSuit.
  ///
  /// In en, this message translates to:
  /// **'Coat suit'**
  String get categoryCoatSuit;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @itemVariety.
  ///
  /// In en, this message translates to:
  /// **'Variety'**
  String get itemVariety;

  /// No description provided for @itemSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get itemSize;

  /// No description provided for @itemQty.
  ///
  /// In en, this message translates to:
  /// **'Quantity (pieces)'**
  String get itemQty;

  /// No description provided for @itemRate.
  ///
  /// In en, this message translates to:
  /// **'Rate per piece'**
  String get itemRate;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @qtyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number above 0'**
  String get qtyInvalid;

  /// No description provided for @rateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid rate'**
  String get rateInvalid;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get amountInvalid;

  /// No description provided for @billNoRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a bill number'**
  String get billNoRequired;

  /// No description provided for @billNoUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill number already used'**
  String get billNoUsedTitle;

  /// No description provided for @billNoUsedBody.
  ///
  /// In en, this message translates to:
  /// **'Bill no. {billNo} is already used for another lot of this karigar. Use it anyway?'**
  String billNoUsedBody(String billNo);

  /// No description provided for @useAnyway.
  ///
  /// In en, this message translates to:
  /// **'Use anyway'**
  String get useAnyway;

  /// No description provided for @changeIt.
  ///
  /// In en, this message translates to:
  /// **'Change it'**
  String get changeIt;

  /// No description provided for @lotSaved.
  ///
  /// In en, this message translates to:
  /// **'Lot saved'**
  String get lotSaved;

  /// No description provided for @deleteLotTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete lot?'**
  String get deleteLotTitle;

  /// No description provided for @deleteLotBody.
  ///
  /// In en, this message translates to:
  /// **'Bill {billNo} with all its items and received pieces will be removed. This cannot be undone.'**
  String deleteLotBody(String billNo);

  /// No description provided for @lotBillTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill {billNo}'**
  String lotBillTitle(String billNo);

  /// No description provided for @lotLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get lotLate;

  /// No description provided for @lotDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get lotDone;

  /// No description provided for @lotPiecesGiven.
  ///
  /// In en, this message translates to:
  /// **'{count} given'**
  String lotPiecesGiven(int count);

  /// No description provided for @lotPiecesPending.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String lotPiecesPending(int count);

  /// No description provided for @lotDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String lotDueOn(String date);

  /// No description provided for @lotGivenOn.
  ///
  /// In en, this message translates to:
  /// **'Given {date}'**
  String lotGivenOn(String date);

  /// No description provided for @rawMaterial.
  ///
  /// In en, this message translates to:
  /// **'Raw material'**
  String get rawMaterial;

  /// No description provided for @orderValue.
  ///
  /// In en, this message translates to:
  /// **'Order value'**
  String get orderValue;

  /// No description provided for @earnedSoFar.
  ///
  /// In en, this message translates to:
  /// **'Earned so far'**
  String get earnedSoFar;

  /// No description provided for @given.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get given;

  /// No description provided for @good.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// No description provided for @repair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get repair;

  /// No description provided for @waste.
  ///
  /// In en, this message translates to:
  /// **'Waste'**
  String get waste;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @lotErrRemovedItem.
  ///
  /// In en, this message translates to:
  /// **'This item already has received pieces, so it cannot be removed.'**
  String get lotErrRemovedItem;

  /// No description provided for @lotErrQty.
  ///
  /// In en, this message translates to:
  /// **'Quantity cannot be less than the pieces already received.'**
  String get lotErrQty;

  /// No description provided for @receiptsTitle.
  ///
  /// In en, this message translates to:
  /// **'Received pieces'**
  String get receiptsTitle;

  /// No description provided for @receivePieces.
  ///
  /// In en, this message translates to:
  /// **'Receive pieces'**
  String get receivePieces;

  /// No description provided for @editReceipt.
  ///
  /// In en, this message translates to:
  /// **'Edit receipt'**
  String get editReceipt;

  /// No description provided for @noReceiptsYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing received yet.'**
  String get noReceiptsYet;

  /// No description provided for @receiptDate.
  ///
  /// In en, this message translates to:
  /// **'Date received'**
  String get receiptDate;

  /// No description provided for @receiptNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get receiptNotes;

  /// No description provided for @pendingNow.
  ///
  /// In en, this message translates to:
  /// **'Pending now: {count}'**
  String pendingNow(int count);

  /// No description provided for @receiptHelp.
  ///
  /// In en, this message translates to:
  /// **'Good pieces are paid. Repair pieces go back to the karigar and stay pending. Waste pieces are not paid.'**
  String get receiptHelp;

  /// No description provided for @defectReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for repair or waste'**
  String get defectReason;

  /// No description provided for @reasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the reason for the repair or waste pieces'**
  String get reasonRequired;

  /// No description provided for @reasonStitching.
  ///
  /// In en, this message translates to:
  /// **'Stitching'**
  String get reasonStitching;

  /// No description provided for @reasonWrongSize.
  ///
  /// In en, this message translates to:
  /// **'Wrong size'**
  String get reasonWrongSize;

  /// No description provided for @reasonStain.
  ///
  /// In en, this message translates to:
  /// **'Stain or mark'**
  String get reasonStain;

  /// No description provided for @reasonZipChain.
  ///
  /// In en, this message translates to:
  /// **'Zip or chain'**
  String get reasonZipChain;

  /// No description provided for @reasonCutting.
  ///
  /// In en, this message translates to:
  /// **'Cutting mistake'**
  String get reasonCutting;

  /// No description provided for @piecesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get piecesInvalid;

  /// No description provided for @piecesTooMany.
  ///
  /// In en, this message translates to:
  /// **'Good + repair + waste cannot be more than pending ({count})'**
  String piecesTooMany(int count);

  /// No description provided for @enterAtLeastOnePiece.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one piece'**
  String get enterAtLeastOnePiece;

  /// No description provided for @receiptSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt saved'**
  String get receiptSaved;

  /// No description provided for @receiptEarns.
  ///
  /// In en, this message translates to:
  /// **'This receipt earns {amount}'**
  String receiptEarns(String amount);

  /// No description provided for @receivedOn.
  ///
  /// In en, this message translates to:
  /// **'Received {date}'**
  String receivedOn(String date);

  /// No description provided for @deleteReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete receipt?'**
  String get deleteReceiptTitle;

  /// No description provided for @deleteReceiptBody.
  ///
  /// In en, this message translates to:
  /// **'This receipt will be removed and the pieces become pending again.'**
  String get deleteReceiptBody;

  /// No description provided for @receiptErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'More pieces were received than were given. Please check the numbers.'**
  String get receiptErrTooMany;

  /// No description provided for @receiptErrWrongLot.
  ///
  /// In en, this message translates to:
  /// **'One of the items does not belong to this lot.'**
  String get receiptErrWrongLot;

  /// No description provided for @allReceived.
  ///
  /// In en, this message translates to:
  /// **'Everything is received. Nothing is pending.'**
  String get allReceived;

  /// No description provided for @helpersTitle.
  ///
  /// In en, this message translates to:
  /// **'Helpers'**
  String get helpersTitle;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @shopName.
  ///
  /// In en, this message translates to:
  /// **'Gayatri Handicraft'**
  String get shopName;

  /// No description provided for @shopPhone.
  ///
  /// In en, this message translates to:
  /// **'6352077465'**
  String get shopPhone;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageGujarati.
  ///
  /// In en, this message translates to:
  /// **'ગુજરાતી'**
  String get languageGujarati;

  /// No description provided for @billDocBill.
  ///
  /// In en, this message translates to:
  /// **'BILL'**
  String get billDocBill;

  /// No description provided for @billDocSlip.
  ///
  /// In en, this message translates to:
  /// **'DAILY SLIP'**
  String get billDocSlip;

  /// No description provided for @billNoShort.
  ///
  /// In en, this message translates to:
  /// **'Bill no.'**
  String get billNoShort;

  /// No description provided for @billKarigar.
  ///
  /// In en, this message translates to:
  /// **'Karigar'**
  String get billKarigar;

  /// No description provided for @billPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get billPhone;

  /// No description provided for @billItemsGiven.
  ///
  /// In en, this message translates to:
  /// **'Items given'**
  String get billItemsGiven;

  /// No description provided for @billColItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get billColItem;

  /// No description provided for @billColRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get billColRate;

  /// No description provided for @billColAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get billColAmount;

  /// No description provided for @billColDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get billColDate;

  /// No description provided for @billColReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get billColReason;

  /// No description provided for @billColBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billColBill;

  /// No description provided for @billReceived.
  ///
  /// In en, this message translates to:
  /// **'Pieces received'**
  String get billReceived;

  /// No description provided for @billMoney.
  ///
  /// In en, this message translates to:
  /// **'Payments, penalty and bonus'**
  String get billMoney;

  /// No description provided for @billPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous balance'**
  String get billPrevious;

  /// No description provided for @billAdjust.
  ///
  /// In en, this message translates to:
  /// **'Bonus − penalty'**
  String get billAdjust;

  /// No description provided for @billBalanceNow.
  ///
  /// In en, this message translates to:
  /// **'Balance now'**
  String get billBalanceNow;

  /// No description provided for @billTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get billTotal;

  /// No description provided for @billPrepared.
  ///
  /// In en, this message translates to:
  /// **'Prepared on {date}'**
  String billPrepared(String date);

  /// No description provided for @billPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billPageTitle;

  /// No description provided for @slipPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Day slip'**
  String get slipPageTitle;

  /// No description provided for @viewBillPdf.
  ///
  /// In en, this message translates to:
  /// **'Bill PDF'**
  String get viewBillPdf;

  /// No description provided for @daySlip.
  ///
  /// In en, this message translates to:
  /// **'Day slip'**
  String get daySlip;

  /// No description provided for @slipPickDate.
  ///
  /// In en, this message translates to:
  /// **'Choose the day for the slip'**
  String get slipPickDate;

  /// No description provided for @billCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the PDF. Please try again.'**
  String get billCreateFailed;

  /// No description provided for @shopDetails.
  ///
  /// In en, this message translates to:
  /// **'Shop details'**
  String get shopDetails;

  /// No description provided for @shopGujaratiName.
  ///
  /// In en, this message translates to:
  /// **'Shop name in Gujarati'**
  String get shopGujaratiName;

  /// No description provided for @shopTagline.
  ///
  /// In en, this message translates to:
  /// **'Tagline (printed under name)'**
  String get shopTagline;

  /// No description provided for @shopPhone2.
  ///
  /// In en, this message translates to:
  /// **'Second phone number'**
  String get shopPhone2;

  /// No description provided for @shopEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get shopEmail;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid e-mail or leave it empty'**
  String get emailInvalid;

  /// No description provided for @shopAddress.
  ///
  /// In en, this message translates to:
  /// **'Address (printed on bills)'**
  String get shopAddress;

  /// No description provided for @shopAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Shop address'**
  String get shopAddressHint;

  /// No description provided for @shopSaved.
  ///
  /// In en, this message translates to:
  /// **'Shop details saved'**
  String get shopSaved;

  /// No description provided for @billPaperMobile.
  ///
  /// In en, this message translates to:
  /// **'Mo.'**
  String get billPaperMobile;

  /// No description provided for @billPaperNo.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get billPaperNo;

  /// No description provided for @billPaperDate.
  ///
  /// In en, this message translates to:
  /// **'Date :'**
  String get billPaperDate;

  /// No description provided for @billPaperName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get billPaperName;

  /// No description provided for @billPaperSr.
  ///
  /// In en, this message translates to:
  /// **'Sr.'**
  String get billPaperSr;

  /// No description provided for @billPaperItemDetails.
  ///
  /// In en, this message translates to:
  /// **'Item details'**
  String get billPaperItemDetails;

  /// No description provided for @billPaperQty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get billPaperQty;

  /// No description provided for @billPaperRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get billPaperRate;

  /// No description provided for @billPaperAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount ₹'**
  String get billPaperAmount;

  /// No description provided for @billPaperReceiverSign.
  ///
  /// In en, this message translates to:
  /// **'Receiver\'s signature'**
  String get billPaperReceiverSign;

  /// No description provided for @billPaperForShop.
  ///
  /// In en, this message translates to:
  /// **'For {shop}'**
  String billPaperForShop(String shop);

  /// No description provided for @addHelper.
  ///
  /// In en, this message translates to:
  /// **'Add helper'**
  String get addHelper;

  /// No description provided for @editHelper.
  ///
  /// In en, this message translates to:
  /// **'Edit helper'**
  String get editHelper;

  /// No description provided for @emptyHelpers.
  ///
  /// In en, this message translates to:
  /// **'No helpers yet. Tap Add helper to add a shop or godown worker.'**
  String get emptyHelpers;

  /// No description provided for @helperRate.
  ///
  /// In en, this message translates to:
  /// **'Rate per hour'**
  String get helperRate;

  /// No description provided for @helperSaved.
  ///
  /// In en, this message translates to:
  /// **'Helper saved'**
  String get helperSaved;

  /// No description provided for @helperPerHour.
  ///
  /// In en, this message translates to:
  /// **'{rate} per hour'**
  String helperPerHour(String rate);

  /// No description provided for @helperHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} hours'**
  String helperHours(String hours);

  /// No description provided for @deleteHelperTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete helper?'**
  String get deleteHelperTitle;

  /// No description provided for @deleteHelperBody.
  ///
  /// In en, this message translates to:
  /// **'This helper will be removed. This cannot be undone.'**
  String get deleteHelperBody;

  /// No description provided for @cannotDeleteHelper.
  ///
  /// In en, this message translates to:
  /// **'This helper has hours or payments, so it cannot be deleted. Mark the helper inactive instead.'**
  String get cannotDeleteHelper;

  /// No description provided for @helperHistory.
  ///
  /// In en, this message translates to:
  /// **'Hours and payments'**
  String get helperHistory;

  /// No description provided for @helperHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No hours or payments yet.'**
  String get helperHistoryEmpty;

  /// No description provided for @addHours.
  ///
  /// In en, this message translates to:
  /// **'Add hours'**
  String get addHours;

  /// No description provided for @editHours.
  ///
  /// In en, this message translates to:
  /// **'Edit hours'**
  String get editHours;

  /// No description provided for @hoursWorked.
  ///
  /// In en, this message translates to:
  /// **'Hours worked'**
  String get hoursWorked;

  /// No description provided for @hoursOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime hours'**
  String get hoursOvertime;

  /// No description provided for @hoursRate.
  ///
  /// In en, this message translates to:
  /// **'Rate per hour (this day)'**
  String get hoursRate;

  /// No description provided for @hoursDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get hoursDay;

  /// No description provided for @hoursInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter hours like 8 or 8.5'**
  String get hoursInvalid;

  /// No description provided for @hoursNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter hours worked or overtime'**
  String get hoursNeeded;

  /// No description provided for @hoursTooMany.
  ///
  /// In en, this message translates to:
  /// **'A day cannot have more than 24 hours'**
  String get hoursTooMany;

  /// No description provided for @hoursEarns.
  ///
  /// In en, this message translates to:
  /// **'This day earns {amount}'**
  String hoursEarns(String amount);

  /// No description provided for @hoursDayExists.
  ///
  /// In en, this message translates to:
  /// **'This day already has hours. Saving will change them.'**
  String get hoursDayExists;

  /// No description provided for @hoursSaved.
  ///
  /// In en, this message translates to:
  /// **'Hours saved'**
  String get hoursSaved;

  /// No description provided for @deleteHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete these hours?'**
  String get deleteHoursTitle;

  /// No description provided for @deleteHoursBody.
  ///
  /// In en, this message translates to:
  /// **'The day will be removed from the account.'**
  String get deleteHoursBody;

  /// No description provided for @helperWorkedLine.
  ///
  /// In en, this message translates to:
  /// **'Worked {hours} h'**
  String helperWorkedLine(String hours);

  /// No description provided for @helperWorkedOvertime.
  ///
  /// In en, this message translates to:
  /// **'Worked {hours} h + {overtime} h overtime'**
  String helperWorkedOvertime(String hours, String overtime);

  /// No description provided for @helperAtRate.
  ///
  /// In en, this message translates to:
  /// **'at {rate} per hour'**
  String helperAtRate(String rate);

  /// No description provided for @helperSlip.
  ///
  /// In en, this message translates to:
  /// **'Slip'**
  String get helperSlip;

  /// No description provided for @helperSlipTitle.
  ///
  /// In en, this message translates to:
  /// **'Helper slip'**
  String get helperSlipTitle;

  /// No description provided for @slipPickRange.
  ///
  /// In en, this message translates to:
  /// **'Choose the dates for the slip'**
  String get slipPickRange;

  /// No description provided for @helperPaymentSaved.
  ///
  /// In en, this message translates to:
  /// **'Payment saved'**
  String get helperPaymentSaved;

  /// No description provided for @slipHelperDoc.
  ///
  /// In en, this message translates to:
  /// **'HELPER SLIP'**
  String get slipHelperDoc;

  /// No description provided for @slipPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get slipPeriod;

  /// No description provided for @slipDays.
  ///
  /// In en, this message translates to:
  /// **'Days worked'**
  String get slipDays;

  /// No description provided for @slipColHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get slipColHours;

  /// No description provided for @slipColOvertime.
  ///
  /// In en, this message translates to:
  /// **'Overtime'**
  String get slipColOvertime;

  /// No description provided for @slipColTotalHours.
  ///
  /// In en, this message translates to:
  /// **'Total hours'**
  String get slipColTotalHours;

  /// No description provided for @slipPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments and advances'**
  String get slipPayments;

  /// No description provided for @statHelpersToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay helpers'**
  String get statHelpersToPay;

  /// No description provided for @statOpenLots.
  ///
  /// In en, this message translates to:
  /// **'Open lots'**
  String get statOpenLots;

  /// No description provided for @statPendingPieces.
  ///
  /// In en, this message translates to:
  /// **'Pieces pending'**
  String get statPendingPieces;

  /// No description provided for @statReceivedToday.
  ///
  /// In en, this message translates to:
  /// **'Received today'**
  String get statReceivedToday;

  /// No description provided for @overviewLate.
  ///
  /// In en, this message translates to:
  /// **'Late lots'**
  String get overviewLate;

  /// No description provided for @overviewNoLate.
  ///
  /// In en, this message translates to:
  /// **'No late lots. Everything is on time.'**
  String get overviewNoLate;

  /// No description provided for @overviewLateMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 more late lot} other{+{count} more late lots}}'**
  String overviewLateMore(int count);

  /// No description provided for @overviewLateLine.
  ///
  /// In en, this message translates to:
  /// **'Bill {bill} • due {date} • {count} pending'**
  String overviewLateLine(String bill, String date, int count);

  /// No description provided for @overviewOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed to karigars'**
  String get overviewOwed;

  /// No description provided for @overviewOwedNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody is owed anything.'**
  String get overviewOwedNone;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pieces, work and payments for any dates'**
  String get reportsSubtitle;

  /// No description provided for @reportToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reportToday;

  /// No description provided for @reportLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get reportLast7;

  /// No description provided for @reportThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportThisMonth;

  /// No description provided for @reportLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get reportLastMonth;

  /// No description provided for @reportCustom.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get reportCustom;

  /// No description provided for @reportPickRange.
  ///
  /// In en, this message translates to:
  /// **'Choose the dates for the report'**
  String get reportPickRange;

  /// No description provided for @reportPieces.
  ///
  /// In en, this message translates to:
  /// **'Pieces received'**
  String get reportPieces;

  /// No description provided for @reportGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get reportGood;

  /// No description provided for @reportRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get reportRepair;

  /// No description provided for @reportWaste.
  ///
  /// In en, this message translates to:
  /// **'Waste'**
  String get reportWaste;

  /// No description provided for @reportKarigarWork.
  ///
  /// In en, this message translates to:
  /// **'Karigar work'**
  String get reportKarigarWork;

  /// No description provided for @reportKarigarWorkHelp.
  ///
  /// In en, this message translates to:
  /// **'Good pieces x rate, plus bonus, minus penalty'**
  String get reportKarigarWorkHelp;

  /// No description provided for @reportPaidKarigars.
  ///
  /// In en, this message translates to:
  /// **'Paid to karigars'**
  String get reportPaidKarigars;

  /// No description provided for @reportHelperHours.
  ///
  /// In en, this message translates to:
  /// **'Helper hours'**
  String get reportHelperHours;

  /// No description provided for @reportHelperEarned.
  ///
  /// In en, this message translates to:
  /// **'Helper wages'**
  String get reportHelperEarned;

  /// No description provided for @reportHelperPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid to helpers'**
  String get reportHelperPaid;

  /// No description provided for @reportWorkCost.
  ///
  /// In en, this message translates to:
  /// **'Cost of work'**
  String get reportWorkCost;

  /// No description provided for @reportPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get reportPaidOut;

  /// No description provided for @reportKarigarsHeader.
  ///
  /// In en, this message translates to:
  /// **'Karigars'**
  String get reportKarigarsHeader;

  /// No description provided for @reportHelpersHeader.
  ///
  /// In en, this message translates to:
  /// **'Helpers'**
  String get reportHelpersHeader;

  /// No description provided for @reportNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing happened in these dates.'**
  String get reportNothing;

  /// No description provided for @reportPieceLine.
  ///
  /// In en, this message translates to:
  /// **'{good} good • {repair} repair • {waste} waste'**
  String reportPieceLine(int good, int repair, int waste);

  /// No description provided for @reportPaidLine.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String reportPaidLine(String amount);

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupTitle;

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup made yet'**
  String get backupNever;

  /// No description provided for @backupLastOn.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String backupLastOn(String date);

  /// No description provided for @backupHelp.
  ///
  /// In en, this message translates to:
  /// **'A backup file holds all your data. Keep a copy outside this phone, for example on Google Drive.'**
  String get backupHelp;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Back up and share'**
  String get backupShare;

  /// No description provided for @backupShareHint.
  ///
  /// In en, this message translates to:
  /// **'Send the file to Google Drive, WhatsApp or e-mail.'**
  String get backupShareHint;

  /// No description provided for @backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save to phone'**
  String get backupSave;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup file saved'**
  String get backupSaved;

  /// No description provided for @backupShared.
  ///
  /// In en, this message translates to:
  /// **'Backup file ready'**
  String get backupShared;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not make the backup. Please try again.'**
  String get backupFailed;

  /// No description provided for @backupReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up your data'**
  String get backupReminderTitle;

  /// No description provided for @backupReminderNever.
  ///
  /// In en, this message translates to:
  /// **'You have not made a backup yet.'**
  String get backupReminderNever;

  /// No description provided for @backupReminderOld.
  ///
  /// In en, this message translates to:
  /// **'Last backup was {days} days ago.'**
  String backupReminderOld(int days);

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreTitle;

  /// No description provided for @restoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Replaces everything in the app with a backup file. Make a backup first if the current data matters.'**
  String get restoreHelp;

  /// No description provided for @restorePick.
  ///
  /// In en, this message translates to:
  /// **'Choose backup file'**
  String get restorePick;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Backup made on {date}. Karigars: {karigars}, helpers: {helpers}, lots: {lots}, payments: {payments}. Everything in the app now will be replaced. This cannot be undone.'**
  String restoreConfirmBody(
    String date,
    int karigars,
    int helpers,
    int lots,
    int payments,
  );

  /// No description provided for @restoreUnknownDate.
  ///
  /// In en, this message translates to:
  /// **'an unknown date'**
  String get restoreUnknownDate;

  /// No description provided for @restoreAction.
  ///
  /// In en, this message translates to:
  /// **'Replace data'**
  String get restoreAction;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Data restored'**
  String get restoreDone;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore. Nothing was changed.'**
  String get restoreFailed;

  /// No description provided for @restoreBadFile.
  ///
  /// In en, this message translates to:
  /// **'This is not a readable backup file.'**
  String get restoreBadFile;

  /// No description provided for @restoreNotOurs.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Gayatri Handicraft backup.'**
  String get restoreNotOurs;

  /// No description provided for @restoreTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of the app. Update the app first.'**
  String get restoreTooNew;

  /// No description provided for @onlineBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Online backup'**
  String get onlineBackupTitle;

  /// No description provided for @onlineBackupNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Not set up yet'**
  String get onlineBackupNotSetUp;

  /// No description provided for @onlineBackupLastOn.
  ///
  /// In en, this message translates to:
  /// **'Last online backup: {date}'**
  String onlineBackupLastOn(String date);

  /// No description provided for @onlineBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'Needs internet. Saves a copy in your own private Supabase storage.'**
  String get onlineBackupHelp;

  /// No description provided for @onlineBackupUrl.
  ///
  /// In en, this message translates to:
  /// **'Project URL'**
  String get onlineBackupUrl;

  /// No description provided for @onlineBackupAnonKey.
  ///
  /// In en, this message translates to:
  /// **'Anon / publishable key'**
  String get onlineBackupAnonKey;

  /// No description provided for @onlineBackupEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get onlineBackupEmail;

  /// No description provided for @onlineBackupPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get onlineBackupPassword;

  /// No description provided for @onlineBackupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Only needed when signing in'**
  String get onlineBackupPasswordHint;

  /// No description provided for @onlineBackupSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in & test'**
  String get onlineBackupSignIn;

  /// No description provided for @onlineBackupSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get onlineBackupSignedInAs;

  /// No description provided for @onlineBackupSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get onlineBackupSignOut;

  /// No description provided for @onlineBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get onlineBackupNow;

  /// No description provided for @onlineBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Online backup saved'**
  String get onlineBackupDone;

  /// No description provided for @onlineBackupSignedInOk.
  ///
  /// In en, this message translates to:
  /// **'Signed in to Supabase'**
  String get onlineBackupSignedInOk;

  /// No description provided for @onlineBackupSignedOutOk.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get onlineBackupSignedOutOk;

  /// No description provided for @onlineBackupCopies.
  ///
  /// In en, this message translates to:
  /// **'Online copies'**
  String get onlineBackupCopies;

  /// No description provided for @onlineBackupRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get onlineBackupRefresh;

  /// No description provided for @onlineBackupNoCopies.
  ///
  /// In en, this message translates to:
  /// **'No online copies yet.'**
  String get onlineBackupNoCopies;

  /// No description provided for @onlineBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from online'**
  String get onlineBackupRestore;

  /// No description provided for @onlineBackupChooseCopy.
  ///
  /// In en, this message translates to:
  /// **'Tap a copy below to restore it.'**
  String get onlineBackupChooseCopy;

  /// No description provided for @onlineBackupInvalidConfig.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid https:// URL, key and e-mail.'**
  String get onlineBackupInvalidConfig;

  /// No description provided for @onlineBackupPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the password to sign in.'**
  String get onlineBackupPasswordRequired;

  /// No description provided for @onlineBackupErrNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection or server unreachable.'**
  String get onlineBackupErrNoInternet;

  /// No description provided for @onlineBackupErrWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong e-mail or password.'**
  String get onlineBackupErrWrongPassword;

  /// No description provided for @onlineBackupErrInvalidKey.
  ///
  /// In en, this message translates to:
  /// **'The key was not accepted. Copy the anon / publishable key again.'**
  String get onlineBackupErrInvalidKey;

  /// No description provided for @onlineBackupErrSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please sign in again.'**
  String get onlineBackupErrSessionExpired;

  /// No description provided for @onlineBackupErrNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Enter Project URL, key and e-mail first.'**
  String get onlineBackupErrNotConfigured;

  /// No description provided for @onlineBackupErrBucket.
  ///
  /// In en, this message translates to:
  /// **'Storage bucket not found or access denied.'**
  String get onlineBackupErrBucket;

  /// No description provided for @onlineBackupErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Backup file is too large to upload.'**
  String get onlineBackupErrTooLarge;

  /// No description provided for @onlineBackupErrServer.
  ///
  /// In en, this message translates to:
  /// **'Supabase server error. Try again later.'**
  String get onlineBackupErrServer;

  /// No description provided for @onlineBackupErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'Online backup failed. Please try again.'**
  String get onlineBackupErrUnknown;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @shopNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopNameLabel;

  /// No description provided for @shopNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the shop name'**
  String get shopNameRequired;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Leave without saving?'**
  String get discardChangesBody;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'gu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
