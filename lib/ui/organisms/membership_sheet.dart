import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../../models/event_member.dart';
import '../theme/app_spacing.dart';

typedef MembershipAction = ({bool remove, DbRow member});

Future<MembershipAction?> showMembershipSheet(
  BuildContext context, {
  required String name,
  required EventMember person,
  required List<DbRow> divisions,
}) => showModalBottomSheet<MembershipAction>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 560),
  builder: (context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.75,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.of(context).page,
          0,
          AppSpacing.of(context).page,
          AppSpacing.of(context).lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.of(context).sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Divisi $name',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Text(
              'Edit penempatan atau keluarkan anggota dari divisi tertentu.',
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: person.memberships.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final member = person.memberships[index];
                  final division =
                      divisions
                          .where((d) => d['id'] == member['division_id'])
                          .map((d) => d['name'] as String)
                          .firstOrNull ??
                      '-';
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          division,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit divisi $division',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => Navigator.pop(context, (
                          remove: false,
                          member: member,
                        )),
                      ),
                      IconButton(
                        tooltip: 'Keluarkan dari $division',
                        color: Theme.of(context).colorScheme.error,
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: () => Navigator.pop(context, (
                          remove: true,
                          member: member,
                        )),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
