import 'package:flutter/material.dart';

import '../core/design/pipe_buyer_deal_room_components.dart';
import 'marketplace_reporting.dart';

Future<void> showMarketplaceDemoConversation(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const _DemoConversation()),
  );
}

enum _DemoAction { report, toggleBlock }

class _DemoConversation extends StatefulWidget {
  const _DemoConversation();

  @override
  State<_DemoConversation> createState() => _DemoConversationState();
}

class _DemoConversationState extends State<_DemoConversation> {
  final _draft = TextEditingController();
  final _replies = <String>[];
  bool _blocked = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send() {
    final text = _draft.text.trim();
    if (_blocked || text.isEmpty) return;
    setState(() => _replies.add(text));
    _draft.clear();
  }

  Future<void> _onAction(_DemoAction action) async {
    if (action == _DemoAction.report) {
      final reported = await showMarketplaceReportDialog(
        context,
        reportedUid: '',
        targetType: 'message',
        practice: true,
      );
      if (mounted && reported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Practice report complete.')),
        );
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_blocked ? 'Unblock this member?' : 'Block this member?'),
        content: Text(
          _blocked
              ? 'Allow replies again in this practice conversation.'
              : 'Turn off replies in this practice conversation.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_blocked ? 'Unblock member' : 'Block member'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) setState(() => _blocked = !_blocked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice messages'),
        actions: [
          PopupMenuButton<_DemoAction>(
            tooltip: 'Conversation options',
            onSelected: _onAction,
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _DemoAction.report,
                child: Text('Report conversation'),
              ),
              PopupMenuItem(
                value: _DemoAction.toggleBlock,
                child: Text(_blocked ? 'Unblock member' : 'Block member'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                const PipeBuyerConversationHeader(
                  title: 'Demo seller',
                  subtitle: 'Sample pipe listing',
                ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Messages, reports, and blocks stay in this practice session.',
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _bubble(
                        'The pipe is available. I can share the inspection tally.',
                        colors.surfaceContainerHighest,
                        Alignment.centerLeft,
                      ),
                      for (final reply in _replies)
                        _bubble(
                          reply,
                          colors.primaryContainer,
                          Alignment.centerRight,
                        ),
                    ],
                  ),
                ),
                if (_blocked)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Member blocked. Replies are off.'),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller: _draft,
                      maxLength: 300,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        labelText: 'Practice reply',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: 'Send practice reply',
                          onPressed: _send,
                          icon: const Icon(Icons.send_outlined),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bubble(String message, Color color, Alignment alignment) {
    return Align(
      alignment: alignment,
      child: Card(
        color: color,
        child: Padding(padding: const EdgeInsets.all(14), child: Text(message)),
      ),
    );
  }
}
