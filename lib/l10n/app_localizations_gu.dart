// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Gujarati (`gu`).
class AppLocalizationsGu extends AppLocalizations {
  AppLocalizationsGu([String locale = 'gu']) : super(locale);

  @override
  String get appTitle => 'ગાયત્રી હેન્ડીક્રાફ્ટ';

  @override
  String get navHome => 'હોમ';

  @override
  String get navKarigar => 'કારીગર';

  @override
  String get navHelpers => 'હેલ્પર';

  @override
  String get navMore => 'વધુ';

  @override
  String get overviewTitle => 'સારાંશ';

  @override
  String get statActiveKarigars => 'ચાલુ કારીગર';

  @override
  String get statToPay => 'કારીગરને ચૂકવવાના';

  @override
  String get statAdvance => 'કારીગર પાસે એડવાન્સ';

  @override
  String get karigarTitle => 'કારીગર';

  @override
  String get searchHint => 'નામ, ફોન અથવા વિસ્તારથી શોધો';

  @override
  String get filterActive => 'ચાલુ';

  @override
  String get filterInactive => 'બંધ';

  @override
  String get filterAll => 'બધા';

  @override
  String get addKarigar => 'કારીગર ઉમેરો';

  @override
  String get editKarigar => 'કારીગર સુધારો';

  @override
  String get emptyKarigar => 'હજુ કોઈ કારીગર નથી. શરૂ કરવા કારીગર ઉમેરો દબાવો.';

  @override
  String get noMatches => 'શોધ મુજબ કોઈ કારીગર મળ્યા નથી.';

  @override
  String get fieldName => 'નામ';

  @override
  String get fieldPhone => 'ફોન નંબર';

  @override
  String get fieldArea => 'ગામ અથવા વિસ્તાર';

  @override
  String get fieldNotes => 'નોંધ';

  @override
  String get nameRequired => 'કૃપા કરીને નામ લખો';

  @override
  String get phoneInvalid => 'સાચો ફોન નંબર લખો અથવા ખાલી રાખો';

  @override
  String get save => 'સાચવો';

  @override
  String get cancel => 'રદ કરો';

  @override
  String get delete => 'કાઢી નાખો';

  @override
  String get edit => 'સુધારો';

  @override
  String get call => 'કૉલ કરો';

  @override
  String get statusActive => 'ચાલુ';

  @override
  String get statusInactive => 'બંધ';

  @override
  String get markInactive => 'બંધ કરો';

  @override
  String get markActive => 'ચાલુ કરો';

  @override
  String balanceToPay(String amount) {
    return 'ચૂકવવાના $amount';
  }

  @override
  String balanceAdvance(String amount) {
    return 'એડવાન્સ $amount';
  }

  @override
  String get balanceSettled => 'ચૂકતે';

  @override
  String get deleteKarigarTitle => 'કારીગર કાઢી નાખવું છે?';

  @override
  String deleteKarigarBody(String name) {
    return '$name દૂર થશે. આ પાછું નહીં આવી શકે.';
  }

  @override
  String get cannotDeleteHasRecords =>
      'આ કારીગરના લોટ અથવા ચુકવણી છે, તેથી કાઢી શકાતા નથી. તેને બંધ કરી શકો છો.';

  @override
  String get karigarSaved => 'કારીગર સાચવ્યા';

  @override
  String get khataTitle => 'ખાતું';

  @override
  String get viewKhata => 'ખાતું';

  @override
  String get khataEmpty => 'ખાતામાં હજુ કંઈ નથી.';

  @override
  String get statEarned => 'કમાણી';

  @override
  String get statPaid => 'ચૂકવ્યા';

  @override
  String get statAdjust => 'દંડ / બોનસ';

  @override
  String ledgerEarned(String billNo, int count) {
    return 'બિલ $billNo: $count સારા પીસ મળ્યા';
  }

  @override
  String get ledgerPayment => 'ચુકવણી';

  @override
  String get ledgerPenalty => 'દંડ';

  @override
  String get ledgerBonus => 'બોનસ';

