import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'db/auth_service.dart';
import 'db/local_store.dart';
import 'db/repository.dart';
import 'data/academic_calendar.dart';
import 'splash.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OrgTrackerApp());
}

class OrgTrackerApp extends StatefulWidget {
  const OrgTrackerApp({super.key});

  @override
  State<OrgTrackerApp> createState() => _OrgTrackerAppState();
}

class _OrgTrackerAppState extends State<OrgTrackerApp> {
  bool _splashFinished = false;
  AuthResult? _session;
  String? _password;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SUNN OrgHub',
    theme: buildAppTheme(),
    home: !_splashFinished
        ? SplashScreen(onFinished: () => setState(() => _splashFinished = true))
        : _session == null
        ? LoginScreen(
            onLogin: (result, password) {
              setState(() {
                _session = result;
                _password = password;
              });
            },
          )
        : HomeScreen(
            user: _session!.user,
            email: _session!.user['email']?.toString() ?? '',
            password: _password ?? '',
            authenticatedOffline: _session!.isOffline,
            onLogout: () => setState(() {
              _session = null;
              _password = null;
            }),
          ),
  );
}

typedef LoginCallback = void Function(AuthResult result, String password);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin, this.data});
  final LoginCallback onLogin;
  final LocalOrganizationData? data;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _workingOffline = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _workingOffline = false;
    });
    try {
      final result = await OrgTrackerRepository.instance.login(
        _email.text,
        _password.text,
      );
      if (!mounted) return;
      setState(() => _workingOffline = result.isOffline);
      widget.onLogin(result, _password.text);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Unable to log in. $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kNavy,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/sunn_pulse_cover.jpeg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const ColoredBox(color: kNavy),
        ),
        const ColoredBox(color: Color(0xB3082D46)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(26),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/sunn_orgtrack_logo_transparent.png',
                          height: 72,
                          width: 260,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.account_balance,
                                size: 110,
                                color: kGold,
                              ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'SUNN OrgHub',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in to your campus community',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 30),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) =>
                            value == null || !value.contains('@')
                            ? 'Enter a valid email.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Enter your password.'
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (_workingOffline) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Working offline',
                          style: TextStyle(
                            color: kMuted,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _loading ? null : _submit,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(_loading ? 'Signing in…' : 'Log in'),
                        style: FilledButton.styleFrom(
                          backgroundColor: kNavy,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) =>
                                const UniversityCalendarScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Browse calendar as guest'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (context) => RegisterScreen(
                                    onRegistered: widget.onLogin,
                                  ),
                                ),
                              ),
                        child: const Text('New here? Create account'),
                      ),
                      FutureBuilder<int>(
                        future: (widget.data ?? OrgTrackerRepository.instance)
                            .adminCount(),
                        builder: (context, snapshot) => snapshot.data == 0
                            ? TextButton.icon(
                                onPressed: _loading
                                    ? null
                                    : () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (context) => RegisterScreen(
                                            onRegistered: widget.onLogin,
                                            data: widget.data,
                                          ),
                                        ),
                                      ),
                                icon: const Icon(Icons.admin_panel_settings),
                                label: const Text('Set up admin account'),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onRegistered, this.data});

  final LoginCallback onRegistered;
  final LocalOrganizationData? data;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _passwordVisible = false;
  bool _confirmVisible = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _studentId.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
        ? null
        : 'Enter a valid email address.';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await OrgTrackerRepository.instance.register(
        name: _name.text.trim(),
        studentId: _studentId.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      widget.onRegistered(result, _password.text);
      Navigator.of(context).pop();
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Unable to create the account on this device.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _passwordField({required bool confirm}) {
    final visible = confirm ? _confirmVisible : _passwordVisible;
    return TextFormField(
      controller: confirm ? _confirm : _password,
      obscureText: !visible,
      autofillHints: confirm ? null : const [AutofillHints.newPassword],
      decoration: InputDecoration(
        labelText: confirm ? 'Confirm password' : 'Password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: visible ? 'Hide password' : 'Show password',
          onPressed: () => setState(() {
            if (confirm) {
              _confirmVisible = !_confirmVisible;
            } else {
              _passwordVisible = !_passwordVisible;
            }
          }),
          icon: Icon(visible ? Icons.visibility_off : Icons.visibility),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Enter your password.';
        if (!confirm && value.length < 8) {
          return 'Use at least 8 characters.';
        }
        if (confirm && value != _password.text) {
          return 'Passwords do not match.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/sunn_logo_transparent.png',
                      height: 110,
                      width: 110,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.account_balance,
                        size: 90,
                        color: kGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FutureBuilder<int>(
                    future: (widget.data ?? OrgTrackerRepository.instance)
                        .adminCount(),
                    builder: (context, snapshot) => snapshot.data == 0
                        ? const Card(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: Text(
                                'No admin exists. This account will become the admin.',
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      final length = value?.trim().length ?? 0;
                      return length < 2 || length > 100
                          ? 'Name must be 2 to 100 characters.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _studentId,
                    decoration: const InputDecoration(
                      labelText: 'Student ID',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) =>
                        RegExp(r'^[A-Za-z0-9-]{3,30}$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Use 3 to 30 letters, numbers, or dashes.',
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: _validateEmail,
                  ),
                  const SizedBox(height: 14),
                  _passwordField(confirm: false),
                  const SizedBox(height: 14),
                  _passwordField(confirm: true),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: _loading ? null : _submit,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add_alt_1),
                    label: Text(
                      _loading ? 'Creating account…' : 'Create account',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: kNavy,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.email,
    required this.password,
    required this.authenticatedOffline,
    required this.onLogout,
  });
  final Map<String, Object?> user;
  final String email;
  final String password;
  final bool authenticatedOffline;
  final VoidCallback onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class AdminTab extends StatefulWidget {
  const AdminTab({super.key, required this.requesterId, this.data});

  final int requesterId;
  final LocalOrganizationData? data;

  @override
  State<AdminTab> createState() => _AdminTabState();
}

class _AdminTabState extends State<AdminTab>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;
  LocalOrganizationData get _data =>
      widget.data ?? OrgTrackerRepository.instance;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TabBar(
        controller: _controller,
        labelColor: kNavy,
        tabs: const [
          Tab(text: 'Users'),
          Tab(text: 'Organizations'),
          Tab(text: 'Official events'),
        ],
      ),
      Expanded(
        child: TabBarView(
          controller: _controller,
          children: [
            _AdminUsersPanel(requesterId: widget.requesterId, data: _data),
            _AdminOrganizationsPanel(
              requesterId: widget.requesterId,
              data: _data,
            ),
            _OfficialEventsPanel(),
          ],
        ),
      ),
    ],
  );
}

class _AdminUsersPanel extends StatefulWidget {
  const _AdminUsersPanel({required this.requesterId, required this.data});

  final int requesterId;
  final LocalOrganizationData data;

  @override
  State<_AdminUsersPanel> createState() => _AdminUsersPanelState();
}

class _AdminUsersPanelState extends State<_AdminUsersPanel> {
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.data.users();
  }

  void _reload() {
    setState(() => _future = widget.data.users());
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      final users = snapshot.data ?? const [];
      if (users.isEmpty) {
        return const Center(child: Text('No accounts found.'));
      }
      return ListView.builder(
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          final isAdmin = user['system_role'] == 'admin';
          return ListTile(
            leading: Icon(
              isAdmin ? Icons.admin_panel_settings : Icons.person_outline,
            ),
            title: Text(user['name']?.toString() ?? 'User'),
            subtitle: Text(isAdmin ? 'Admin' : 'Student'),
            trailing: isAdmin
                ? TextButton(
                    onPressed: () async {
                      try {
                        await widget.data.setSystemRole(
                          widget.requesterId,
                          user['id'] as int,
                          'student',
                        );
                        _reload();
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              error is LocalStoreException
                                  ? error.message
                                  : 'Unable to make this account a student.',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Make student'),
                  )
                : TextButton(
                    onPressed: () async {
                      await widget.data.setSystemRole(
                        widget.requesterId,
                        user['id'] as int,
                        'admin',
                      );
                      _reload();
                    },
                    child: const Text('Promote to admin'),
                  ),
          );
        },
      );
    },
  );
}

class _AdminOrganizationsPanel extends StatefulWidget {
  const _AdminOrganizationsPanel({
    required this.requesterId,
    required this.data,
  });

  final int requesterId;
  final LocalOrganizationData data;

  @override
  State<_AdminOrganizationsPanel> createState() =>
      _AdminOrganizationsPanelState();
}

class _AdminOrganizationsPanelState extends State<_AdminOrganizationsPanel> {
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _future = widget.data.organizationRows(widget.requesterId));
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, Object?>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final organizations = snapshot.data ?? const [];
          if (organizations.isEmpty) {
            return const Center(child: Text('No organizations found.'));
          }
          return ListView.builder(
            itemCount: organizations.length,
            itemBuilder: (context, index) {
              final organization = organizations[index];
              final name = organization['name']?.toString() ?? 'Organization';
              final status = organization['status']?.toString() ?? 'approved';
              return ListTile(
                title: Text(name),
                subtitle: Text(status == 'approved' ? 'Approved' : status),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () async {
                        await widget.data.approveOrganization(
                          widget.requesterId,
                          organization['id'] as int,
                        );
                        _reload();
                      },
                      child: const Text('Approve'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await widget.data.deleteOrganization(
                          widget.requesterId,
                          organization['id'] as int,
                        );
                        _reload();
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
}

class _OfficialEventsPanel extends StatefulWidget {
  @override
  State<_OfficialEventsPanel> createState() => _OfficialEventsPanelState();
}

class _OfficialEventsPanelState extends State<_OfficialEventsPanel> {
  final _title = TextEditingController();
  DateTime _start = DateTime(2026, 8);
  DateTime _end = DateTime(2026, 8);
  String _type = 'academic';

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2026, 6),
      lastDate: DateTime(2027, 7),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked.isBefore(_start) ? _start : picked;
      }
    });
  }

  String _dateLabel(DateTime date) => '${date.month}/${date.day}/${date.year}';

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Event title'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickDate(true),
                child: Text('Start: ${_dateLabel(_start)}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickDate(false),
                child: Text('End: ${_dateLabel(_end)}'),
              ),
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(labelText: 'Type'),
          items: const [
            DropdownMenuItem(value: 'academic', child: Text('Academic')),
            DropdownMenuItem(value: 'holiday', child: Text('Holiday')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _type = value);
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () {
            final title = _title.text.trim();
            if (title.isEmpty) return;
            setState(() {
              academicCalendarEvents.add(
                CalendarEvent(
                  title: title,
                  start: _start,
                  end: _end,
                  type: _type,
                ),
              );
              _title.clear();
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Official event added to the calendar.'),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Create official event'),
        ),
      ],
    ),
  );
}

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key, required this.requesterId, this.data});

  final int requesterId;
  final LocalOrganizationData? data;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  LocalOrganizationData get _data =>
      widget.data ?? OrgTrackerRepository.instance;
  List<Map<String, Object?>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    final users = await _data.users();
    if (mounted) {
      setState(() {
        _users = users;
        _loading = false;
      });
    }
  }

  Future<void> _reload() async {
    if (mounted) setState(() => _loading = true);
    await _loadUsers();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Manage users')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _users.isEmpty
        ? const Center(child: Text('No local users found.'))
        : ListView.builder(
            itemCount: _users.length,
            itemBuilder: (context, index) {
              final user = _users[index];
              final isAdmin = user['system_role'] == 'admin';
              return ListTile(
                leading: Icon(
                  isAdmin ? Icons.admin_panel_settings : Icons.person_outline,
                ),
                title: Text(user['name']?.toString() ?? 'User'),
                subtitle: Text(
                  '${user['email'] ?? ''} · ${isAdmin ? 'Admin' : 'Student'}',
                ),
                trailing: isAdmin
                    ? const Chip(label: Text('Admin'))
                    : TextButton.icon(
                        key: ValueKey('promote-${user['id']}'),
                        onPressed: () async {
                          try {
                            await _data.promoteUser(
                              widget.requesterId,
                              user['id'] as int,
                            );
                            await _reload();
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Only admins can promote users.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.arrow_upward),
                        label: const Text('Promote user'),
                      ),
              );
            },
          ),
  );
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _syncStatus = '';
  final bool _syncing = false;
  late bool _workingOffline;
  int _refreshSeed = 0;

  @override
  void initState() {
    super.initState();
    _workingOffline = true;
  }

  Future<void> _refresh() async {
    if (mounted) setState(() => _refreshSeed++);
  }

  Future<void> _runSync() async {
    setState(() {
      _syncStatus = 'Offline mode: data is saved on this phone';
      _workingOffline = true;
    });
  }

  Future<void> _reload() async {
    if (mounted) setState(() => _refreshSeed++);
  }

  int _unread(Map<String, Object?> row) =>
      row['is_read'] == 1 || row['is_read'] == true ? 0 : 1;

  Future<void> _notifications() async {
    final notifications = await OrgTrackerRepository.instance.notifications(
      widget.user['id'] as int,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .65,
          child: notifications.isEmpty
              ? const Center(child: Text('No notifications yet.'))
              : ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) => ListTile(
                    leading: Icon(
                      _unread(notifications[index]) == 1
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none,
                      color: kNavy,
                    ),
                    title: Text(
                      notifications[index]['message']?.toString() ?? '',
                    ),
                    subtitle: Text(
                      notifications[index]['created_at']?.toString() ?? '',
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.user['name']?.toString().trim();
    final isAdmin = widget.user['system_role'] == 'admin';
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/sunn_logo_transparent.png',
                width: 35,
                height: 35,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.account_balance, size: 30, color: kGold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'SUNN OrgHub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isAdmin) ...[
              const SizedBox(width: 8),
              const Chip(
                label: Text(
                  'ADMIN',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                backgroundColor: kGold,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
        actions: [
          if (widget.user['system_role'] == 'admin')
            IconButton(
              tooltip: 'Manage users',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) =>
                      AdminUsersScreen(requesterId: widget.user['id'] as int),
                ),
              ),
              icon: const Icon(Icons.manage_accounts),
            ),
          IconButton(
            tooltip: _syncStatus.isEmpty ? 'Sync now' : _syncStatus,
            onPressed: _syncing ? null : () => _runSync(),
            icon: _syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kGold,
                    ),
                  )
                : const Icon(Icons.sync),
          ),
          FutureBuilder<List<Map<String, Object?>>>(
            key: ValueKey(_refreshSeed),
            future: OrgTrackerRepository.instance.notifications(
              widget.user['id'] as int,
            ),
            builder: (context, snapshot) {
              final unread =
                  snapshot.data?.fold<int>(
                    0,
                    (total, row) => total + _unread(row),
                  ) ??
                  0;
              return IconButton(
                tooltip: 'Notifications',
                onPressed: _notifications,
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Log out',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(34),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      if (_workingOffline) ...[
                        const Icon(Icons.cloud_off, size: 15, color: kGold),
                        const SizedBox(width: 4),
                        const Text(
                          'Working offline',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          _syncStatus.isNotEmpty
                              ? _syncStatus
                              : (displayName?.isNotEmpty == true
                                    ? 'Hello, $displayName'
                                    : 'Welcome'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: IndexedStack(
          index: _tab,
          children: isAdmin
              ? [
                  EventsTab(
                    key: ValueKey('events-$_refreshSeed'),
                    user: widget.user,
                    onChanged: _reload,
                  ),
                  OrganizationsTab(
                    key: ValueKey('orgs-$_refreshSeed'),
                    userId: widget.user['id'] as int,
                    isSystemAdmin: true,
                    onChanged: _reload,
                  ),
                  const CalendarTab(),
                  AdminTab(
                    key: ValueKey('admin-$_refreshSeed'),
                    requesterId: widget.user['id'] as int,
                  ),
                ]
              : [
                  EventsTab(
                    key: ValueKey('events-$_refreshSeed'),
                    user: widget.user,
                    onChanged: _reload,
                  ),
                  ProposalsTab(
                    key: ValueKey('proposals-$_refreshSeed'),
                    user: widget.user,
                    onChanged: _reload,
                  ),
                  OrganizationsTab(
                    key: ValueKey('orgs-$_refreshSeed'),
                    userId: widget.user['id'] as int,
                    isSystemAdmin: false,
                    onChanged: _reload,
                  ),
                  const CalendarTab(),
                ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: isAdmin
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.event_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: 'Events',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: 'Organizations',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Calendar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.admin_panel_settings_outlined),
                  selectedIcon: Icon(Icons.admin_panel_settings),
                  label: 'Admin',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.event_outlined),
                  selectedIcon: Icon(Icons.event),
                  label: 'Events',
                ),
                NavigationDestination(
                  icon: Icon(Icons.lightbulb_outline),
                  selectedIcon: Icon(Icons.lightbulb),
                  label: 'Proposals',
                ),
                NavigationDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups),
                  label: 'Organizations',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month),
                  label: 'Calendar',
                ),
              ],
      ),
    );
  }
}

