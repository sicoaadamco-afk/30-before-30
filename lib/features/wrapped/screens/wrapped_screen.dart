import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../cubit/wrapped_cubit.dart';
import '../models/wrapped_report.dart';

/// Year-End Wrapped: a swipeable annual report.
class WrappedScreen extends StatefulWidget {
  const WrappedScreen({super.key});

  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WrappedCubit, WrappedState>(
      builder: (context, state) {
        final report = state.report;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Wrapped'),
            actions: [
              if (state.years.length > 1)
                DropdownButton<int>(
                  value: state.year,
                  underline: const SizedBox.shrink(),
                  items: [for (final y in state.years) DropdownMenuItem(value: y, child: Text('$y'))],
                  onChanged: (y) {
                    if (y == null) return;
                    context.read<WrappedCubit>().selectYear(y);
                    if (_controller.hasClients) _controller.jumpToPage(0);
                    setState(() => _page = 0);
                  },
                ),
              const SizedBox(width: 12),
            ],
          ),
          body: report == null
              ? (state.error != null ? ErrorView(message: state.error!) : const LoadingView())
              : report.isEmpty
              ? EmptyState(
                  icon: Icons.card_giftcard_outlined,
                  title: 'Your ${state.year} story is still being written',
                  message: 'As you complete goals, journal and log moments, your Wrapped fills itself in.',
                )
              : _pages(context, report),
        );
      },
    );
  }

  Widget _pages(BuildContext context, WrappedReport r) {
    final name = context.select<SettingsCubit, String>((c) => c.state.displayName);
    final pages = <Widget>[
      _Slide(
        color: AppColors.completed,
        children: [
          _Big('${r.year}'),
          const _Mid('wrapped'),
          const SizedBox(height: 24),
          _Small(
            name.isEmpty
                ? 'A look at how you lived, learned and grew this year.'
                : '$name, here is how you lived, learned and grew this year.',
          ),
        ],
      ),
      _Slide(
        color: const Color(0xFFB08968),
        children: [
          const _Mid('This year you…'),
          const SizedBox(height: 20),
          _Row('${r.goalsCompleted.length}', 'of your 30 things, lived'),
          _Row('${r.milestonesCompleted}', 'milestones reached'),
          _Row('${r.achievements.length}', 'unplanned moments'),
          _Row('${r.journalEntries}', 'journal pages written'),
          _Row('${r.booksFinished.length}', 'books finished'),
          _Row('${r.habitCheckIns}', 'habit check-ins'),
        ],
      ),
      if (r.favorites.isNotEmpty)
        _Slide(
          color: const Color(0xFF6F7F8C),
          children: [
            const _Mid('Favorite moments'),
            const SizedBox(height: 16),
            for (final m in r.favorites.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    if (m.photos.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: AppImage(m.photos.first, width: 56, height: 56),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.title,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'Lora'),
                          ),
                          Text(DateFormat('MMMM d').format(m.date), style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      _Slide(
        color: const Color(0xFF9C8AA5),
        children: [
          if (r.busiestMonth != null) ...[
            const _Small('Your fullest month'),
            _Big(DateFormat('MMMM').format(DateTime(r.year, r.busiestMonth!))),
            _Small('${r.busiestMonthCount} things worth remembering'),
            const SizedBox(height: 28),
          ],
          if (r.topCategory != null) ...[
            const _Small('You grew most in'),
            _Mid(r.topCategory!),
            const SizedBox(height: 28),
          ],
          if (r.topMood != null) ...[
            const _Small('Most often, you felt'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(r.topMood!.icon, color: Colors.white, size: 36),
                const SizedBox(width: 8),
                _Mid(r.topMood!.label.toLowerCase()),
              ],
            ),
          ],
        ],
      ),
      if (r.booksFinished.isNotEmpty || r.longestStreak > 0)
        _Slide(
          color: const Color(0xFF5F6F52),
          children: [
            if (r.booksFinished.isNotEmpty) ...[
              _Big('${r.booksFinished.length}'),
              _Small(r.booksFinished.length == 1 ? 'book read' : 'books read'),
              if (r.topBook != null) _Small('Favorite: ${r.topBook!.title} (${r.topBook!.rating}/5)'),
              const SizedBox(height: 28),
            ],
            if (r.longestStreak > 0) ...[
              _Big('${r.longestStreak}'),
              _Small('longest streak · ${r.longestStreakHabit}'),
            ],
          ],
        ),
      if (r.lessons.isNotEmpty)
        _Slide(
          color: const Color(0xFFC08C84),
          children: [
            const _Mid('Lessons you wrote down'),
            const SizedBox(height: 16),
            for (final l in r.lessons.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '"${l.text}"',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontStyle: FontStyle.italic,
                        fontFamily: 'Lora',
                      ),
                    ),
                    Text(l.source, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
          ],
        ),
      _Slide(
        color: AppColors.completed,
        children: [
          _Mid('Thank you, ${r.year}.'),
          const SizedBox(height: 12),
          const _Small('Every step counted, including the quiet ones.'),
          const SizedBox(height: 28),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () => context.push(Routes.memoryLane),
                child: const Text('Open Memory Lane'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                ),
                onPressed: () => context.push(Routes.export),
                child: const Text('Save as PDF'),
              ),
            ],
          ),
        ],
      ),
    ];
    return Column(
      children: [
        Expanded(
          child: PageView(controller: _controller, onPageChanged: (p) => setState(() => _page = p), children: pages),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pages.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == _page
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.color, required this.children});
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), color: color),
      padding: const EdgeInsets.all(28),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      ),
    ),
  );
}

class _Big extends StatelessWidget {
  const _Big(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 64,
      fontFamily: 'Lora',
      fontWeight: FontWeight.w600,
      height: 1.1,
    ),
  );
}

class _Mid extends StatelessWidget {
  const _Mid(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: Colors.white, fontSize: 28, fontFamily: 'Lora', fontWeight: FontWeight.w600),
  );
}

class _Small extends StatelessWidget {
  const _Small(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4));
}

class _Row extends StatelessWidget {
  const _Row(this.value, this.label);
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 34, fontFamily: 'Lora', fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16)),
        ),
      ],
    ),
  );
}
