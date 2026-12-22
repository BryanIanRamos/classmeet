import '../../models/review_center.dart';

/// The sample review center (CF7).
const cpaReviewButuan = 'cpa-review-butuan';

/// CF7's review center as of [now]: the board exam 214 days ahead and the
/// next mock exam on the first Saturday at least three days away, 8:00 AM
/// (the design's "Sat, Oct 18 · 8:00 AM").
ReviewCenter cpaReviewButuanAt(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final inThreeDays = today.add(const Duration(days: 3));
  final toSaturday = (DateTime.saturday - inThreeDays.weekday) % 7;
  final examDay = inThreeDays.add(Duration(days: toSaturday));
  return ReviewCenter(
    id: cpaReviewButuan,
    name: 'CPA Review Butuan',
    kind: 'Organization',
    batch: 'Batch 2027',
    exam: 'May board exam',
    verified: true,
    boardExamOn: today.add(const Duration(days: 214)),
    mockExamsTaken: 2,
    mockExamsTotal: 6,
    readiness: 0.58,
    programs: const [
      ReviewProgram(
        id: 'far',
        code: 'FAR',
        title: 'Financial Accounting',
        reviewer: 'Prof. Dela Peña',
        moduleCount: 12,
        progress: 0.4,
        format: ReviewProgramFormat.lectures,
        modules: [
          'Conceptual Framework',
          'Cash and Cash Equivalents',
          'Receivables',
          'Inventories',
          'Property, Plant and Equipment',
          'Intangible Assets',
          'Investment Property',
          'Financial Assets',
          'Liabilities and Provisions',
          'Leases',
          'Income Taxes',
          "Shareholders' Equity",
        ],
      ),
      ReviewProgram(
        id: 'afar',
        code: 'AFAR',
        title: 'Advanced Accounting',
        reviewer: 'Prof. Villanueva',
        moduleCount: 10,
        progress: 0.15,
        format: ReviewProgramFormat.lectures,
        modules: [
          'Partnership Formation and Operations',
          'Partnership Dissolution and Liquidation',
          'Joint Arrangements',
          'Home Office and Branch',
          'Business Combinations',
          'Consolidated Financial Statements',
          'Foreign Currency Transactions',
          'Construction Contracts',
          'Franchise and Consignment Sales',
          'Government Accounting',
        ],
      ),
      ReviewProgram(
        id: 'tax',
        title: 'Taxation',
        reviewer: 'Prof. Uy',
        moduleCount: 8,
        progress: 0,
        format: ReviewProgramFormat.modules,
        modules: [
          'General Principles of Taxation',
          'Income Tax: Individuals',
          'Income Tax: Corporations',
          'Estate Tax',
          "Donor's Tax",
          'Value-Added Tax',
          'Percentage Tax',
          'Tax Remedies',
        ],
      ),
    ],
    nextMockExam: ReviewMockExam(
      id: 'mock-2',
      title: 'Mock board exam 2',
      startsAt: DateTime(examDay.year, examDay.month, examDay.day, 8),
      venue: 'On-site or in the app',
      itemCount: 100,
      coverage: const {'far': 6, 'afar': 3, 'tax': 2},
    ),
    sessions: const [
      ReviewSession(
        programId: 'far',
        weekday: DateTime.saturday,
        startHour: 13,
        hours: 3,
        place: 'Room 204, Butuan campus',
      ),
      ReviewSession(
        programId: 'afar',
        weekday: DateTime.sunday,
        startHour: 8,
        hours: 3,
        place: 'Room 204, Butuan campus',
      ),
      ReviewSession(
        programId: 'tax',
        weekday: DateTime.wednesday,
        startHour: 19,
        hours: 2,
        place: 'Online, in the app',
      ),
    ],
    mockResults: [
      ReviewMockResult(
        title: 'Mock board exam 1',
        takenOn: today.subtract(const Duration(days: 28)),
        correct: 58,
        itemCount: 100,
      ),
      ReviewMockResult(
        title: 'Diagnostic exam',
        takenOn: today.subtract(const Duration(days: 70)),
        correct: 46,
        itemCount: 100,
      ),
    ],
    news: [
      ReviewNews(
        title: 'Seats for Mock board exam 2',
        body:
            'Bring a valid ID and two pencils. You can also take it in the '
            'app at the same time.',
        postedOn: today.subtract(const Duration(days: 2)),
      ),
      ReviewNews(
        title: 'Taxation modules are up',
        body: "Prof. Uy's modules 1 to 8 are ready to read on your own.",
        postedOn: today.subtract(const Duration(days: 6)),
      ),
      ReviewNews(
        title: 'Holiday schedule',
        body:
            'No on-site classes in the last week of the year. Online '
            'Taxation stays on Wednesday.',
        postedOn: today.subtract(const Duration(days: 11)),
      ),
    ],
  );
}