  @override
  String ledgerForBill(String billNo) {
    return 'બિલ $billNo માટે';
  }

  @override
  String get addPayment => 'ચુકવણી ઉમેરો';

  @override
  String get editPayment => 'ચુકવણી સુધારો';

  @override
  String get paymentAmount => 'રકમ';

  @override
  String get paymentDate => 'ચુકવણીની તારીખ';

  @override
  String get paymentMode => 'ચુકવણીની રીત';

  @override
  String get modeCash => 'રોકડ';

  @override
  String get modeUpi => 'UPI';

  @override
  String get forBill => 'બિલ માટે (મરજિયાત)';

  @override
  String get noBill => 'કોઈ ખાસ બિલ માટે નહીં';

  @override
  String get paymentNotes => 'નોંધ';

  @override
  String get paymentSaved => 'ચુકવણી સાચવી';

  @override
  String get deletePaymentTitle => 'ચુકવણી કાઢી નાખવી છે?';

  @override
  String get deletePaymentBody => 'આ ચુકવણી ખાતામાંથી દૂર થશે.';

  @override
  String afterToPay(String amount) {
    return 'આ પછી ચૂકવવાના $amount રહેશે';
  }

  @override
  String afterAdvance(String amount) {
    return 'આ પછી $amount એડવાન્સ બાકી રહેશે';
  }

  @override
  String get afterSettled => 'આ પછી ખાતું ચૂકતે થશે';

  @override
  String get adjustmentTitle => 'દંડ અથવા બોનસ';

  @override
  String get editAdjustment => 'દંડ અથવા બોનસ સુધારો';

  @override
  String get kindPenalty => 'દંડ';

  @override
  String get kindBonus => 'બોનસ';

  @override
  String get adjustmentHelpPenalty => 'ચૂકવવાની રકમમાંથી દંડ કપાશે.';

  @override
  String get adjustmentHelpBonus => 'ચૂકવવાની રકમમાં બોનસ ઉમેરાશે.';

  @override
  String get adjustmentReason => 'કારણ';

  @override
  String get adjustmentReasonRequired => 'કારણ લખો';

  @override
  String get adjustmentDate => 'તારીખ';

  @override
  String get adjustmentSaved => 'સાચવ્યું';

  @override
  String get deleteAdjustmentTitle => 'આ એન્ટ્રી કાઢી નાખવી છે?';

  @override
  String get deleteAdjustmentBody => 'તે ખાતામાંથી દૂર થશે.';

