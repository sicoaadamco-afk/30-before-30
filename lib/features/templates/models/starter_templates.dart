import '../../goals/models/goal_status.dart';
import 'goal_template.dart';

/// Ready-made formats the user can copy into their own templates.
class StarterTemplate {
  const StarterTemplate({
    required this.name,
    required this.title,
    required this.description,
    required this.iconKey,
    required this.categoryName,
    required this.milestones,
    this.priority = GoalPriority.medium,
  });

  final String name;
  final String title;
  final String description;
  final String iconKey;

  /// Matched by name against the user's categories when copied.
  final String categoryName;
  final List<TemplateMilestone> milestones;
  final GoalPriority priority;
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

final List<StarterTemplate> starterTemplates = [
  StarterTemplate(
    name: 'Read 12 books in a year',
    title: 'Read 12 books in one year',
    description: 'One book a month, at your own pace.',
    iconKey: 'book',
    categoryName: 'Personal Growth',
    milestones: [
      for (var i = 0; i < 12; i++)
        TemplateMilestone(title: '${_months[i]}: finish book ${i + 1}', offsetDays: 30 * (i + 1)),
    ],
  ),
  const StarterTemplate(
    name: 'Run my first 10K',
    title: 'Run a 10K',
    description: 'From the couch to the finish line, gently.',
    iconKey: 'run',
    categoryName: 'Health & Wellness',
    milestones: [
      TemplateMilestone(title: 'Run 2km without stopping', offsetDays: 14),
      TemplateMilestone(title: 'Run 5km', offsetDays: 42),
      TemplateMilestone(title: 'Run 8km', offsetDays: 70),
      TemplateMilestone(title: 'Join a 10K fun run', offsetDays: 90),
    ],
  ),
  const StarterTemplate(
    name: 'Build an emergency fund',
    title: 'Save a 6-month emergency fund',
    description: 'Peace of mind, one transfer at a time.',
    iconKey: 'savings',
    categoryName: 'Financial Goals',
    priority: GoalPriority.high,
    milestones: [
      TemplateMilestone(title: 'Compute monthly expenses', offsetDays: 7),
      TemplateMilestone(title: 'Open a separate savings account', offsetDays: 14),
      TemplateMilestone(title: 'Save 1 month of expenses', offsetDays: 60),
      TemplateMilestone(title: 'Save 3 months of expenses', offsetDays: 180),
      TemplateMilestone(title: 'Save 6 months of expenses', offsetDays: 365),
    ],
  ),
  const StarterTemplate(
    name: 'Plan a solo trip',
    title: 'Travel solo somewhere new',
    description: 'A trip just for me.',
    iconKey: 'flight',
    categoryName: 'Travel & Adventure',
    milestones: [
      TemplateMilestone(title: 'Choose a destination', offsetDays: 7),
      TemplateMilestone(title: 'Set a budget and start saving', offsetDays: 14),
      TemplateMilestone(title: 'Book flights and stay', offsetDays: 45),
      TemplateMilestone(title: 'Go!', offsetDays: 90),
    ],
  ),
  const StarterTemplate(
    name: 'Learn a new language',
    title: 'Hold a simple conversation in a new language',
    description: 'Konnichiwa, annyeong, hola.',
    iconKey: 'language',
    categoryName: 'Career & Learning',
    milestones: [
      TemplateMilestone(title: 'Learn greetings and numbers', offsetDays: 14),
      TemplateMilestone(title: 'Finish a beginner course', offsetDays: 90),
      TemplateMilestone(title: 'Have a 5-minute conversation', offsetDays: 180),
    ],
  ),
];
