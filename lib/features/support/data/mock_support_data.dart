import '../domain/models/support_category.dart';
import '../domain/models/support_ticket.dart';
import '../domain/models/quick_help.dart';
import '../domain/models/faq.dart';

class MockSupportData {
  // Support Categories
  static const List<SupportCategory> supportCategories = [
    SupportCategory(
      id: '1',
      title: 'Booking\nProblems',
      iconPath: 'assets/images/support_icons/booking.png',
    ),
    SupportCategory(
      id: '2',
      title: 'Artisan\nIssues',
      iconPath: 'assets/images/support_icons/artisan.png',
    ),
    SupportCategory(
      id: '3',
      title: 'Payment\nProblems',
      iconPath: 'assets/images/support_icons/payment_problems.png',
    ),
    SupportCategory(
      id: '4',
      title: 'Safety\nConcerns',
      iconPath: 'assets/images/support_icons/safety.png',
    ),
    SupportCategory(
      id: '5',
      title: 'Account\nHelp',
      iconPath: 'assets/images/support_icons/account_help.png',
    ),
    SupportCategory(
      id: '6',
      title: 'Notification\nHelp',
      iconPath: 'assets/images/support_icons/notification_help.png',
    ),
  ];

  // Quick Help Cards
  static const List<QuickHelp> quickHelpCards = [
    QuickHelp(
      id: '1',
      title: 'How payments work on Workchop',
      ctaText: 'Find out',
      backgroundColor: '#E8E8E8',
    ),
    QuickHelp(
      id: '2',
      title: 'When can I chat with an artisan?',
      ctaText: 'Find out',
      backgroundColor: '#FFF9E6',
    ),
    QuickHelp(
      id: '3',
      title: 'How to cancel a booking',
      ctaText: 'Find out',
      backgroundColor: '#E8F5E9',
    ),
  ];

  // Support Tickets
  static final List<SupportTicket> supportTickets = [
    SupportTicket(
      id: '1',
      title: 'Artisan accepted but is not responding',
      submittedAt: DateTime.now().subtract(const Duration(minutes: 2)),
      status: TicketStatus.open,
    ),
    SupportTicket(
      id: '2',
      title: 'Artisan accepted but is not responding',
      submittedAt: DateTime.now().subtract(const Duration(minutes: 2)),
      status: TicketStatus.open,
    ),
    SupportTicket(
      id: '3',
      title: 'Payment not processed correctly',
      submittedAt: DateTime.now().subtract(const Duration(hours: 5)),
      status: TicketStatus.inReview,
    ),
    SupportTicket(
      id: '4',
      title: 'Wrong service category displayed',
      submittedAt: DateTime.now().subtract(const Duration(days: 2)),
      status: TicketStatus.resolved,
    ),
  ];

  // FAQs
  static const List<FAQ> faqs = [
    FAQ(
      id: '1',
      question: 'Why is my booking still pending?',
      answer:
          'Pending means the artisan has not accepted or rejected it yet. They '
          'may also send you a price offer to respond to. Once they accept, '
          'the next step is payment.',
      category: FAQCategory.bookings,
    ),
    FAQ(
      id: '2',
      question: 'Can I cancel a booking?',
      answer:
          'Yes, while it is pending or accepted and you have not paid. Tap '
          'Cancel on the booking and give a reason. After you pay, you cannot '
          'cancel in the app, so contact support.',
      category: FAQCategory.bookings,
    ),
    FAQ(
      id: '3',
      question: 'Can I update a booking request?',
      answer:
          'Only while it is pending with no price offer waiting. Tap Update '
          'Request: the app sends a new request and cancels the old one. Once '
          'accepted, cancel it and book again.',
      category: FAQCategory.bookings,
    ),
    FAQ(
      id: '4',
      question: 'When does the client pay?',
      answer:
          'After the artisan accepts the booking, the client taps Pay now. The '
          'booking then moves to Paid and the artisan can start work.',
      category: FAQCategory.payments,
    ),
    FAQ(
      id: '5',
      question: 'When can an artisan request payout?',
      answer:
          'Once a job is completed and either the client has confirmed it or 24 '
          'hours have passed without a dispute. The minimum payout is ₦5,000.',
      category: FAQCategory.payments,
    ),
    FAQ(
      id: '10',
      question: 'Why is Available for Payout lower than total earnings?',
      answer:
          'Total Earnings (All) adds what you have already withdrawn to what '
          'you can withdraw now. Available for Payout is only what you can '
          'withdraw now.',
      category: FAQCategory.payments,
    ),
    FAQ(
      id: '6',
      question: 'How do I complete a booking flow correctly?',
      answer:
          'The client books, the artisan accepts, the client pays, the artisan '
          'starts the job, logs at least one progress update and marks it '
          'complete, then the client confirms.',
      category: FAQCategory.appGuide,
    ),
    FAQ(
      id: '7',
      question: 'Why am I not getting notifications?',
      answer:
          'Turn on notifications for Workchop in your phone settings. You can '
          'also see your updates in the notifications screen, opened from the '
          'home screen.',
      category: FAQCategory.appGuide,
    ),
    FAQ(
      id: '8',
      question: 'What if a job is completed but disputed?',
      answer:
          'A client can dispute within 24 hours of the job being marked '
          'complete, if they have not confirmed it. The payment cannot be paid '
          'out while support reviews it. Support then releases it to the '
          'artisan or refunds the client.',
      category: FAQCategory.safety,
    ),
    FAQ(
      id: '9',
      question: 'How does artisan verification work?',
      answer:
          'Artisans can verify their identity with their NIN and a live selfie, '
          'right after sign-up or later from their profile, to get a verified '
          'badge. It is optional. The NIN and selfie go to our verification '
          'partner, Dojah, and Workchop keeps at most the last 4 digits of the '
          'NIN.',
      category: FAQCategory.safety,
    ),
  ];

  // Helper methods to filter data
  static List<SupportTicket> getTicketsByStatus(TicketStatus status) {
    return supportTickets.where((ticket) => ticket.status == status).toList();
  }

  static List<FAQ> getFAQsByCategory(FAQCategory category) {
    return faqs.where((faq) => faq.category == category).toList();
  }
}