class EventsTab extends StatelessWidget {
  const EventsTab({
    super.key,
    required this.user,
    required this.onChanged,
    this.data,
  });
  final Map<String, Object?> user;
  final Future<void> Function() onChanged;
  final LocalOrganizationData? data;

  LocalOrganizationData get _data => data ?? OrgTrackerRepository.instance;

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _data.eventRows(user['id'] as int),
    builder: (context, snapshot) {
      final events = (snapshot.data ?? [])
          .where(
            (event) =>
                (event['status']?.toString().toLowerCase() ?? '') == 'approved',
          )
          .toList();
      if (snapshot.connectionState == ConnectionState.waiting &&
          events.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      return Column(
        children: [
          _CreateEventActions(user: user, onChanged: onChanged, data: _data),
          Expanded(
            child: events.isEmpty
                ? const _EmptyState(
                    icon: Icons.event_busy,
                    text: 'No approved events are cached yet.',
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          title: Text(
                            event['title']?.toString() ?? 'Event',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: kInk,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(
                              '${event['org_name'] ?? 'Organization'}\n${event['start_at'] ?? ''} · ${event['location'] ?? ''}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _showEvent(
                            context,
                            event,
                            user['id'] as int,
                            onChanged,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}

class _CreateEventActions extends StatelessWidget {
  const _CreateEventActions({
    required this.user,
    required this.onChanged,
    required this.data,
  });

  final Map<String, Object?> user;
  final Future<void> Function() onChanged;
  final LocalOrganizationData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: FutureBuilder<List<Map<String, Object?>>>(
        future: data.creatableOrganizationRows(user['id'] as int),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox.shrink();
          }
          final eligible = snapshot.data ?? const [];
          if (eligible.isNotEmpty) {
            return FilledButton.icon(
              onPressed: () =>
                  _createDirectEvent(context, user, onChanged, data, eligible),
              icon: const Icon(Icons.event_available),
              label: const Text('Create event'),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'You need to be a President or Founder to create events directly.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kMuted),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () =>
                    _createProposal(context, user, onChanged, data),
                icon: const Icon(Icons.add),
                label: const Text('Create proposal'),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> _showEvent(
  BuildContext context,
  Map<String, Object?> event,
  int userId,
  Future<void> Function() onChanged,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event['title']?.toString() ?? 'Event',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: kNavy, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${event['org_name'] ?? 'Organization'} · ${event['location'] ?? ''}',
            ),
            Text('${event['start_at'] ?? ''} – ${event['end_at'] ?? ''}'),
            const SizedBox(height: 12),
            Text(
              event['description']?.toString() ?? 'No description available.',
            ),
            const SizedBox(height: 20),
            const Text(
              'Your RSVP',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final item in const [
                  ('going', 'Going'),
                  ('maybe', 'Maybe'),
                  ('not_going', 'Not going'),
                ])
                  OutlinedButton(
                    onPressed: () async {
                      await OrgTrackerRepository.instance.rsvp(
                        event['id'] as int,
                        userId,
                        item.$1,
                      );
                      if (context.mounted) Navigator.pop(context);
                      await onChanged();
                    },
                    child: Text(item.$2),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class ProposalsTab extends StatelessWidget {
  const ProposalsTab({
    super.key,
    required this.user,
    required this.onChanged,
    this.data,
  });
  final Map<String, Object?> user;
  final Future<void> Function() onChanged;
  final LocalOrganizationData? data;

  LocalOrganizationData get _data => data ?? OrgTrackerRepository.instance;

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, Object?>>>(
    future: _data.proposalRows(user['id'] as int),
    builder: (context, snapshot) {
      final proposals = snapshot.data ?? [];
      return Column(
        children: [
          _CreateEventActions(user: user, onChanged: onChanged, data: _data),
          Expanded(
            child: proposals.isEmpty
                ? const _EmptyState(
                    icon: Icons.lightbulb_outline,
                    text: 'No proposals yet.',
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: proposals.length,
                    itemBuilder: (context, index) {
                      final proposal = proposals[index];
                      final waiting = (proposal['id'] as int? ?? 0) < 0;
                      return Card(
                        child: ListTile(
                          title: Text(
                            proposal['title']?.toString() ?? 'Proposal',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${proposal['org_name'] ?? 'Organization'}\n${proposal['start_at'] ?? ''} · ${proposal['location'] ?? ''}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                proposal['status']?.toString().toLowerCase() ==
                                        'approved'
                                    ? 'Approved'
                                    : 'Proposed',
                                style: const TextStyle(
                                  color: kNavy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (waiting)
                                const Text(
                                  'Waiting to sync',
                                  style: TextStyle(color: kMuted, fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );
}

Future<void> _createProposal(
  BuildContext context,
  Map<String, Object?> user,
  Future<void> Function() onChanged,
  LocalOrganizationData data,
) async {
  final organizations = (await data.organizationRows(user['id'] as int))
      .where((organization) => organization['my_role'] != null)
      .toList();
  if (!context.mounted) return;
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  final start = TextEditingController();
  final end = TextEditingController();
  int? selectedOrgId;
  String? saveError;
  var saving = false;
  final created = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Propose an event'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selectedOrgId,
                    decoration: const InputDecoration(
                      labelText: 'Organization',
                      isDense: true,
                    ),
                    items: organizations
                        .map(
                          (organization) => DropdownMenuItem<int>(
                            value: organization['id'] as int,
                            child: Text(
                              organization['name']?.toString() ??
                                  'Organization',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => selectedOrgId = value),
                    validator: (value) =>
                        value == null ? 'Choose an organization.' : null,
                  ),
                  const SizedBox(height: 10),
                  _dialogField(
                    title,
                    'Event title',
                    validator: (value) {
                      final length = value?.trim().length ?? 0;
                      return length < 3 || length > 150
                          ? 'Title must be 3 to 150 characters.'
                          : null;
                    },
                  ),
                  _dialogField(
                    description,
                    'Description',
                    maxLines: 3,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a description.'
                        : null,
                  ),
                  _dialogField(
                    location,
                    'Location',
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a location.'
                        : null,
                  ),
                  _proposalDateField(
                    dialogContext,
                    start,
                    'Start date and time',
                    requiredField: true,
                  ),
                  _proposalDateField(
                    dialogContext,
                    end,
                    'End date and time (optional)',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final endDate = DateTime.tryParse(value.trim());
                      if (endDate == null) {
                        return 'Choose a valid end date/time.';
                      }
                      final startDate = DateTime.tryParse(start.text.trim());
                      if (startDate != null && !endDate.isAfter(startDate)) {
                        return 'End must be after the start.';
                      }
                      return null;
                    },
                  ),
                  if (organizations.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Join an organization first.',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  if (saveError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        saveError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving
                ? null
                : () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: saving || organizations.isEmpty
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setDialogState(() {
                      saving = true;
                      saveError = null;
                    });
                    try {
                      await data.propose(user['id'] as int, {
                        'org_id': selectedOrgId!,
                        'title': title.text.trim(),
                        'description': description.text.trim(),
                        'location': location.text.trim(),
                        'start_at': DateTime.parse(start.text.trim())
                            .toIso8601String(),
                        'end_at': end.text.trim().isEmpty
                            ? ''
                            : DateTime.parse(end.text.trim()).toIso8601String(),
                      });
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (_) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          saving = false;
                          saveError = 'Could not save this proposal locally. Check the organization and try again.';
                        });
                      }
                    }
                  },
            child: Text(saving ? 'Saving…' : 'Save offline'),
          ),
        ],
      ),
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 300));
  title.dispose();
  description.dispose();
  location.dispose();
  start.dispose();
  end.dispose();
  if (created == true) {
    await onChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Proposal saved locally.')),
        );
    }
  }
}

Future<void> _createDirectEvent(
  BuildContext context,
  Map<String, Object?> user,
  Future<void> Function() onChanged,
  LocalOrganizationData data,
  List<Map<String, Object?>> organizations,
) async {
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController();
  final description = TextEditingController();
  final location = TextEditingController();
  final start = TextEditingController();
  final end = TextEditingController();
  int? selectedOrgId;
  String? saveError;
  var saving = false;
  final created = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Create approved event'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selectedOrgId,
                    decoration: const InputDecoration(
                      labelText: 'Organization',
                    ),
                    items: organizations
                        .map(
                          (organization) => DropdownMenuItem<int>(
                            value: organization['id'] as int,
                            child: Text(
                              organization['name']?.toString() ??
                                  'Organization',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => selectedOrgId = value),
                    validator: (value) =>
                        value == null ? 'Choose an organization.' : null,
                  ),
                  const SizedBox(height: 10),
                  _dialogField(
                    title,
                    'Event title',
                    validator: (value) {
                      final length = value?.trim().length ?? 0;
                      return length < 3 || length > 150
                          ? 'Title must be 3 to 150 characters.'
                          : null;
                    },
                  ),
                  _dialogField(
                    description,
                    'Description',
                    maxLines: 3,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a description.'
                        : null,
                  ),
                  _dialogField(
                    location,
                    'Location',
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a location.'
                        : null,
                  ),
                  _proposalDateField(
                    dialogContext,
                    start,
                    'Start date and time',
                    requiredField: true,
                  ),
                  _proposalDateField(
                    dialogContext,
                    end,
                    'End date and time (optional)',
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final endDate = DateTime.tryParse(value.trim());
                      final startDate = DateTime.tryParse(start.text.trim());
                      if (endDate == null) {
                        return 'Choose a valid end date/time.';
                      }
                      if (startDate != null && !endDate.isAfter(startDate)) {
                        return 'End must be after the start.';
                      }
                      return null;
                    },
                  ),
                  if (saveError != null)
                    Text(saveError!, style: const TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving
                ? null
                : () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setDialogState(() {
                      saving = true;
                      saveError = null;
                    });
                    try {
                      await data.createApprovedEvent(user['id'] as int, {
                        'org_id': selectedOrgId!,
                        'title': title.text.trim(),
                        'description': description.text.trim(),
                        'location': location.text.trim(),
                        'start_at': DateTime.parse(start.text.trim())
                            .toIso8601String(),
                        'end_at': end.text.trim().isEmpty
                            ? ''
                            : DateTime.parse(end.text.trim()).toIso8601String(),
                      });
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (_) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          saving = false;
                          saveError = 'Could not create this event locally. Check your role and try again.';
                        });
                      }
                    }
                  },
            child: Text(saving ? 'Saving…' : 'Save approved event'),
          ),
        ],
      ),
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 300));
  title.dispose();
  description.dispose();
  location.dispose();
  start.dispose();
  end.dispose();
  if (created == true) await onChanged();
}

Widget _dialogField(
  TextEditingController controller,
  String label, {
  String? Function(String?)? validator,
  int maxLines = 1,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: TextFormField(
    controller: controller,
    maxLines: maxLines,
    decoration: InputDecoration(labelText: label, isDense: true),
    validator: validator,
  ),
);

Widget _proposalDateField(
  BuildContext context,
  TextEditingController controller,
  String label, {
  bool requiredField = false,
  String? Function(String?)? validator,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: TextFormField(
    controller: controller,
    readOnly: true,
    onTap: () => _pickProposalDateTime(context, controller),
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      suffixIcon: const Icon(Icons.calendar_today_outlined),
    ),
    validator:
        validator ??
        (value) {
          if (value == null || value.trim().isEmpty) {
            return requiredField ? 'Choose a date and time.' : null;
          }
          return DateTime.tryParse(value.trim()) == null
              ? 'Choose a valid date and time.'
              : null;
        },
  ),
);

Future<void> _pickProposalDateTime(
  BuildContext context,
  TextEditingController controller,
) async {
  final existing = DateTime.tryParse(controller.text.trim());
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    initialDate: existing ?? now,
    firstDate: DateTime(now.year - 1),
    lastDate: DateTime(now.year + 10),
  );
  if (date == null || !context.mounted) return;
  final time = await showTimePicker(
    context: context,
    initialTime: existing == null
        ? TimeOfDay.fromDateTime(now)
        : TimeOfDay.fromDateTime(existing),
  );
  if (time == null) return;
  controller.text = DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  ).toIso8601String();
}

class OrganizationsTab extends StatelessWidget {
  const OrganizationsTab({
    super.key,
    required this.userId,
    required this.onChanged,
    this.isSystemAdmin = false,
    this.data,
  });
  final int userId;
  final Future<void> Function() onChanged;
  final bool isSystemAdmin;
  final LocalOrganizationData? data;

  LocalOrganizationData get _data => data ?? OrgTrackerRepository.instance;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isSystemAdmin)
              FilledButton.icon(
                onPressed: () =>
                    _createOrganization(context, userId, onChanged, _data),
                icon: const Icon(Icons.add_business),
                label: const Text('Create organization'),
              )
            else ...[
              FilledButton.icon(
                onPressed: () =>
                    _createOrganization(context, userId, onChanged, _data),
                icon: const Icon(Icons.add_business),
                label: const Text('Create organization'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _joinById(context, userId, onChanged, _data),
                icon: const Icon(Icons.group_add),
                label: const Text('Join by organization ID'),
              ),
            ],
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: _data.organizationRows(userId),
          builder: (context, snapshot) {
            final organizations = snapshot.data ?? [];
            if (organizations.isEmpty) {
              return const _EmptyState(
                icon: Icons.groups_outlined,
                text: 'No organizations cached yet. Sync or join by ID.',
              );
            }
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: organizations.length,
              itemBuilder: (context, index) {
                final organization = organizations[index];
                final member =
                    organization['my_role'] != null &&
                    organization['my_role'] != '';
                return Card(
                  child: ListTile(
                    title: Text(
                      organization['name']?.toString() ?? 'Organization',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      organization['description']?.toString() ?? '',
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => OrganizationDetailScreen(
                          organizationId: organization['id'] as int,
                          userId: userId,
                          isSystemAdmin: isSystemAdmin,
                          data: _data,
                          onChanged: onChanged,
                        ),
                      ),
                    ),
                    trailing: isSystemAdmin
                        ? const Chip(label: Text('Admin'))
                        : member
                        ? TextButton(
                            onPressed: () async {
                              try {
                                await _data.leave(
                                  organization['id'] as int,
                                  userId,
                                );
                                await onChanged();
                              } catch (error) {
                                debugPrint(
                                  'Could not leave organization: $error',
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not leave. Please try again.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Text('Leave'),
                          )
                        : FilledButton(
                            onPressed: () async {
                              try {
                                await _data.join(
                                  organization['id'] as int,
                                  userId,
                                );
                                await onChanged();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Joined ${organization['name'] ?? 'organization'}.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (error) {
                                debugPrint(
                                  'Could not join organization: $error',
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Could not join. Please try again.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Text('Join'),
                          ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

class OrganizationDetailScreen extends StatefulWidget {
  const OrganizationDetailScreen({
    super.key,
    required this.organizationId,
    required this.userId,
    required this.isSystemAdmin,
    required this.data,
    required this.onChanged,
  });

  final int organizationId;
  final int userId;
  final bool isSystemAdmin;
  final LocalOrganizationData data;
  final Future<void> Function() onChanged;

  @override
  State<OrganizationDetailScreen> createState() =>
      _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  late Future<_OrganizationDetailData> _details;

  @override
  void initState() {
    super.initState();
    _details = _load();
  }

  Future<_OrganizationDetailData> _load() async {
    final results = await Future.wait<Object>([
      widget.data.organizationDetail(widget.organizationId, widget.userId),
      widget.data.organizationMembers(widget.organizationId),
      widget.data.organizationEvents(widget.organizationId),
      widget.data.organizationPendingProposals(widget.organizationId),
    ]);
    return _OrganizationDetailData(
      organization: results[0] as Map<String, Object?>,
      members: results[1] as List<Map<String, Object?>>,
      events: results[2] as List<Map<String, Object?>>,
      proposals: results[3] as List<Map<String, Object?>>,
    );
  }

  Future<void> _refresh() async {
    final details = _load();
    setState(() {
      _details = details;
    });
    await details;
    await widget.onChanged();
  }

  bool _isCalendar(Map<String, Object?> organization) =>
      organization['name']?.toString().toLowerCase() == 'university calendar';

  Future<void> _editMember(Map<String, Object?> member) async {
    final isOfficer = member['role'] == 'officer';
    var role = isOfficer ? 'officer' : 'member';
    final position = TextEditingController(
      text: member['position']?.toString() ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Edit ${member['name'] ?? 'member'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Membership role'),
                items: const [
                  DropdownMenuItem(value: 'member', child: Text('Member')),
                  DropdownMenuItem(value: 'officer', child: Text('Officer')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
              ),
              TextField(
                controller: position,
                decoration: const InputDecoration(labelText: 'Position'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final editedPosition = position.text.trim();
    position.dispose();
    if (saved != true || !mounted) return;
    try {
      await widget.data.updateMembership(
        widget.userId,
        widget.organizationId,
        member['id'] as int,
        role,
        editedPosition,
      );
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only organization officers can edit members.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Organization details')),
    body: FutureBuilder<_OrganizationDetailData>(
      future: _details,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return snapshot.hasError
              ? const Center(child: Text('Organization details unavailable.'))
              : const Center(child: CircularProgressIndicator());
        }
        final details = snapshot.data!;
        final organization = details.organization;
        final isCalendar = _isCalendar(organization);
        final isMember = organization['my_role'] != null;
        final canManage =
            widget.isSystemAdmin ||
            organization['my_role']?.toString() == 'officer';
        final now = DateTime.now();
        final upcoming = details.events.where((event) {
          final start = DateTime.tryParse(event['start_at']?.toString() ?? '');
          return start == null || !start.isBefore(now);
        }).toList();
        upcoming.sort((a, b) {
          final first = DateTime.tryParse(a['start_at']?.toString() ?? '');
          final second = DateTime.tryParse(b['start_at']?.toString() ?? '');
          if (first == null) return second == null ? 0 : 1;
          if (second == null) return -1;
          return first.compareTo(second);
        });
        final past = details.events.where((event) {
          final start = DateTime.tryParse(event['start_at']?.toString() ?? '');
          return start != null && start.isBefore(now);
        }).toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      organization['name']?.toString() ?? 'Organization',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      organization['description']?.toString().isNotEmpty == true
                          ? organization['description'].toString()
                          : 'No description available.',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${organization['member_count'] ?? details.members.length} members',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your role: ${organization['my_role']?.toString() ?? 'Not a member'}'
                      '${organization['my_position']?.toString().trim().isNotEmpty == true ? ' · ${organization['my_position']}' : ''}',
                    ),
                    Text(
                      'Created ${organization['created_at']?.toString() ?? 'date unavailable'}',
                    ),
                    if (isCalendar)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('University calendar is read-only.'),
                      )
                    else if (widget.isSystemAdmin)
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Admin accounts cannot join organizations.',
                        ),
                      )
                    else if (isMember)
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton(
                          onPressed: () async {
                            try {
                              await widget.data.leave(
                                widget.organizationId,
                                widget.userId,
                              );
                              await _refresh();
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not leave this organization.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Leave'),
                        ),
                      )
                    else
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: () async {
                            await widget.data.join(
                              widget.organizationId,
                              widget.userId,
                            );
                            await _refresh();
                          },
                          child: const Text('Join'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            _sectionTitle('Officers'),
            ...details.members
                .where((member) => member['role'] == 'officer')
                .map((member) => _memberTile(member, canManage && !isCalendar)),
            _sectionTitle('All members'),
            if (details.members.isEmpty)
              const ListTile(title: Text('No members yet.')),
            ...details.members.map(
              (member) => _memberTile(member, canManage && !isCalendar),
            ),
            _sectionTitle('Upcoming approved events'),
            ...upcoming.map(_eventTile),
            _sectionTitle('Pending proposals'),
            if (details.proposals.isEmpty)
              const ListTile(title: Text('No pending proposals.')),
            ...details.proposals.map(
              (proposal) => Card(
                child: ListTile(
                  title: Text(proposal['title']?.toString() ?? 'Proposal'),
                  subtitle: Text(
                    '${proposal['start_at'] ?? ''} · ${proposal['location'] ?? ''}',
                  ),
                  trailing: canManage && !isCalendar
                      ? Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Approve proposal',
                              onPressed: () => _review(proposal, true),
                              icon: const Icon(Icons.check_circle_outline),
                            ),
                            IconButton(
                              tooltip: 'Reject proposal',
                              onPressed: () => _review(proposal, false),
                              icon: const Icon(Icons.cancel_outlined),
                            ),
                          ],
                        )
                      : const Icon(Icons.hourglass_top),
                ),
              ),
            ),
            _sectionTitle('Past approved events'),
            ...past.map(_eventTile),
            if (isCalendar) ...[
              _sectionTitle('Calendar view (read-only)'),
              const SizedBox(
                height: 460,
                child: CalendarTab(showDetailsButton: false),
              ),
            ],
          ],
        );
      },
    ),
  );

  Widget _memberTile(Map<String, Object?> member, bool canEdit) => Card(
    child: ListTile(
      title: Text(member['name']?.toString() ?? 'Member'),
      subtitle: Text(
        '${member['role'] ?? 'member'}${member['position']?.toString().isNotEmpty == true ? ' · ${member['position']}' : ''}\nJoined ${member['joined_at'] ?? 'date unavailable'}',
      ),
      isThreeLine: true,
      trailing: canEdit && member['id'] != widget.userId
          ? IconButton(
              tooltip: 'Edit membership',
              onPressed: () => _editMember(member),
              icon: const Icon(Icons.edit_outlined),
            )
          : null,
    ),
  );

  Widget _eventTile(Map<String, Object?> event) => Card(
    child: ExpansionTile(
      title: Text(event['title']?.toString() ?? 'Event'),
      subtitle: Text('${event['start_at'] ?? ''} · ${event['location'] ?? ''}'),
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(event['description']?.toString() ?? 'No description.'),
        ),
        FutureBuilder<List<Map<String, Object?>>>(
          future: widget.data.eventRoles(event['id'] as int),
          builder: (context, snapshot) {
            final roles = snapshot.data ?? const [];
            if (roles.isEmpty) {
              return const ListTile(title: Text('No event roles assigned.'));
            }
            return Column(
              children: roles
                  .map(
                    (role) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.badge_outlined),
                      title: Text(role['role']?.toString() ?? 'Role'),
                      subtitle: Text(
                        role['member_name']?.toString() ??
                            role['assigned_name']?.toString() ??
                            'Unassigned',
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    ),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
    child: Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
  );

  Future<void> _review(Map<String, Object?> proposal, bool approve) async {
    try {
      await widget.data.reviewProposal(
        widget.userId,
        proposal['id'] as int,
        approve,
      );
      await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only officers or admins can review proposals.'),
          ),
        );
      }
    }
  }
}

class _OrganizationDetailData {
  const _OrganizationDetailData({
    required this.organization,
    required this.members,
    required this.events,
    required this.proposals,
  });
  final Map<String, Object?> organization;
  final List<Map<String, Object?>> members;
  final List<Map<String, Object?>> events;
  final List<Map<String, Object?>> proposals;
}

Future<void> _joinById(
  BuildContext context,
  int userId,
  Future<void> Function() onChanged,
  LocalOrganizationData data,
) async {
  final controller = TextEditingController();
  String? validationMessage;
  var joining = false;
  final joinedName = await showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Join organization'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Organization ID',
                errorText: validationMessage,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: joining ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: joining
                ? null
                : () async {
                    final input = controller.text.trim();
                    final id = int.tryParse(input);
                    if (input.isEmpty || id == null || id <= 0) {
                      setDialogState(() {
                        validationMessage =
                            'Enter a valid organization ID (a number).';
                      });
                      return;
                    }
                    setDialogState(() {
                      joining = true;
                      validationMessage = null;
                    });
                    try {
                      final organization = await data.organizationById(
                        id,
                        userId,
                      );
                      if (organization == null) {
                        setDialogState(() {
                          joining = false;
                          validationMessage = 'No organization with that ID.';
                        });
                        return;
                      }
                      final name =
                          organization['name']?.toString() ?? 'Organization';
                      if (name.toLowerCase() == 'university calendar') {
                        setDialogState(() {
                          joining = false;
                          validationMessage = 'This is a calendar, not an organization. View it in the Calendar tab.';
                        });
                        return;
                      }
                      if (organization['my_role'] != null) {
                        setDialogState(() {
                          joining = false;
                          validationMessage =
                              'You already joined this organization.';
                        });
                        return;
                      }
                      await data.join(id, userId);
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, name);
                      }
                    } catch (error) {
                      debugPrint('Could not join organization by ID: $error');
                      if (dialogContext.mounted) {
                        setDialogState(() => joining = false);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not join. Please try again.'),
                          ),
                        );
                      }
                    }
                  },
            child: Text(joining ? 'Joining…' : 'Join'),
          ),
        ],
      ),
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 300));
  controller.dispose();
  if (joinedName != null && context.mounted) {
    await onChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Joined $joinedName.')));
    }
  }
}

Future<void> _createOrganization(
  BuildContext context,
  int userId,
  Future<void> Function() onChanged,
  LocalOrganizationData data,
) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final created = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Create organization'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) {
                final length = value?.trim().length ?? 0;
                return length < 3 || length > 120
                    ? 'Name must be 3 to 120 characters.'
                    : null;
              },
            ),
            TextFormField(
              controller: descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              await data.createOrganization(
                userId,
                nameController.text.trim(),
                descriptionController.text.trim(),
              );
              if (dialogContext.mounted) Navigator.pop(dialogContext, true);
            } catch (error) {
              debugPrint('Could not create organization: $error');
              if (dialogContext.mounted) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Could not create. Please try again.'),
                  ),
                );
              }
            }
          },
          child: const Text('Create'),
        ),
      ],
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 300));
  nameController.dispose();
  descriptionController.dispose();
  if (created == true && context.mounted) {
    await onChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Organization created.')));
    }
  }
}

