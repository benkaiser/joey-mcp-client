import 'dart:async';
import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/conversation_provider.dart';
import '../models/conversation.dart';
import '../services/default_model_service.dart';
import '../services/database_service.dart';
import '../services/background_chat_manager.dart';
import '../widgets/mcp_server_selection_dialog.dart';
import '../widgets/premium_upsell.dart';
import '../utils/date_formatter.dart';
import 'chat_screen.dart';
import 'model_picker_screen.dart';
import 'settings_screen.dart';

class ConversationListScreen extends StatefulWidget {
  const ConversationListScreen({super.key});

  @override
  State<ConversationListScreen> createState() => _ConversationListScreenState();
}

class _ConversationListScreenState extends State<ConversationListScreen> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _pageFocusNode = FocusNode();
  List<Conversation>? _searchResults;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    BackgroundChatManager.instance.addListener(_onBackgroundChatChanged);
  }

  void _onBackgroundChatChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    BackgroundChatManager.instance.removeListener(_onBackgroundChatChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _pageFocusNode.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _startSearch() {
    setState(() {
      _isSearching = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();
    });
  }

  void _stopSearch() {
    _searchDebounce?.cancel();
    setState(() {
      _isSearching = false;
      _searchController.clear();
      _searchResults = null;
    });
    _pageFocusNode.requestFocus();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = null;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      final provider = context.read<ConversationProvider>();
      final results = await provider.searchConversations(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
            _startSearch,
        const SingleActivator(LogicalKeyboardKey.escape): _stopSearch,
      },
      child: Focus(
        focusNode: _pageFocusNode,
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: _isSearching
                ? TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: const InputDecoration(
                      hintText: 'Search conversations...',
                      border: InputBorder.none,
                    ),
                    onChanged: _onSearchChanged,
                  )
                : const Text('Joey MCP Client'),
            actions: [
              if (_isSearching)
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Close search',
                  onPressed: _stopSearch,
                )
              else ...[
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Search conversations',
                  onPressed: _startSearch,
                ),
                IconButton(
                  icon: const Icon(Icons.settings),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SettingsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
          body: Consumer<ConversationProvider>(
            builder: (context, provider, child) {
              final conversations = _searchResults ?? provider.conversations;

              if (provider.conversations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No conversations yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start a new chat to get started',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (_isSearching &&
                  _searchResults != null &&
                  conversations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 64,
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No results found',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Try a different search term',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                itemCount: conversations.length,
                itemBuilder: (context, index) {
                  final conversation = conversations[index];
                  return Dismissible(
                    key: Key(conversation.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    onDismissed: (direction) {
                      provider.deleteConversation(conversation.id);
                    },
                    child: _ConversationListItem(
                      conversation: conversation,
                      searchQuery: _isSearching
                          ? _searchController.text.trim()
                          : null,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ChatScreen(conversation: conversation),
                          ),
                        );
                      },
                      onLongPress: () async {
                        final result = await showModalActionSheet<String>(
                          context: context,
                          actions: [
                            const SheetAction(
                              key: 'delete',
                              label: 'Delete',
                              isDestructiveAction: true,
                            ),
                          ],
                        );
                        if (result == 'delete') {
                          provider.deleteConversation(conversation.id);
                        }
                      },
                    ),
                  );
                },
              );
            },
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () async {
              // Free tier: only one conversation is kept; confirm before it is
              // discarded (or offer upgrade).
              if (!await PremiumUpsell.gateNewConversation(context)) return;
              if (!context.mounted) return;
              // Check for default model
              final defaultModel = await DefaultModelService.getDefaultModel();

              String? selectedModel;

              if (defaultModel != null) {
                // Default model exists — show combined dialog with model override option
                if (!context.mounted) return;

                final result = await showDialog<dynamic>(
                  context: context,
                  builder: (context) =>
                      McpServerSelectionDialog(selectedModel: defaultModel),
                );

                // User cancelled
                if (result == null || !context.mounted) return;

                List<String> selectedServerIds;
                List<String> selectedLocalToolIds;
                if (result is McpServerSelectionResult) {
                  selectedModel = result.model ?? defaultModel;
                  selectedServerIds = result.serverIds;
                  selectedLocalToolIds = result.localToolIds;
                } else {
                  return;
                }

                final provider = context.read<ConversationProvider>();
                final conversation = await provider.createConversation(
                  model: selectedModel,
                );

                if (selectedServerIds.isNotEmpty) {
                  await DatabaseService.instance.setConversationMcpServers(
                    conversation.id,
                    selectedServerIds,
                  );
                }
                await DatabaseService.instance.setConversationLocalTools(
                  conversation.id,
                  selectedLocalToolIds,
                );

                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ChatScreen(conversation: conversation),
                    ),
                  );
                }
              } else {
                // No default model — show model picker first
                if (!context.mounted) return;
                selectedModel = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ModelPickerScreen(),
                  ),
                );

                if (selectedModel == null || !context.mounted) return;

                // Show MCP server selection dialog (without model section)
                final result = await showDialog<McpServerSelectionResult>(
                  context: context,
                  builder: (context) => const McpServerSelectionDialog(),
                );

                // User cancelled
                if (result == null || !context.mounted) return;

                final provider = context.read<ConversationProvider>();
                final conversation = await provider.createConversation(
                  model: selectedModel,
                );

                if (result.serverIds.isNotEmpty) {
                  await DatabaseService.instance.setConversationMcpServers(
                    conversation.id,
                    result.serverIds,
                  );
                }
                await DatabaseService.instance.setConversationLocalTools(
                  conversation.id,
                  result.localToolIds,
                );

                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ChatScreen(conversation: conversation),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('New chat'),
          ),
        ),
      ),
    );
  }
}

class _ConversationListItem extends StatelessWidget {
  final Conversation conversation;
  final String? searchQuery;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ConversationListItem({
    required this.conversation,
    this.searchQuery,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: BackgroundChatManager.instance.isActive(conversation.id)
            ? const CircleAvatar(
                radius: 22,
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : CircleAvatar(
                radius: 22,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                child: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
              ),
        title: searchQuery != null && searchQuery!.isNotEmpty
            ? _HighlightedText(
                text: conversation.title,
                query: searchQuery!,
                style: Theme.of(context).textTheme.bodyLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : Text(
                conversation.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              conversation.model,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              DateFormatter.formatConversationDate(conversation.updatedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }
}

/// Widget that highlights occurrences of [query] within [text].
class _HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const _HighlightedText({
    required this.text,
    required this.query,
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final spans = <TextSpan>[];
    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    int start = 0;

    while (true) {
      final idx = lowerText.indexOf(lowerQuery, start);
      if (idx == -1) {
        spans.add(TextSpan(text: text.substring(start)));
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + query.length),
          style: TextStyle(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      start = idx + query.length;
    }

    return RichText(
      text: TextSpan(
        style: style ?? DefaultTextStyle.of(context).style,
        children: spans,
      ),
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }
}
