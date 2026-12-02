import '../templates/realtime_reload.dart';
import '../templates/measured_action.dart';
import '../theme/app_spacing.dart';
import '../../controllers/home_controller.dart';
import '../organisms/user_card.dart';
import '../organisms/profile_card.dart';
import '../organisms/event_card.dart';

import 'package:flutter/material.dart';

import '../../models/db_row.dart';
import '../../models/page_data.dart';
import '../../models/form_field.dart';
import '../../services/cms_service.dart';
import '../templates/responsive_content.dart';
import '../organisms/record_editor.dart';
import '../organisms/confirm_delete.dart';
import '../molecules/error_notice.dart';
import '../molecules/empty_state.dart';
import '../molecules/loading_state.dart';
import '../molecules/load_error.dart';

import 'event_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.service});
  final CmsService service;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with WidgetsBindingObserver, RealtimeReload {
  double actionHeight = 0;
  late Future<HomeData> future;
  late final void Function() stopWatching;
  int tab = 0;
  CmsService get service => widget.service;
  late final controller = HomeController(service);
  @override
  void initState() {
    super.initState();
    future = _load()..ignore();
    stopWatching = controller.watchData(() {
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    stopWatching();
    super.dispose();
  }

  Future<HomeData> _load() => controller.load();

  @override
  void reload() => setState(() {
    future = _load()..ignore();
  });

  Future<void> eventEditor(
    DbRow profile,
    List<DbRow> users, [
    DbRow? event,
  ]) async {
    final result = await editRecord(
      context,
      title: event == null ? 'Buat event' : 'Edit event',
      initial: event,
      fields: [
        const Field('title', 'Nama event'),
        const Field('description', 'Deskripsi', required: false, lines: 3),
        const Field('location', 'Lokasi'),
        const Field('start_date', 'Tanggal mulai', kind: 'date'),
        const Field('end_date', 'Tanggal selesai', kind: 'date'),
        Field(
          'ketua_panitia_id',
          'Ketua panitia',
          options: {
            for (final u in users) u['id']: '${u['name']} • ${u['email']}',
          },
        ),
      ],
      save: (v) => controller.saveEvent(v, event?['id']),
    );
    if (result == true) reload();
  }

  Future<void> userEditor([DbRow? user]) async {
    final result = await editRecord(
      context,
      title: user == null ? 'Tambah pengguna' : 'Edit pengguna',
      initial: user,
      fields: [
        const Field('name', 'Nama'),
        const Field('username', 'Username'),
        const Field('email', 'Email', kind: 'email'),
        const Field('phone', 'Nomor HP', required: false),
        Field(
          'password',
          user == null ? 'Kata sandi awal' : 'Kata sandi baru (opsional)',
          kind: 'password',
          required: user == null,
        ),
        const Field(
          'role',
          'Peran global',
          options: {'user': 'Pengguna', 'admin': 'Administrator'},
        ),
      ],
      save: (v) => controller.saveUser(v, user?['id']),
    );
    if (result == true) reload();
  }

  Future<void> deleteUser(DbRow user) async {
    if (!await confirmDelete(context, user['name'])) return;
    try {
      await controller.deleteUser(user['id']);
      if (mounted) reload();
    } catch (e) {
      if (mounted) notifyError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<HomeData>(
    future: future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Rukun'),
            actions: [
              IconButton(
                tooltip: 'Keluar',
                onPressed: () async {
                  try {
                    await controller.logout();
                  } catch (e) {
                    if (context.mounted) notifyError(context, e);
                  }
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: snapshot.hasError
              ? LoadError(snapshot.error!, reload)
              : const LoadingState(),
        );
      }
      final profile = snapshot.data!.profile;
      final events = snapshot.data!.events;
      final users = snapshot.data!.users;
      final admin = profile['role'] == 'admin';
      if (!admin && tab == 2) tab = 0;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Rukun'),
          actions: [
            IconButton(
              tooltip: 'Keluar',
              onPressed: () async {
                try {
                  await controller.logout();
                } catch (e) {
                  if (context.mounted) notifyError(context, e);
                }
              },
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.event_outlined),
              label: 'Event Saya',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Profil',
            ),
            if (admin)
              const NavigationDestination(
                icon: Icon(Icons.people_outline),
                label: 'Pengguna',
              ),
          ],
        ),
        floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
        floatingActionButton: SizedBox(
          child: admin && tab != 1
              ? PopInAction(
                  onHeightChanged: (height) =>
                      setState(() => actionHeight = height),
                  child: FloatingActionButton.extended(
                    heroTag: null,
                    onPressed: () =>
                        tab == 0 ? eventEditor(profile, users) : userEditor(),
                    icon: const Icon(Icons.add),
                    label: Text(tab == 0 ? 'Buat event' : 'Pengguna'),
                  ),
                )
              : null,
        ),
        body: ResponsiveContent(
          child: RefreshIndicator(
            onRefresh: () async {
              reload();
              await future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.of(context)
                  .pageWithAction(admin && tab != 1 ? actionHeight : 0),
              children: [
                if (tab == 0) ...[
                  Card(
                    margin: EdgeInsets.only(
                      bottom: AppSpacing.of(context).section,
                    ),
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.of(context).xl),
                      child: Row(
                        spacing: AppSpacing.of(context).md,
                        children: [
                          Expanded(
                            child: Column(
                              spacing: AppSpacing.of(context).sm,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Halo, ${profile['name']}',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
                                      ),
                                ),
                                Text(
                                  admin
                                      ? 'Kelola acara dan koordinasikan para ketua panitia.'
                                      : 'Pilih event untuk melanjutkan kolaborasi.',
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.diversity_3_outlined,
                            size: 36,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Event saya',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        '${events.length} event',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppSpacing.of(context).md),
                  if (events.isEmpty)
                    const EmptyState(
                      'Event yang Anda ikuti akan muncul di sini. Hubungi administrator untuk bergabung.',
                      icon: Icons.event_busy_outlined,
                    ),
                  for (final event in events)
                    EventCard(
                      event: event,
                      admin: admin,
                      currentUserId: service.uid,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EventPage(
                              service: service,
                              event: event,
                              profile: profile,
                              users: users,
                            ),
                          ),
                        );
                        reload();
                      },
                    ),
                ] else if (tab == 1) ...[
                  Text(
                    'Profil saya',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: AppSpacing.of(context).lg),
                  ProfileCard(
                    profile: profile,
                    admin: admin,
                    onEdit: () async {
                      final result = await editRecord(
                        context,
                        title: 'Edit profil',
                        initial: profile,
                        fields: const [
                          Field('name', 'Nama'),
                          Field('username', 'Username'),
                          Field(
                            'phone',
                            'Nomor HP',
                            required: false,
                            kind: 'phone',
                          ),
                        ],
                        save: (v) => controller.saveProfile(v),
                      );
                      if (result == true) reload();
                    },
                  ),
                ] else ...[
                  Text(
                    'Pengguna',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: AppSpacing.of(context).xs),
                  Text(
                    'Kelola akses dan informasi akun pengguna aplikasi.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: AppSpacing.of(context).lg),
                  if (users.isEmpty)
                    const EmptyState(
                      'Belum ada pengguna yang terdaftar.',
                      icon: Icons.group_off_outlined,
                    ),
                  for (final user in users)
                    UserCard(
                      user: user,
                      onEdit: () => userEditor(user),
                      onDelete: user['id'] == service.uid
                          ? null
                          : () => deleteUser(user),
                    ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
