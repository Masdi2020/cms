import '../theme/app_spacing.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../../utils/formatters.dart';

class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.admin,
    required this.currentUserId,
    required this.onTap,
  });
  final DbRow event;
  final bool admin;
  final String currentUserId;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.of(context).card),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                Icons.event_outlined,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            SizedBox(width: AppSpacing.of(context).lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['title'],
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: AppSpacing.of(context).xs),
                  Text(
                    '${event['location'] ?? 'Lokasi belum ditentukan'} • ${dateLabel(event['start_date'])} – ${dateLabel(event['end_date'])}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: AppSpacing.of(context).md),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.of(context).md,
                      vertical: AppSpacing.of(context).xs,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      admin
                          ? 'Administrator'
                          : event['ketua_panitia_id'] == currentUserId
                          ? 'Ketua panitia'
                          : 'Anggota',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: AppSpacing.of(context).sm),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    ),
  );
}