  @override
  String lotsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count લોટ',
      one: '1 લોટ',
      zero: 'હજુ કોઈ લોટ નથી',
    );
    return '$_temp0';
  }

  @override
  String get lotsTitle => 'લોટ';

  @override
  String get newLot => 'નવો લોટ';

  @override
  String get editLot => 'લોટ સુધારો';

  @override
  String get noLotsYet => 'હજુ કોઈ લોટ નથી. કાચો માલ આપો ત્યારે નવો લોટ દબાવો.';

  @override
  String get lotBillNo => 'બિલ નં.';

  @override
  String get lotIssueDate => 'આપ્યાની તારીખ';

  @override
  String get lotDueDate => 'મુદત તારીખ';

  @override
  String get lotDueDateNone => 'મુદત તારીખ નથી';

  @override
  String get lotRawMaterial => 'કાચા માલની રકમ (બિલમાં દેખાશે)';

  @override
  String get lotNotes => 'નોંધ';

  @override
  String get itemsTitle => 'વસ્તુઓ';

  @override
  String get addItem => 'વસ્તુ ઉમેરો';

  @override
  String get removeItem => 'વસ્તુ દૂર કરો';

  @override
  String itemNumber(int number) {
    return 'વસ્તુ $number';
  }

  @override
  String get itemCategory => 'પ્રકાર';

  @override
  String get categoryPurse => 'પર્સ';

  @override
  String get categoryKurti => 'કુર્તી';

  @override
  String get categoryCoatSuit => 'કોટ સૂટ';

  @override
  String get categoryOther => 'અન્ય';

  @override
  String get itemName => 'વસ્તુનું નામ';

  @override
  String get itemVariety => 'વેરાયટી';

  @override
  String get itemSize => 'સાઇઝ';

  @override
  String get itemQty => 'જથ્થો (પીસ)';

  @override
  String get itemRate => 'પીસ દીઠ ભાવ';

  @override
  String get required => 'જરૂરી છે';

  @override
  String get qtyInvalid => '0 થી વધુ પૂરો આંકડો લખો';

  @override
  String get rateInvalid => 'સાચો ભાવ લખો';

  @override
  String get amountInvalid => 'સાચી રકમ લખો';

  @override
  String get billNoRequired => 'બિલ નંબર લખો';

  @override
  String get billNoUsedTitle => 'બિલ નંબર પહેલેથી વપરાયેલ છે';

  @override
  String billNoUsedBody(String billNo) {
    return 'બિલ નં. $billNo આ કારીગરના બીજા લોટમાં વપરાયેલ છે. છતાં વાપરવો છે?';
  }

  @override
  String get useAnyway => 'છતાં વાપરો';

  @override
  String get changeIt => 'બદલો';

  @override
  String get lotSaved => 'લોટ સાચવ્યો';

  @override
  String get deleteLotTitle => 'લોટ કાઢી નાખવો છે?';

  @override
  String deleteLotBody(String billNo) {
    return 'બિલ $billNo તેની બધી વસ્તુઓ અને મળેલા પીસ સાથે દૂર થશે. આ પાછું નહીં આવી શકે.';
  }

  @override
  String lotBillTitle(String billNo) {
    return 'બિલ $billNo';
  }

  @override
  String get lotLate => 'મોડું';

  @override
  String get lotDone => 'પૂર્ણ';

  @override
  String lotPiecesGiven(int count) {
    return '$count આપ્યા';
  }

  @override
  String lotPiecesPending(int count) {
    return '$count બાકી';
  }

  @override
  String lotDueOn(String date) {
    return 'મુદત $date';
  }

  @override
  String lotGivenOn(String date) {
    return 'આપ્યા $date';
  }

  @override
  String get rawMaterial => 'કાચો માલ';

  @override
  String get orderValue => 'ઓર્ડર રકમ';

  @override
  String get earnedSoFar => 'અત્યારની કમાણી';

  @override
  String get given => 'આપ્યા';

  @override
  String get good => 'સારા';

  @override
  String get repair => 'રિપેર';

  @override
  String get waste => 'વેસ્ટ';

  @override
  String get pending => 'બાકી';

  @override
  String get lotErrRemovedItem =>
      'આ વસ્તુના પીસ મળી ગયા હોવાથી તે દૂર કરી શકાતી નથી.';

  @override
  String get lotErrQty => 'જથ્થો પહેલેથી મળેલા પીસથી ઓછો ન હોઈ શકે.';

  @override
  String get receiptsTitle => 'મળેલા પીસ';

  @override
  String get receivePieces => 'પીસ જમા લો';

  @override
  String get editReceipt => 'રસીદ સુધારો';

  @override
  String get noReceiptsYet => 'હજુ કંઈ મળ્યું નથી.';

  @override
  String get receiptDate => 'મળ્યાની તારીખ';

  @override
  String get receiptNotes => 'નોંધ';

  @override
  String pendingNow(int count) {
    return 'હાલ બાકી: $count';
  }

  @override
  String get receiptHelp =>
      'સારા પીસનો જ હિસાબ થશે. રિપેર પીસ કારીગર પાસે પાછા જશે અને બાકી રહેશે. વેસ્ટ પીસના પૈસા નહીં મળે.';

  @override
  String get defectReason => 'રિપેર અથવા વેસ્ટનું કારણ';

  @override
  String get reasonRequired => 'રિપેર અથવા વેસ્ટ પીસનું કારણ લખો';

  @override
  String get reasonStitching => 'સિલાઈ';

  @override
  String get reasonWrongSize => 'ખોટી સાઇઝ';

  @override
  String get reasonStain => 'ડાઘ કે નિશાન';

  @override
  String get reasonZipChain => 'ઝિપ કે ચેન';

  @override
  String get reasonCutting => 'કટિંગ ભૂલ';

  @override
  String get piecesInvalid => 'પૂરો આંકડો લખો';

  @override
  String piecesTooMany(int count) {
    return 'સારા + રિપેર + વેસ્ટ બાકી ($count) થી વધુ ન હોઈ શકે';
  }

  @override
  String get enterAtLeastOnePiece => 'ઓછામાં ઓછો એક પીસ લખો';

  @override
  String get receiptSaved => 'રસીદ સાચવી';

  @override
  String receiptEarns(String amount) {
    return 'આ રસીદની કમાણી $amount';
  }

  @override
  String receivedOn(String date) {
    return 'મળ્યા $date';
  }

  @override
  String get deleteReceiptTitle => 'રસીદ કાઢી નાખવી છે?';

  @override
  String get deleteReceiptBody => 'આ રસીદ દૂર થશે અને તે પીસ ફરી બાકી ગણાશે.';

  @override
  String get receiptErrTooMany =>
      'આપેલા પીસ કરતાં વધુ પીસ જમા થયા છે. કૃપા કરીને આંકડા તપાસો.';

  @override
  String get receiptErrWrongLot => 'એક વસ્તુ આ લોટની નથી.';

  @override
  String get allReceived => 'બધું મળી ગયું છે. કંઈ બાકી નથી.';

  @override
  String get helpersTitle => 'હેલ્પર';

  @override
  String get moreTitle => 'વધુ';

  @override
  String get shopName => 'Gayatri Handicraft';

  @override
  String get shopPhone => '6352077465';

  @override
  String get languageTitle => 'ભાષા';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGujarati => 'ગુજરાતી';

  @override
  String get billDocBill => 'બિલ';

  @override
  String get billDocSlip => 'દૈનિક સ્લિપ';

  @override
  String get billNoShort => 'બિલ નં.';

  @override
  String get billKarigar => 'કારીગર';

  @override
  String get billPhone => 'ફોન';

  @override
  String get billItemsGiven => 'આપેલી વસ્તુઓ';

  @override
  String get billColItem => 'વસ્તુ';

  @override
  String get billColRate => 'ભાવ';

  @override
  String get billColAmount => 'રકમ';

  @override
  String get billColDate => 'તારીખ';

  @override
  String get billColReason => 'કારણ';

  @override
  String get billColBill => 'બિલ';

  @override
  String get billReceived => 'મળેલા પીસ';

  @override
  String get billMoney => 'ચુકવણી, દંડ અને બોનસ';

  @override
  String get billPrevious => 'પાછલું ખાતું';

  @override
  String get billAdjust => 'બોનસ − દંડ';

  @override
  String get billBalanceNow => 'હાલનું ખાતું';

  @override
  String get billTotal => 'કુલ';

  @override
  String billPrepared(String date) {
    return 'તૈયાર કર્યા તારીખ $date';
  }

  @override
  String get billPageTitle => 'બિલ';

  @override
  String get slipPageTitle => 'દિવસની સ્લિપ';

  @override
  String get viewBillPdf => 'બિલ PDF';

  @override
  String get daySlip => 'દિવસની સ્લિપ';

  @override
  String get slipPickDate => 'સ્લિપ માટે દિવસ પસંદ કરો';

  @override
  String get billCreateFailed => 'PDF બની શક્યું નહીં. ફરી પ્રયાસ કરો.';

  @override
  String get shopDetails => 'દુકાનની વિગત';

  @override
  String get shopGujaratiName => 'ગુજરાતીમાં દુકાનનું નામ';

  @override
  String get shopTagline => 'ટેગલાઇન (નામની નીચે છપાશે)';

  @override
  String get shopPhone2 => 'બીજો ફોન નંબર';

  @override
  String get shopEmail => 'ઈ-મેલ';

  @override
  String get emailInvalid => 'સાચો ઈ-મેલ લખો અથવા ખાલી રાખો';

  @override
  String get shopAddress => 'સરનામું (બિલ પર છપાશે)';

  @override
  String get shopAddressHint => 'દુકાનનું સરનામું';

  @override
  String get shopSaved => 'દુકાનની વિગત સાચવી';

  @override
  String get billPaperMobile => 'મો.';

  @override
  String get billPaperNo => 'નં.';

  @override
  String get billPaperDate => 'તારીખ :';

  @override
  String get billPaperName => 'નામ';

  @override
  String get billPaperSr => 'ક્રમ';

  @override
  String get billPaperItemDetails => 'માલની વિગત';

  @override
  String get billPaperQty => 'નંગ';

  @override
  String get billPaperRate => 'ભાવ';

  @override
  String get billPaperAmount => 'રકમ રૂ.';

  @override
  String get billPaperReceiverSign => 'માલ લેનારની સહી';

  @override
  String billPaperForShop(String shop) {
    return '$shop વતી';
  }

  @override
  String get addHelper => 'હેલ્પર ઉમેરો';

  @override
  String get editHelper => 'હેલ્પર સુધારો';

  @override
  String get emptyHelpers =>
      'હજુ કોઈ હેલ્પર નથી. દુકાન કે ગોડાઉનના કામદાર ઉમેરવા હેલ્પર ઉમેરો દબાવો.';

  @override
  String get helperRate => 'કલાક દીઠ ભાવ';

  @override
  String get helperSaved => 'હેલ્પર સાચવ્યા';

  @override
  String helperPerHour(String rate) {
    return 'કલાક દીઠ $rate';
  }

  @override
  String helperHours(String hours) {
    return '$hours કલાક';
  }

  @override
  String get deleteHelperTitle => 'હેલ્પર કાઢી નાખવું છે?';

  @override
  String get deleteHelperBody => 'આ હેલ્પર દૂર થશે. આ પાછું નહીં આવી શકે.';

  @override
  String get cannotDeleteHelper =>
      'આ હેલ્પરના કલાક અથવા ચુકવણી છે, તેથી કાઢી શકાતા નથી. તેને બંધ કરી શકો છો.';

  @override
  String get helperHistory => 'કલાક અને ચુકવણી';

  @override
  String get helperHistoryEmpty => 'હજુ કોઈ કલાક કે ચુકવણી નથી.';

  @override
  String get addHours => 'કલાક ઉમેરો';

  @override
  String get editHours => 'કલાક સુધારો';

  @override
  String get hoursWorked => 'કામના કલાક';

  @override
  String get hoursOvertime => 'ઓવરટાઇમ કલાક';

  @override
  String get hoursRate => 'કલાક દીઠ ભાવ (આ દિવસ)';

  @override
  String get hoursDay => 'દિવસ';

  @override
  String get hoursInvalid => '8 અથવા 8.5 જેવા કલાક લખો';

  @override
  String get hoursNeeded => 'કામના કલાક અથવા ઓવરટાઇમ લખો';

  @override
  String get hoursTooMany => 'એક દિવસમાં 24 કલાકથી વધુ ન હોઈ શકે';

  @override
  String hoursEarns(String amount) {
    return 'આ દિવસની કમાણી $amount';
  }

  @override
  String get hoursDayExists => 'આ દિવસના કલાક પહેલેથી છે. સાચવવાથી તે બદલાશે.';

  @override
  String get hoursSaved => 'કલાક સાચવ્યા';

  @override
  String get deleteHoursTitle => 'આ કલાક કાઢી નાખવા છે?';

  @override
  String get deleteHoursBody => 'આ દિવસ ખાતામાંથી દૂર થશે.';

  @override
  String helperWorkedLine(String hours) {
    return '$hours કલાક કામ કર્યું';
  }

  @override
  String helperWorkedOvertime(String hours, String overtime) {
    return '$hours કલાક + $overtime કલાક ઓવરટાઇમ';
  }

  @override
  String helperAtRate(String rate) {
    return 'કલાક દીઠ $rate લેખે';
  }

  @override
  String get helperSlip => 'સ્લિપ';

  @override
  String get helperSlipTitle => 'હેલ્પર સ્લિપ';

  @override
  String get slipPickRange => 'સ્લિપ માટે તારીખ પસંદ કરો';

  @override
  String get helperPaymentSaved => 'ચુકવણી સાચવી';

  @override
  String get slipHelperDoc => 'હેલ્પર સ્લિપ';

  @override
  String get slipPeriod => 'સમયગાળો';

  @override
  String get slipDays => 'કામ કરેલા દિવસો';

  @override
  String get slipColHours => 'કલાક';

  @override
  String get slipColOvertime => 'ઓવરટાઇમ';

  @override
  String get slipColTotalHours => 'કુલ કલાક';

  @override
  String get slipPayments => 'ચુકવણી અને એડવાન્સ';

  @override
  String get statHelpersToPay => 'હેલ્પરને ચૂકવવાના';

  @override
  String get statOpenLots => 'ચાલુ લોટ';

  @override
  String get statPendingPieces => 'બાકી પીસ';

  @override
  String get statReceivedToday => 'આજે મળેલા';

  @override
  String get overviewLate => 'મોડા લોટ';

  @override
  String get overviewNoLate => 'કોઈ લોટ મોડું નથી. બધું સમયસર છે.';

  @override
  String overviewLateMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count વધુ મોડા લોટ',
      one: '+1 વધુ મોડો લોટ',
    );
    return '$_temp0';
  }

  @override
  String overviewLateLine(String bill, String date, int count) {
    return 'બિલ $bill • મુદત $date • $count બાકી';
  }

  @override
  String get overviewOwed => 'કારીગરને ચૂકવવાના';

  @override
  String get overviewOwedNone => 'કોઈને કંઈ ચૂકવવાનું નથી.';

  @override
  String get reportsTitle => 'રિપોર્ટ';

  @override
  String get reportsSubtitle => 'કોઈ પણ તારીખના પીસ, કામ અને ચુકવણી';

  @override
  String get reportToday => 'આજ';

  @override
  String get reportLast7 => 'છેલ્લા 7 દિવસ';

  @override
  String get reportThisMonth => 'આ મહિનો';

  @override
  String get reportLastMonth => 'ગયો મહિનો';

  @override
  String get reportCustom => 'તારીખ પસંદ કરો';

  @override
  String get reportPickRange => 'રિપોર્ટ માટે તારીખ પસંદ કરો';

  @override
  String get reportPieces => 'મળેલા પીસ';

  @override
  String get reportGood => 'સારા';

  @override
  String get reportRepair => 'રિપેર';

  @override
  String get reportWaste => 'વેસ્ટ';

  @override
  String get reportKarigarWork => 'કારીગરનું કામ';

  @override
  String get reportKarigarWorkHelp => 'સારા પીસ × ભાવ, વત્તા બોનસ, ઓછા દંડ';

  @override
  String get reportPaidKarigars => 'કારીગરને ચૂકવ્યા';

  @override
  String get reportHelperHours => 'હેલ્પરના કલાક';

  @override
  String get reportHelperEarned => 'હેલ્પરની મજૂરી';

  @override
  String get reportHelperPaid => 'હેલ્પરને ચૂકવ્યા';

  @override
  String get reportWorkCost => 'કામનો ખર્ચ';

  @override
  String get reportPaidOut => 'કુલ ચૂકવ્યા';

  @override
  String get reportKarigarsHeader => 'કારીગર';

  @override
  String get reportHelpersHeader => 'હેલ્પર';

  @override
  String get reportNothing => 'આ તારીખોમાં કંઈ થયું નથી.';

  @override
  String reportPieceLine(int good, int repair, int waste) {
    return '$good સારા • $repair રિપેર • $waste વેસ્ટ';
  }

  @override
  String reportPaidLine(String amount) {
    return 'ચૂકવ્યા $amount';
  }

  @override
  String get backupTitle => 'બેકઅપ અને રિસ્ટોર';

  @override
  String get backupNever => 'હજુ કોઈ બેકઅપ લીધો નથી';

  @override
  String backupLastOn(String date) {
    return 'છેલ્લો બેકઅપ: $date';
  }

  @override
  String get backupHelp =>
      'બેકઅપ ફાઇલમાં તમારો બધો ડેટા રહે છે. ફોનની બહાર પણ એક નકલ રાખો, જેમ કે Google Drive પર.';

  @override
  String get backupShare => 'બેકઅપ બનાવી શેર કરો';

  @override
  String get backupShareHint =>
      'ફાઇલ Google Drive, WhatsApp અથવા ઈ-મેલ પર મોકલો.';

  @override
  String get backupSave => 'ફોનમાં સાચવો';

  @override
  String get backupSaved => 'બેકઅપ ફાઇલ સાચવી';

  @override
  String get backupShared => 'બેકઅપ ફાઇલ તૈયાર છે';

  @override
  String get backupFailed => 'બેકઅપ બની શક્યું નહીં. ફરી પ્રયાસ કરો.';

  @override
  String get backupReminderTitle => 'ડેટાનો બેકઅપ લો';

  @override
  String get backupReminderNever => 'તમે હજુ સુધી બેકઅપ લીધો નથી.';

  @override
  String backupReminderOld(int days) {
    return 'છેલ્લો બેકઅપ $days દિવસ પહેલાં લીધો હતો.';
  }

  @override
  String get restoreTitle => 'રિસ્ટોર';

  @override
  String get restoreHelp =>
      'બેકઅપ ફાઇલથી એપનો બધો ડેટા બદલાઈ જશે. હાલનો ડેટા મહત્વનો હોય તો પહેલાં બેકઅપ લઈ લો.';

  @override
  String get restorePick => 'બેકઅપ ફાઇલ પસંદ કરો';

  @override
  String get restoreConfirmTitle => 'બધો ડેટા બદલવો છે?';

  @override
  String restoreConfirmBody(
    String date,
    int karigars,
    int helpers,
    int lots,
    int payments,
  ) {
    return 'બેકઅપ તારીખ $date. કારીગર: $karigars, હેલ્પર: $helpers, લોટ: $lots, ચુકવણી: $payments. એપનો હાલનો બધો ડેટા બદલાઈ જશે. આ પાછું નહીં આવી શકે.';
  }

  @override
  String get restoreUnknownDate => 'અજાણી તારીખ';

  @override
  String get restoreAction => 'ડેટા બદલો';

  @override
  String get restoreDone => 'ડેટા રિસ્ટોર થયો';

  @override
  String get restoreFailed => 'રિસ્ટોર થઈ શક્યું નહીં. કંઈ બદલાયું નથી.';

  @override
  String get restoreBadFile => 'આ વાંચી શકાય તેવી બેકઅપ ફાઇલ નથી.';

  @override
  String get restoreNotOurs => 'આ ફાઇલ ગાયત્રી હેન્ડીક્રાફ્ટનું બેકઅપ નથી.';

  @override
  String get restoreTooNew =>
      'આ બેકઅપ એપના નવા વર્ઝનથી બનેલું છે. પહેલાં એપ અપડેટ કરો.';

  @override
  String get onlineBackupTitle => 'ઓનલાઇન બેકઅપ';

  @override
  String get onlineBackupNotSetUp => 'હજુ સેટ કરેલ નથી';

  @override
  String onlineBackupLastOn(String date) {
    return 'છેલ્લો ઓનલાઇન બેકઅપ: $date';
  }

  @override
  String get onlineBackupHelp =>
      'ઇન્ટરનેટ જરૂરી છે. તમારા પોતાના ખાનગી Supabase સ્ટોરેજમાં નકલ સાચવે છે.';

  @override
  String get onlineBackupUrl => 'પ્રોજેક્ટ URL';

  @override
  String get onlineBackupAnonKey => 'Anon / પબ્લિશેબલ કી';

  @override
  String get onlineBackupEmail => 'ઈ-મેલ';

  @override
  String get onlineBackupPassword => 'પાસવર્ડ';

  @override
  String get onlineBackupPasswordHint => 'ફક્ત સાઇન ઇન કરતી વખતે જરૂરી';

  @override
  String get onlineBackupSignIn => 'સાઇન ઇન અને ટેસ્ટ';

  @override
  String get onlineBackupSignedInAs => 'સાઇન ઇન થયેલ છે';

  @override
  String get onlineBackupSignOut => 'સાઇન આઉટ';

  @override
  String get onlineBackupNow => 'હમણાં બેકઅપ લો';

  @override
  String get onlineBackupDone => 'ઓનલાઇન બેકઅપ સાચવ્યો';

  @override
  String get onlineBackupSignedInOk => 'Supabase માં સાઇન ઇન થયું';

  @override
  String get onlineBackupSignedOutOk => 'સાઇન આઉટ થયું';

  @override
  String get onlineBackupCopies => 'ઓનલાઇન નકલો';

  @override
  String get onlineBackupRefresh => 'રિફ્રેશ';

  @override
  String get onlineBackupNoCopies => 'હજુ કોઈ ઓનલાઇન નકલ નથી.';

  @override
  String get onlineBackupRestore => 'ઓનલાઇનમાંથી રિસ્ટોર';

  @override
  String get onlineBackupChooseCopy => 'રિસ્ટોર કરવા નીચેની કોઈ નકલ પસંદ કરો.';

  @override
  String get onlineBackupInvalidConfig =>
      'સાચું https:// URL, કી અને ઈ-મેલ લખો.';

  @override
  String get onlineBackupPasswordRequired => 'સાઇન ઇન કરવા પાસવર્ડ લખો.';

  @override
  String get onlineBackupErrNoInternet =>
      'ઇન્ટરનેટ નથી અથવા સર્વર મળ્યું નહીં.';

  @override
  String get onlineBackupErrWrongPassword => 'ખોટો ઈ-મેલ અથવા પાસવર્ડ.';

  @override
  String get onlineBackupErrInvalidKey =>
      'કી સ્વીકારાઈ નથી. anon / publishable કી ફરી કૉપી કરો.';

  @override
  String get onlineBackupErrSessionExpired =>
      'સેશન સમાપ્ત થયું. ફરી સાઇન ઇન કરો.';

  @override
  String get onlineBackupErrNotConfigured =>
      'પહેલાં પ્રોજેક્ટ URL, કી અને ઈ-મેલ લખો.';

  @override
  String get onlineBackupErrBucket =>
      'સ્ટોરેજ બકેટ મળ્યું નહીં અથવા પરવાનગી નથી.';

  @override
  String get onlineBackupErrTooLarge =>
      'બેકઅપ ફાઇલ અપલોડ કરવા માટે બહુ મોટી છે.';

  @override
  String get onlineBackupErrServer =>
      'Supabase સર્વર ભૂલ. થોડી વાર પછી ફરી પ્રયાસ કરો.';

  @override
  String get onlineBackupErrUnknown =>
      'ઓનલાઇન બેકઅપ નિષ્ફળ ગયું. ફરી પ્રયાસ કરો.';

  @override
  String get errorGeneric => 'કંઈક ખોટું થયું. ફરી પ્રયાસ કરો.';

  @override
  String get retry => 'ફરી પ્રયાસ કરો';

  @override
  String get shopNameLabel => 'દુકાનનું નામ';

  @override
  String get shopNameRequired => 'દુકાનનું નામ લખો';

  @override
  String get discardChangesTitle => 'ફેરફારો કાઢી નાખવા?';

  @override
  String get discardChangesBody =>
      'તમારા ફેરફારો સાચવ્યા નથી. સાચવ્યા વગર બહાર જવું છે?';

  @override
  String get keepEditing => 'લખવાનું ચાલુ રાખો';

  @override
  String get discard => 'કાઢી નાખો';
}