class CalendarTab extends StatefulWidget {
  const CalendarTab({
    super.key,
    this.showDetailsButton = true,
    this.initialMonth,
  });

  final bool showDetailsButton;
  final DateTime? initialMonth;

  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  static const int _monthLimitStart = 202606;
  static const int _monthLimitEnd = 202707;
  static const List<String> _monthNames = <String>[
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
  static const List<String> _weekdays = <String>[
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  late DateTime _month;

  @override
  void initState() {
    super.initState();
    if (widget.initialMonth != null) {
      _month = DateTime(widget.initialMonth!.year, widget.initialMonth!.month);
    } else {
      final now = DateTime.now();
      final monthKey = now.year * 100 + now.month;
      _month = monthKey >= _monthLimitStart && monthKey <= _monthLimitEnd
          ? DateTime(now.year, now.month)
          : DateTime(2026, 8);
    }
  }

  int get _monthKey => _month.year * 100 + _month.month;

  bool _sameDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  List<CalendarEvent> _eventsForDay(DateTime day) =>
      academicCalendarEvents.where((event) {
        final normalizedStart = DateTime(
          event.start.year,
          event.start.month,
          event.start.day,
        );
        final normalizedEnd = DateTime(
          event.end.year,
          event.end.month,
          event.end.day,
        );
        final normalizedDay = DateTime(day.year, day.month, day.day);
        return !normalizedDay.isBefore(normalizedStart) &&
            !normalizedDay.isAfter(normalizedEnd);
      }).toList();

  void _changeMonth(int offset) {
    final next = DateTime(_month.year, _month.month + offset);
    final nextKey = next.year * 100 + next.month;
    if (nextKey < _monthLimitStart || nextKey > _monthLimitEnd) return;
    setState(() => _month = next);
  }

  void _showDay(DateTime day) {
    final events = _eventsForDay(day);
    final dateLabel = '${_monthNames[day.month - 1]} ${day.day}, ${day.year}';
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateLabel,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 12),
              if (events.isEmpty)
                const Text('No events')
              else
                for (final event in events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      event.type == 'holiday' ? Icons.event_busy : Icons.school,
                      color: event.type == 'holiday' ? Colors.red : kNavy,
                    ),
                    title: Text(event.title),
                    subtitle: Text(
                      event.type == 'holiday' ? 'Holiday' : 'Academic',
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOfficialImage() {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Official University Calendar'),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                ),
              ],
            ),
            SizedBox(
              height: 520,
              child: InteractiveViewer(
                minScale: 0.6,
                maxScale: 5,
                child: Image.asset(
                  'assets/sunn_calendar.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstGridOffset = firstDay.weekday % 7;
    final cellCount = ((firstGridOffset + daysInMonth + 6) ~/ 7) * 7;
    final today = DateTime.now();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: _monthKey <= _monthLimitStart
                  ? null
                  : () => _changeMonth(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_monthNames[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: _monthKey >= _monthLimitEnd
                  ? null
                  : () => _changeMonth(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Text(
                'Legend',
                style: TextStyle(fontWeight: FontWeight.w700, color: kNavy),
              ),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const Text('Holiday'),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: kNavy,
                  shape: BoxShape.circle,
                ),
              ),
              const Text('Academic'),
              TextButton.icon(
                onPressed: _showOfficialImage,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: const Text('View official calendar image'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: _weekdays
                .map(
                  (weekday) => Expanded(
                    child: Text(
                      weekday,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: kMuted,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: GridView.builder(
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 2,
                mainAxisSpacing: 2,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, index) {
                final dayOffset = index - firstGridOffset + 1;
                if (dayOffset < 1 || dayOffset > daysInMonth) {
                  return const ColoredBox(color: Color(0xFFF1F3F5));
                }
                final day = DateTime(_month.year, _month.month, dayOffset);
                final events = _eventsForDay(day);
                final isToday = _sameDay(day, today);
                final hasHoliday = events.any(
                  (event) => event.type == 'holiday',
                );
                return Material(
                  color: isToday ? kGold.withValues(alpha: 0.16) : Colors.white,
                  child: InkWell(
                    key: ValueKey<String>(
                      '${day.year}-${day.month}-${day.day}',
                    ),
                    onTap: () => _showDay(day),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isToday ? kGold : const Color(0xFFE1E5EA),
                        ),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$dayOffset',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: hasHoliday ? Colors.red : kNavy,
                            ),
                          ),
                          if (events.isEmpty)
                            const Spacer()
                          else
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const NeverScrollableScrollPhysics(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final event in events.take(3))
                                      Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Text(
                                          event.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 8,
                                            height: 1.1,
                                            color: event.type == 'holiday'
                                                ? Colors.red
                                                : kNavy,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class UniversityCalendarScreen extends StatelessWidget {
  const UniversityCalendarScreen({super.key, this.initialMonth});

  final DateTime? initialMonth;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SUNN OrgHub')),
    body: Column(
      children: [
        const ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('Read-only calendar'),
          subtitle: Text('Calendar membership and editing are not available.'),
        ),
        Expanded(
          child: CalendarTab(
            showDetailsButton: false,
            initialMonth: initialMonth,
          ),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      SizedBox(
        height: MediaQuery.sizeOf(context).height * .55,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 52, color: kGold),
                const SizedBox(height: 12),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
