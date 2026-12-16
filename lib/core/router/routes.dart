/// Centralised route paths.
class Routes {
  Routes._();

  // Bottom navigation tabs
  static const home = '/home';
  static const goals = '/goals';
  static const journal = '/journal';
  static const calendar = '/calendar';
  static const more = '/more';

  // Goals
  static const goalNew = '/goal/new';
  static String goal(String id) => '/goal/$id';
  static String goalEdit(String id) => '/goal/$id/edit';
  static String goalFromTemplate(String templateId) => '$goalNew?template=$templateId';

  // Journal
  static const entryNew = '/entry/new';
  static String entry(String id) => '/entry/$id';
  static String entryEdit(String id) => '/entry/$id/edit';
  static String entryForGoal(String goalId, {String? prompt}) =>
      Uri(path: entryNew, queryParameters: {'goal': goalId, 'prompt': ?prompt}).toString();

  // Habits
  static const habits = '/habits';
  static const habitNew = '/habits/new';
  static String habit(String id) => '/habits/$id';
  static String habitEdit(String id) => '/habits/$id/edit';

  // Books
  static const books = '/books';
  static const bookNew = '/books/new';
  static String book(String id) => '/books/$id';
  static String bookEdit(String id) => '/books/$id/edit';

  // Extras
  static const statistics = '/statistics';
  static const memoryLane = '/memory-lane';
  static const moments = '/moments';
  static const momentNew = '/moments/new';
  static String momentEdit(String id) => '/moments/$id/edit';
  static const templates = '/templates';
  static String templateEdit(String id) => '/templates/$id/edit';
  static const wrapped = '/wrapped';
  static const export = '/export';

  // Settings
  static const settings = '/settings';
  static const categories = '/settings/categories';
  static const backup = '/settings/backup';
  static const dashboardLayout = '/settings/dashboard';
}
