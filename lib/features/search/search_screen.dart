import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/utils/whatsapp_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/data_refresh_bus.dart';
import '../../core/utils/subscription_calculator.dart';
import '../../core/widgets/app_search_field.dart';
import '../../core/widgets/directory_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/member_tile.dart';
import '../../l10n/app_strings.dart';
import '../../models/authorization.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../services/whatsapp_service.dart';
import '../members/member_details_screen.dart';

/// Instant search (§17-19), but querying the server on every keystroke
/// (debounced) rather than fetching the whole member list into memory —
/// see AUDIT.md §26: this scales to thousands of members and, more
/// importantly, [MemberService.searchMembers] is scoped by the same RLS
/// policy as everything else, so a junior's search can never surface a
/// male member (§8) no matter what string they type.
class SearchScreen extends StatefulWidget {
  final MemberService memberService;
  final WhatsAppService whatsAppService;
  final SubscriptionCalculator calculator;
  final Authorization authorization;
  final DataRefreshBus dataBus;

  const SearchScreen({
    super.key,
    required this.memberService,
    required this.whatsAppService,
    required this.calculator,
    required this.authorization,
    required this.dataBus,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Member>? _results; // null = not searched yet, [] = searched, no matches
  bool _loading = false;
  bool _failed = false; // last search request failed (offline, server error)

  @override
  void initState() {
    super.initState();
    // A member added/renewed/edited from another screen shouldn't leave a
    // stale result sitting in an already-open search (audit's explicit
    // "search shows stale data" example) — re-run whatever query is
    // currently active whenever the shared data bus fires.
    widget.dataBus.addListener(_onDataChanged);
  }

  void _onDataChanged() {
    if (_query.trim().isNotEmpty) _runSearch(_query);
  }

  @override
  void dispose() {
    widget.dataBus.removeListener(_onDataChanged);
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final empty = value.trim().isEmpty;
    // One setState (the old code called it twice per keystroke).
    setState(() {
      _query = value;
      if (empty) {
        _results = null;
        _loading = false;
        _failed = false;
      }
    });
    if (empty) return;
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(value));
  }

  Future<void> _runSearch(String value) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      // No explicit gender filter passed - RLS already scopes a junior's
      // results to female members server-side; this call is identical for
      // both roles, which is exactly the point (no client-side branching
      // deciding what's "allowed" to come back).
      final results = await widget.memberService.searchMembers(value);
      if (!mounted || value != _controller.text) return; // stale response guard
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (error, stack) {
      // Previously an exception here left the spinner on screen forever.
      debugPrint('Search failed: $error\n$stack');
      if (!mounted || value != _controller.text) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.searchTitle)),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              AppSearchField(
                controller: _controller,
                onChanged: _onChanged,
                hintText: strings.searchHint,
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: _query.trim().isEmpty
                    ? EmptyState(
                        icon: Icons.search_rounded,
                        title: strings.findMemberTitle,
                        message: strings.findMemberMessage,
                      )
                    : _loading
                        ? const Center(
                            child: CircularProgressIndicator(color: AppColors.brandRed))
                        : _failed
                            ? LoadErrorState(onRetry: () => _runSearch(_controller.text))
                            : (_results == null || _results!.isEmpty)
                            ? EmptyState(
                                icon: Icons.person_off_rounded,
                                title: strings.noResultsTitle,
                                message: strings.noResultsMessage,
                              )
                            : ListView.separated(
                                // Dismiss the keyboard when the list is dragged,
                                // so results aren't hidden behind it.
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                itemCount: _results!.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder: (context, i) {
                                  final m = _results![i];
                                  return MemberTile(
                                    member: m,
                                    calculator: widget.calculator,
                                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => MemberDetailsScreen(
                                        member: m,
                                        memberService: widget.memberService,
                                        whatsAppService: widget.whatsAppService,
                                        calculator: widget.calculator,
                                        authorization: widget.authorization,
                                        dataBus: widget.dataBus,
                                      ),
                                    )),
                                    onWhatsApp: () =>
                                        launchWhatsAppChat(context, widget.whatsAppService, m.whatsAppNumber),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


