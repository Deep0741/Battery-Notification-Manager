import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/log_provider.dart';
import '../core/theme.dart';

class LogsCard extends StatefulWidget {
  const LogsCard({super.key});

  @override
  State<LogsCard> createState() => _LogsCardState();
}

class _LogsCardState extends State<LogsCard> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmClearLogs(BuildContext context, LogProvider logProvider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Event Logs?'),
        content: const Text(
          'This will permanently remove all recorded battery and alert logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      logProvider.clearLogs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final logProvider = context.watch<LogProvider>();
    final logs = logProvider.logs;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = FluentTheme.secondaryTextColor(context);
    final accentColor = FluentTheme.accentColorFor(context);
    final successColor = FluentTheme.successColorFor(context);
    final warningColor = FluentTheme.warningColorFor(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 280, maxHeight: 420),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: FluentTheme.cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Recent Event Logs (${logs.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (logs.isNotEmpty)
                  Tooltip(
                    message: 'Clear all event logs',
                    child: TextButton.icon(
                      onPressed: () => _confirmClearLogs(context, logProvider),
                      icon: const Icon(Icons.delete_sweep_rounded, size: 16),
                      label: const Text('Clear', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        minimumSize: const Size(44, 44),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: logs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 32,
                              color: secondaryTextColor,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No logs recorded yet.',
                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Battery events and alert activity will appear here.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: secondaryTextColor,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? FluentTheme.darkBackground
                            : FluentTheme.lightBackground,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isDark ? FluentTheme.darkBorder : FluentTheme.lightBorder,
                          width: 1.0,
                        ),
                      ),
                      child: Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount: logs.length,
                          itemBuilder: (context, index) {
                            final entry = logs[index];

                            // Select indicator icon based on type
                            final IconData icon;
                            final Color color;
                            final String severityLabel;
                            switch (entry.type) {
                              case 'success':
                                icon = Icons.check_circle_rounded;
                                color = successColor;
                                severityLabel = 'Success';
                                break;
                              case 'warning':
                                icon = Icons.warning_rounded;
                                color = warningColor;
                                severityLabel = 'Warning';
                                break;
                              case 'info':
                                icon = Icons.info_outline;
                                color = accentColor;
                                severityLabel = 'Info';
                                break;
                              case 'system':
                              default:
                                icon = Icons.settings_outlined;
                                color = secondaryTextColor;
                                severityLabel = 'System';
                                break;
                            }

                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10.0,
                                vertical: 6.0,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: (isDark
                                            ? FluentTheme.darkBorder
                                            : FluentTheme.lightBorder)
                                        .withValues(alpha: 0.5),
                                    width: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Time
                                  Text(
                                    _formatTime(entry.timestamp),
                                    style: TextStyle(
                                      fontFamily: 'Consolas',
                                      fontSize: 11,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Icon
                                  Semantics(
                                    label: '$severityLabel event',
                                    child: Icon(icon, size: 14, color: color),
                                  ),
                                  const SizedBox(width: 8),
                                  // Message
                                  Expanded(
                                    child: Text(
                                      entry.message,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontSize: 12,
                                        fontFamily: 'Consolas',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    return '[$hour:$minute:$second]';
  }
}
