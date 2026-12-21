import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../data/app_repository.dart';
import '../data/facility_directory.dart';
import 'feature_screens.dart';
import 'facility_picker.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.repository,
    required this.onAuthenticated,
  });

  final AppRepository repository;
  final ValueChanged<AuthSession> onAuthenticated;

  Future<void> _openAuth(BuildContext context,
      {bool createAccount = false}) async {
    final session = await Navigator.of(context).push<AuthSession>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          repository: repository,
          startWithRegistration: createAccount,
        ),
      ),
    );
    if (session != null) onAuthenticated(session);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandLockup(),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.red, AppColors.redDark],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            'ZAMBIA • DONOR CONNECTION',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Give blood.\nKeep hope moving.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            height: 1.08,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.8,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'A caring community connecting voluntary donors with verified blood requests.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .86),
                            fontSize: 15,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Row(
                          children: [
                            _TrustMark(
                                icon: Icons.verified_user_outlined,
                                label: 'Verified requests'),
                            SizedBox(width: 16),
                            _TrustMark(
                                icon: Icons.lock_outline_rounded,
                                label: 'Privacy first'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Every connection can make a difference.',
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Choose your role and take the next step when you’re ready.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 23),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _openAuth(context, createAccount: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Text('Create an account',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _openAuth(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      child: const Text('I already have an account'),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _showPreviewRoles(context),
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      label: const Text('Explore a demo'),
                    ),
                  ),
                  if (!repository.firebaseReady)
                    const _InfoBanner(
                      icon: Icons.cloud_off_outlined,
                      title: 'Preview mode',
                      message:
                          'Firebase is not connected yet. Explore the dashboards with sample information.',
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showPreviewRoles(BuildContext context) async {
    final role = await showModalBottomSheet<UserRole>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.canvas,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Preview a dashboard',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Sample information is used in preview mode.',
                style: TextStyle(color: AppColors.muted)),
            const SizedBox(height: 15),
            for (final role in UserRole.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.paleRed,
                  child: Icon(_roleIcon(role), color: AppColors.red),
                ),
                title: Text(role.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(_roleDescription(role)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheetContext, role),
              ),
          ],
        ),
      ),
    );
    if (role != null) {
      onAuthenticated(AuthSession(
          uid: 'preview-${role.name}',
          name: 'Mwamba',
          role: role,
          facilityId: role == UserRole.facility ? 'preview-facility' : null,
          isPreview: true));
    }
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.repository,
    this.startWithRegistration = false,
  });

  final AppRepository repository;
  final bool startWithRegistration;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late bool _registering = widget.startWithRegistration;
  UserRole _role = UserRole.donor;
  bool _busy = false;
  bool _passwordVisible = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!widget.repository.firebaseReady) {
      _message(
          'Connect Firebase to create or sign in to an account. Use Explore a demo for now.');
      return;
    }
    setState(() => _busy = true);
    try {
      final session = _registering
          ? await widget.repository.register(
              name: _nameController.text,
              email: _emailController.text,
              password: _passwordController.text,
              role: _role,
            )
          : await widget.repository
              .signIn(_emailController.text, _passwordController.text);
      if (mounted) Navigator.of(context).pop(session);
    } on FirebaseAuthError catch (error) {
      _message(error.message);
    } catch (error) {
      _message(_friendlyAuthError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  String _friendlyAuthError(Object error) {
    final text = error.toString();
    if (text.contains('email-already-in-use'))
      return 'An account already uses this email.';
    if (text.contains('invalid-credential') ||
        text.contains('wrong-password')) {
      return 'The email or password is not correct.';
    }
    if (text.contains('weak-password'))
      return 'Choose a stronger password (at least 6 characters).';
    return 'We could not complete that request. Please check your connection and try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(_registering ? 'Create account' : 'Welcome back')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
                children: [
                  const _BrandLockup(),
                  const SizedBox(height: 23),
                  Text(
                    _registering
                        ? 'Join the connection.'
                        : 'Good to see you again.',
                    style: const TextStyle(
                        fontSize: 27, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _registering
                        ? 'Create an account to support safe, verified connections.'
                        : 'Sign in to continue to your BloodConnect dashboard.',
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  if (_registering) ...[
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          labelText: 'Full name',
                          prefixIcon: Icon(Icons.person_outline)),
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 13),
                    const Text('I’m joining as',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 9,
                      children:
                          [UserRole.donor, UserRole.requester].map((role) {
                        final selected = _role == role;
                        return ChoiceChip(
                          label: Text(role.label),
                          selected: selected,
                          onSelected: (_) => setState(() => _role = role),
                          selectedColor: AppColors.paleRed,
                          side: BorderSide(
                              color: selected ? AppColors.red : AppColors.line),
                          labelStyle: TextStyle(
                            color: selected ? AppColors.red : AppColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 13),
                  ],
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                        labelText: 'Email address',
                        prefixIcon: Icon(Icons.alternate_email_rounded)),
                    validator: (value) =>
                        (value == null || !value.contains('@'))
                            ? 'Enter a valid email'
                            : null,
                  ),
                  const SizedBox(height: 13),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: !_passwordVisible,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                            () => _passwordVisible = !_passwordVisible),
                        icon: Icon(_passwordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                      ),
                    ),
                    validator: (value) => (value == null || value.length < 6)
                        ? 'Use at least 6 characters'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(_registering ? 'Create account' : 'Sign in',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Center(
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _registering = !_registering),
                      child: Text(_registering
                          ? 'Already registered? Sign in'
                          : 'New to BloodConnect? Create account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.repository,
    required this.session,
    required this.onSelectTab,
  });

  final AppRepository repository;
  final AuthSession session;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final role = session.role;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  const _MiniBrandMark(),
                  const Spacer(),
                  IconButton.filledTonal(
                    tooltip: 'Activity and alerts',
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => NotificationsScreen(
                          repository: repository, session: session),
                    )),
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: AppColors.paleRed,
                    child: Text(_initials(session.name),
                        style: const TextStyle(
                            color: AppColors.red, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('GOOD DAY, ${session.name.split(' ').first.toUpperCase()}',
                  style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.muted)),
              const SizedBox(height: 7),
              Text(_dashboardTitle(role),
                  style: const TextStyle(
                      fontSize: 27,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4)),
              const SizedBox(height: 5),
              Text(_dashboardSubtitle(role),
                  style: const TextStyle(color: AppColors.muted, height: 1.4)),
              const SizedBox(height: 20),
              _HeroPanel(
                role: role,
                onPrimary: () {
                  if (role == UserRole.donor) {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => DonorRegistrationScreen(
                          repository: repository, session: session),
                    ));
                  } else if (role == UserRole.requester) {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => RequestFormScreen(
                          repository: repository, session: session),
                    ));
                  } else {
                    onSelectTab(1);
                  }
                },
              ),
              const SizedBox(height: 18),
              if (role == UserRole.donor) ...[
                Row(
                  children: const [
                    Expanded(
                        child: _MetricCard(
                            value: '2',
                            label: 'donations logged',
                            icon: Icons.favorite_border_rounded)),
                    SizedBox(width: 11),
                    Expanded(
                        child: _MetricCard(
                            value: '4',
                            label: 'nearby requests',
                            icon: Icons.location_on_outlined)),
                  ],
                ),
                const SizedBox(height: 22),
                _SectionHeading(
                    title: 'Nearby opportunities',
                    action: 'See all',
                    onTap: () => onSelectTab(1)),
                const SizedBox(height: 12),
                const _OpportunityCard(
                  group: 'O+',
                  facility: 'University Teaching Hospital',
                  place: 'Lusaka · 3.2 km away',
                  urgency: 'Urgent',
                ),
              ] else if (role == UserRole.requester) ...[
                Row(
                  children: const [
                    Expanded(
                        child: _MetricCard(
                            value: '1',
                            label: 'active request',
                            icon: Icons.pending_actions_rounded)),
                    SizedBox(width: 11),
                    Expanded(
                        child: _MetricCard(
                            value: 'Verified',
                            label: 'facility review',
                            icon: Icons.verified_outlined)),
                  ],
                ),
                const SizedBox(height: 22),
                _SectionHeading(
                    title: 'Your request journey',
                    action: 'Track',
                    onTap: () => onSelectTab(1)),
                const SizedBox(height: 12),
                const _RequestStatusCard(),
              ] else if (role == UserRole.facility) ...[
                FutureBuilder<List<BloodRequestRecord>>(
                  future: repository.requests(
                      admin: false,
                      uid: session.uid,
                      facilityId: session.facilityId,
                      status: 'pending'),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return Row(
                      children: [
                        Expanded(
                            child: _MetricCard(
                                value: '$count',
                                label: 'requests to verify',
                                icon: Icons.fact_check_outlined)),
                        const SizedBox(width: 11),
                        const Expanded(
                            child: _MetricCard(
                                value: 'Facility',
                                label: 'staff access',
                                icon: Icons.local_hospital_outlined)),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                _SectionHeading(
                    title: 'Your facility queue',
                    action: 'Review',
                    onTap: () => onSelectTab(1)),
                const SizedBox(height: 12),
                const _AdminQueueCard(),
              ] else ...[
                FutureBuilder<List<BloodRequestRecord>>(
                  future: repository.requests(
                      admin: true, uid: session.uid, status: 'pending'),
                  builder: (context, snapshot) {
                    final count = snapshot.data?.length ?? 0;
                    return Row(
                      children: [
                        Expanded(
                            child: _MetricCard(
                                value: '$count',
                                label: 'awaiting review',
                                icon: Icons.fact_check_outlined)),
                        const SizedBox(width: 11),
                        const Expanded(
                            child: _MetricCard(
                                value: '12',
                                label: 'donor connections',
                                icon: Icons.groups_2_outlined)),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                _SectionHeading(
                    title: 'Review queue',
                    action: 'Open queue',
                    onTap: () => onSelectTab(1)),
                const SizedBox(height: 12),
                const _AdminQueueCard(),
              ],
              const SizedBox(height: 22),
              const _InfoBanner(
                icon: Icons.health_and_safety_outlined,
                title: 'A safer connection',
                message:
                    'Matching only connects people to a verified facility request. The facility and its authorized blood service arrange donation, screen blood, check recipient compatibility, and decide whether to transfuse.',
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _QuickAction(
                    icon: role == UserRole.requester
                        ? Icons.search_rounded
                        : role == UserRole.donor
                            ? Icons.volunteer_activism_outlined
                            : Icons.fact_check_outlined,
                    label: role == UserRole.requester
                        ? 'Find donors'
                        : role == UserRole.donor
                            ? 'Donation history'
                            : role == UserRole.facility
                                ? 'Review requests'
                                : 'Manage donors',
                    onTap: () => onSelectTab(role == UserRole.requester
                        ? 2
                        : role == UserRole.donor
                            ? 2
                            : role == UserRole.facility
                                ? 1
                                : 2),
                  ),
                  const SizedBox(width: 10),
                  _QuickAction(
                    icon: Icons.person_outline_rounded,
                    label: 'My profile',
                    onTap: () => onSelectTab(_profileIndex(role)),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class RequestListScreen extends StatelessWidget {
  const RequestListScreen(
      {super.key, required this.repository, required this.session});
  final AppRepository repository;
  final AuthSession session;

  @override
  Widget build(BuildContext context) {
    return _ScreenFrame(
      title: 'My requests',
      subtitle: 'Track verification and donor matching.',
      child: Column(
        children: [
          _InfoBanner(
            icon: Icons.shield_outlined,
            title: 'Pending requests stay private',
            message:
                'A request is shared with matching donors only after facility staff verify it. An administrator can review requests when facility staff are not using the app.',
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<BloodRequestRecord>>(
            future: repository.requests(admin: false, uid: session.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const _LoadingCard();
              final requests = snapshot.data ?? const <BloodRequestRecord>[];
              if (requests.isEmpty)
                return const _EmptyCard(
                    title: 'No requests yet',
                    message: 'Requests you submit will appear here.');
              return Column(
                children: [
                  for (final request in requests) ...[
                    _RequestCard(request: request),
                    const SizedBox(height: 11),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class AdminRequestsScreen extends StatefulWidget {
  const AdminRequestsScreen(
      {super.key, required this.repository, required this.session});
  final AppRepository repository;
  final AuthSession session;

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  late Future<List<BloodRequestRecord>> _requests;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final facilityId = widget.session.role == UserRole.facility
        ? widget.session.facilityId
        : null;
    _requests = widget.repository.requests(
        admin: widget.session.role == UserRole.admin,
        uid: widget.session.uid,
        facilityId: facilityId,
        status: 'pending');
  }

  Future<void> _review(BloodRequestRecord request) async {
    final contact = await widget.repository.requestContact(request.id);
    var verified = false;
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(widget.session.role == UserRole.facility
              ? 'Confirm this facility request'
              : 'Verify this request'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${request.bloodGroup} · ${request.units} unit${request.units == 1 ? '' : 's'}'),
              const SizedBox(height: 5),
              Text(request.facilityName,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${request.district}, ${request.province}'),
              if ((contact['facilityPhone'] as String?)?.isNotEmpty ==
                  true) ...[
                const SizedBox(height: 9),
                Text('Facility contact: ${contact['facilityPhone']}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
              if ((contact['contactPhone'] as String?)?.isNotEmpty == true)
                Text(
                    'Requester: ${contact['contactName']} · ${contact['contactPhone']}',
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 12),
              Text(widget.session.role == UserRole.facility
                  ? 'Confirm that this request is for a patient receiving care at your facility. This only shares the request with matching donors; it does not approve a blood unit or transfusion. Your facility and authorized blood service handle screening and compatibility checks.'
                  : 'Verify the request with a trusted facility contact. This only makes the request visible to matching donors; it does not approve a blood unit or transfusion. The facility and authorized blood service handle donation screening and compatibility checks.'),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: verified,
                onChanged: (value) =>
                    setDialogState(() => verified = value ?? false),
                title: Text(
                    widget.session.role == UserRole.facility
                        ? 'I confirm this request is for our facility'
                        : 'I have verified this with the facility',
                    style: const TextStyle(fontSize: 13)),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Close')),
            FilledButton(
              onPressed:
                  verified ? () => Navigator.pop(dialogContext, true) : null,
              style: FilledButton.styleFrom(backgroundColor: AppColors.red),
              child: Text(widget.session.role == UserRole.facility
                  ? 'Facility verify & alert donors'
                  : 'Verify & share request'),
            ),
          ],
        ),
      ),
    );
    if (approved == true) {
      try {
        final notifiedCount =
            await widget.repository.verifyRequestAndNotifyMatchingDonors(
          request,
          verifierUid: widget.session.uid,
          facilityId: widget.session.role == UserRole.facility
              ? widget.session.facilityId
              : null,
        );
        if (!mounted) return;
        setState(_load);
        final message = !widget.repository.firebaseReady ||
                widget.session.isPreview
            ? 'Facility verified in the demo. Demo changes are not saved to Firebase.'
            : notifiedCount == 0
                ? 'Facility verified. No opted-in matching donors were found.'
                : 'Facility verified. An in-app alert was sent to $notifiedCount matching donor${notifiedCount == 1 ? '' : 's'}.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not verify the request or notify donors. Check administrator access.')));
      }
    }
  }

  Future<void> _reject(BloodRequestRecord request) async {
    final reject = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Decline request?'),
        content: const Text(
            'The request will not be shown to donors. You can follow up with the requester separately.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep pending')),
          FilledButton.tonal(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Decline')),
        ],
      ),
    );
    if (reject == true) {
      await widget.repository.setRequestStatus(request.id, 'rejected');
      if (mounted) setState(_load);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _ScreenFrame(
      title: 'Request review',
      subtitle: widget.session.role == UserRole.facility
          ? 'Verify requests assigned to your registered facility.'
          : 'Review requests that still need facility confirmation.',
      child: Column(
        children: [
          _InfoBanner(
            icon: Icons.fact_check_outlined,
            title: widget.session.role == UserRole.facility
                ? 'Confirm requests for your facility'
                : 'Review requests without facility access',
            message: widget.session.role == UserRole.facility
                ? 'Only confirm requests linked to your assigned facility. Your confirmation shares the request with matching donors, but it does not approve a blood unit or transfusion.'
                : 'Verify the request with the named facility before sharing it with donors. This does not approve a blood unit or transfusion; screening and compatibility checks remain with the facility and authorized blood service.',
          ),
          const SizedBox(height: 15),
          FutureBuilder<List<BloodRequestRecord>>(
            future: _requests,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const _LoadingCard();
              if (snapshot.hasError) {
                return const _EmptyCard(
                    title: 'Admin access needed',
                    message:
                        'This account does not have permission to review requests.');
              }
              final requests = snapshot.data ?? const <BloodRequestRecord>[];
              if (requests.isEmpty)
                return const _EmptyCard(
                    title: 'All caught up',
                    message: 'There are no requests waiting for review.');
              return Column(
                children: [
                  for (final request in requests) ...[
                    _AdminRequestCard(
                        request: request,
                        onApprove: () => _review(request),
                        onReject: widget.session.role == UserRole.admin
                            ? () => _reject(request)
                            : null),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class AdminFacilitiesScreen extends StatefulWidget {
  const AdminFacilitiesScreen(
      {super.key, required this.repository, this.isPreview = false});

  final AppRepository repository;
  final bool isPreview;

  @override
  State<AdminFacilitiesScreen> createState() => _AdminFacilitiesScreenState();
}

class _AdminFacilitiesScreenState extends State<AdminFacilitiesScreen> {
  late Future<List<AccountRecord>> _accounts;
  List<HealthFacility> _facilities = const [];
  String? _selectedUid;
  HealthFacility? _selectedFacility;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _accounts = widget.repository.accounts(preview: widget.isPreview);
    _loadFacilities();
  }

  Future<void> _loadFacilities() async {
    final facilities = await HealthFacilityDirectory().load();
    if (mounted) setState(() => _facilities = facilities);
  }

  Future<void> _chooseFacility() async {
    final facility = await showFacilityPicker(context);
    if (facility != null && mounted) {
      setState(() => _selectedFacility = facility);
    }
  }

  Future<void> _assign(String uid, String? facilityId) async {
    setState(() => _saving = true);
    try {
      await widget.repository
          .assignFacilityStaff(uid, facilityId, preview: widget.isPreview);
      if (!mounted) return;
      setState(() {
        _accounts = widget.repository.accounts(preview: widget.isPreview);
        _selectedFacility = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(facilityId == null
              ? 'Facility access removed.'
              : 'Facility access assigned. Ask the staff member to sign out and back in.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Could not update facility access. Check admin access.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  HealthFacility? _facilityFor(String? id) {
    if (id == null) return null;
    for (final facility in _facilities) {
      if (facility.id == id) return facility;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return _ScreenFrame(
      title: 'Facility access',
      subtitle: 'Assign staff to a registered clinic or hospital.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoBanner(
            icon: Icons.verified_user_outlined,
            title: 'Check the staff member first',
            message:
                'Only assign an account after confirming the person works for that facility. Facility staff can view and verify requests assigned to their registered clinic or hospital.',
          ),
          if (widget.isPreview) ...[
            const SizedBox(height: 10),
            const _InfoBanner(
              icon: Icons.visibility_outlined,
              title: 'Demo mode',
              message:
                  'Facility access changes are not saved in the demo. Sign in to a real administrator account to manage access.',
            ),
          ],
          const SizedBox(height: 15),
          FutureBuilder<List<AccountRecord>>(
            future: _accounts,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const _LoadingCard();
              }
              if (snapshot.hasError) {
                return const _EmptyCard(
                    title: 'Admin access needed',
                    message:
                        'Only an administrator can assign facility accounts.');
              }
              final accounts = snapshot.data ?? const <AccountRecord>[];
              if (accounts.isEmpty) {
                return const _EmptyCard(
                    title: 'No accounts to assign',
                    message:
                        'Facility staff need to create an app account first. Their account will appear here.');
              }
              final selectedAccounts = accounts
                  .where((account) => account.uid == _selectedUid)
                  .toList();
              final selected =
                  selectedAccounts.isEmpty ? null : selectedAccounts.first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: selected?.uid,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Staff account'),
                    items: [
                      for (final account in accounts)
                        DropdownMenuItem(
                          value: account.uid,
                          child: Text(
                              '${account.name} · ${account.email.isEmpty ? account.uid : account.email}',
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: widget.isPreview
                        ? null
                        : (value) => setState(() => _selectedUid = value),
                  ),
                  const SizedBox(height: 11),
                  OutlinedButton.icon(
                    onPressed:
                        widget.isPreview || _saving ? null : _chooseFacility,
                    icon: const Icon(Icons.local_hospital_outlined),
                    label: Text(_selectedFacility == null
                        ? 'Choose the facility'
                        : 'Change facility'),
                  ),
                  if (_selectedFacility != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        title: Text(_selectedFacility!.name),
                        subtitle: Text(
                            '${_selectedFacility!.type} · ${_selectedFacility!.district}, ${_selectedFacility!.province}'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: widget.isPreview ||
                            _saving ||
                            _selectedUid == null ||
                            _selectedFacility == null
                        ? null
                        : () => _assign(_selectedUid!, _selectedFacility!.id),
                    style:
                        FilledButton.styleFrom(backgroundColor: AppColors.red),
                    child: Text(_saving ? 'Saving…' : 'Assign facility access'),
                  ),
                  const SizedBox(height: 17),
                  const Text('Assigned facility staff',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  ...accounts
                      .where((account) => account.facilityId != null)
                      .map((account) {
                    final facility = _facilityFor(account.facilityId);
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: AppColors.paleRed,
                            child: Icon(Icons.local_hospital_outlined,
                                color: AppColors.red)),
                        title: Text(account.name),
                        subtitle: Text(facility?.name ??
                            'Registered facility ID: ${account.facilityId}'),
                        trailing: IconButton(
                          tooltip: 'Remove facility access',
                          onPressed: widget.isPreview || _saving
                              ? null
                              : () => _assign(account.uid, null),
                          icon: const Icon(Icons.person_remove_outlined),
                        ),
                      ),
                    );
                  }),
                  if (!accounts.any((account) => account.facilityId != null))
                    const _EmptyCard(
                        title: 'No facility staff assigned',
                        message:
                            'Assign an account after verifying their role with the facility.'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class DonorDirectoryScreen extends StatelessWidget {
  const DonorDirectoryScreen(
      {super.key, required this.repository, this.isPreview = false});
  final AppRepository repository;
  final bool isPreview;

  @override
  Widget build(BuildContext context) {
    return _ScreenFrame(
      title: 'Donor directory',
      subtitle:
          'Volunteer profiles are private and only available to administrators.',
      child: FutureBuilder<List<DonorRecord>>(
        future: repository.allDonors(preview: isPreview),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const _LoadingCard();
          if (snapshot.hasError)
            return const _EmptyCard(
                title: 'Admin access needed',
                message:
                    'You need administrator access to view donor profiles.');
          final donors = snapshot.data ?? const <DonorRecord>[];
          if (donors.isEmpty)
            return const _EmptyCard(
                title: 'No donor profiles',
                message: 'Registered donor profiles will appear here.');
          return Column(
            children: [
              for (final donor in donors) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                        backgroundColor: AppColors.paleRed,
                        child: Text(donor.bloodGroup,
                            style: const TextStyle(
                                color: AppColors.red,
                                fontWeight: FontWeight.w800))),
                    title: Text(
                        'Volunteer donor ${donor.uid.substring(0, donor.uid.length > 6 ? 6 : donor.uid.length)}'),
                    subtitle: Text('${donor.district}, ${donor.province}'),
                    trailing: const Icon(Icons.verified_user_outlined,
                        color: AppColors.green),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen(
      {super.key, required this.session, required this.onSignOut});
  final AuthSession session;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return _ScreenFrame(
      title: 'Your profile',
      subtitle: 'Manage your BloodConnect account.',
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.paleRed,
                      child: Text(_initials(session.name),
                          style: const TextStyle(
                              color: AppColors.red,
                              fontSize: 18,
                              fontWeight: FontWeight.w800))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(session.role.label,
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.verified_user_outlined,
                      color: AppColors.green),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const _InfoBanner(
            icon: Icons.lock_outline_rounded,
            title: 'Your information stays protected',
            message:
                'Personal contact details are not shown in donor matching results. You choose whether to receive donor alerts.',
          ),
          const SizedBox(height: 18),
          Card(
            child: Column(
              children: [
                ListTile(
                    leading: const Icon(Icons.notifications_none_rounded),
                    title: const Text('Notification preferences'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showNotice(context,
                        'Notification preferences will be available after Firebase Cloud Messaging is configured.')),
                const Divider(height: 1, indent: 55),
                ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy and consent'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showNotice(context,
                        'You can control donor availability and alerts from your donor profile.')),
                const Divider(height: 1, indent: 55),
                const ListTile(
                    leading: Icon(Icons.help_outline_rounded),
                    title: Text('About BloodConnect ZM'),
                    trailing: Icon(Icons.chevron_right_rounded)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async => onSignOut(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.line)),
            ),
          ),
        ],
      ),
    );
  }
}

void _showNotice(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

String _dashboardTitle(UserRole role) => switch (role) {
      UserRole.donor => 'Your kindness\ncan go a long way.',
      UserRole.requester => 'Support starts\nwith a connection.',
      UserRole.facility => 'Care starts\nwith a verified request.',
      UserRole.admin => 'Keep every\nconnection trusted.',
    };

String _dashboardSubtitle(UserRole role) => switch (role) {
      UserRole.donor =>
        'See local opportunities and keep your donor profile up to date.',
      UserRole.requester =>
        'Share what is needed and we’ll help connect you safely.',
      UserRole.facility => 'Review requests linked to your verified facility.',
      UserRole.admin => 'Review requests and help protect this community.',
    };

String _roleDescription(UserRole role) => switch (role) {
      UserRole.donor =>
        'Share your donor preferences and receive matching alerts.',
      UserRole.requester => 'Submit and track a blood request for a facility.',
      UserRole.facility => 'Verify requests for your assigned health facility.',
      UserRole.admin => 'Review requests and manage donor records.',
    };

IconData _roleIcon(UserRole role) => switch (role) {
      UserRole.donor => Icons.volunteer_activism_outlined,
      UserRole.requester => Icons.medical_services_outlined,
      UserRole.facility => Icons.local_hospital_outlined,
      UserRole.admin => Icons.admin_panel_settings_outlined,
    };

int _profileIndex(UserRole role) => switch (role) {
      UserRole.donor => 3,
      UserRole.requester => 3,
      UserRole.facility => 2,
      UserRole.admin => 4,
    };

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2);
  return parts.map((part) => part[0].toUpperCase()).join();
}

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniBrandMark(),
        SizedBox(width: 10),
        Text('BloodConnect',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.ink)),
        SizedBox(width: 5),
        Text('ZM',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.red)),
      ],
    );
  }
}

class _MiniBrandMark extends StatelessWidget {
  const _MiniBrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
          color: AppColors.red, borderRadius: BorderRadius.circular(11)),
      child:
          const Icon(Icons.water_drop_rounded, color: Colors.white, size: 20),
    );
  }
}

class _TrustMark extends StatelessWidget {
  const _TrustMark({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Flexible(
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.role, required this.onPrimary});
  final UserRole role;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final title = switch (role) {
      UserRole.donor => 'Become a donor',
      UserRole.requester => 'Start a blood request',
      UserRole.facility => 'Verify facility requests',
      UserRole.admin => 'Review incoming requests',
    };
    final description = switch (role) {
      UserRole.donor =>
        'Set your blood group, preferred area and alert consent.',
      UserRole.requester =>
        'Requests remain private until verified with a facility.',
      UserRole.facility =>
        'Confirm requests connected to your assigned clinic or hospital.',
      UserRole.admin =>
        'Verify each request before it reaches matching donors.',
    };
    final action = switch (role) {
      UserRole.donor => 'Set up profile',
      UserRole.requester => 'Create request',
      UserRole.facility => 'Open facility queue',
      UserRole.admin => 'Open review queue',
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.ink, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .11),
                borderRadius: BorderRadius.circular(15)),
            child: Icon(_roleIcon(role), color: Colors.white),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(description,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: .7),
                        fontSize: 12,
                        height: 1.35)),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: onPrimary,
                  style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(action,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard(
      {required this.value, required this.label, required this.icon});
  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: AppColors.red),
            const SizedBox(height: 9),
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800))),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
      ],
    );
  }
}

class _OpportunityCard extends StatelessWidget {
  const _OpportunityCard(
      {required this.group,
      required this.facility,
      required this.place,
      required this.urgency});
  final String group;
  final String facility;
  final String place;
  final String urgency;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 52,
              decoration: BoxDecoration(
                  color: AppColors.paleRed,
                  borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.center,
              child: Text(group,
                  style: const TextStyle(
                      color: AppColors.red,
                      fontWeight: FontWeight.w800,
                      fontSize: 15)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(facility,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(place,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
            _StatusPill(
                label: urgency,
                color: urgency == 'Urgent' ? AppColors.red : AppColors.green),
          ],
        ),
      ),
    );
  }
}

class _RequestStatusCard extends StatelessWidget {
  const _RequestStatusCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: AppColors.paleBlue,
                    borderRadius: BorderRadius.circular(13)),
                child: const Icon(Icons.hourglass_top_rounded,
                    color: Color(0xFF537188))),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Facility verification',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 3),
                  Text('Your request is being reviewed before matching.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const _StatusPill(label: 'Pending', color: Color(0xFF537188)),
          ],
        ),
      ),
    );
  }
}

class _AdminQueueCard extends StatelessWidget {
  const _AdminQueueCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: CircleAvatar(
            backgroundColor: AppColors.paleRed,
            child: Icon(Icons.fact_check_outlined, color: AppColors.red)),
        title: Text('Verification protects donors',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        subtitle: Text('Review facility and request details before approval.',
            style: TextStyle(fontSize: 11)),
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 15),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: AppColors.line)),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppColors.red),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(label,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 11))),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScreenFrame extends StatelessWidget {
  const _ScreenFrame(
      {required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(title,
                  style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4)),
              const SizedBox(height: 5),
              Text(subtitle,
                  style: const TextStyle(color: AppColors.muted, height: 1.4)),
              const SizedBox(height: 18),
              child,
            ]),
          ),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner(
      {required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.paleBlue, borderRadius: BorderRadius.circular(17)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF537188), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(message,
                    style: const TextStyle(
                        fontSize: 11, height: 1.4, color: AppColors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(30)),
      child: Text(label,
          style: TextStyle(
              fontSize: 9, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});
  final BloodRequestRecord request;

  @override
  Widget build(BuildContext context) {
    final color = ['approved', 'facility_verified'].contains(request.status)
        ? AppColors.green
        : request.status == 'rejected'
            ? AppColors.red
            : const Color(0xFF537188);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                    '${request.bloodGroup} · ${request.units} unit${request.units == 1 ? '' : 's'}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const Spacer(),
                _StatusPill(label: _statusLabel(request.status), color: color),
              ],
            ),
            const SizedBox(height: 9),
            Text(request.facilityName, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 3),
            Text(
                '${request.district}, ${request.province} · ${request.urgency}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _AdminRequestCard extends StatelessWidget {
  const _AdminRequestCard(
      {required this.request, required this.onApprove, required this.onReject});
  final BloodRequestRecord request;
  final VoidCallback onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text(request.bloodGroup,
                  style: const TextStyle(
                      fontSize: 19,
                      color: AppColors.red,
                      fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Text('${request.units} units',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              _StatusPill(
                  label: request.urgency,
                  color: request.urgency == 'Urgent'
                      ? AppColors.red
                      : AppColors.green)
            ]),
            const SizedBox(height: 10),
            Text(request.facilityName,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text('${request.district}, ${request.province}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 13),
            Row(
              children: [
                if (onReject != null) ...[
                  Expanded(
                      child: OutlinedButton(
                          onPressed: onReject,
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.red,
                              side: const BorderSide(color: AppColors.line)),
                          child: const Text('Decline'))),
                  const SizedBox(width: 9),
                ],
                Expanded(
                    child: FilledButton(
                        onPressed: onApprove,
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.red),
                        child: const Text('Verify facility & share'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => const Card(
      child: Padding(
          padding: EdgeInsets.all(22),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2))));
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 30, color: AppColors.muted),
            const SizedBox(height: 9),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

String _statusLabel(String status) => switch (status) {
      'approved' => 'Facility verified',
      'facility_verified' => 'Facility verified',
      'rejected' => 'Declined',
      _ => 'Pending',
    };

class FirebaseAuthError implements Exception {
  const FirebaseAuthError(this.message);
  final String message;
}
